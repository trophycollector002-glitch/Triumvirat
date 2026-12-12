<#
.SYNOPSIS
    Environment Diagnostic Script for Triumvirat.
.DESCRIPTION
    Checks availability, versions, and operational status of required and optional
    tools for Triumvirat development. Distinguishes current foundation dependencies
    from upcoming engine/gameplay requirements.
.PARAMETER GodotPath
    Explicit path to the Godot 4 executable. If omitted, checks environment variables
    (GODOT_BIN, GODOT4_BIN), system PATH, and generic standard installation locations.
.PARAMETER Json
    Outputs structured JSON instead of human-readable text.
.PARAMETER Detailed
    Shows expanded diagnostic details (executable paths, raw versions).
.PARAMETER FailOnMissingEngine
    Treats missing or invalid Godot 4 as a hard failure (exit code 1).
#>
[CmdletBinding()]
param(
    [string]$GodotPath = "",
    [string]$ExpectedGodotVersion = "4.7.2.stable.official.ed1daf0bf",
    [switch]$Json,
    [switch]$Detailed,
    [switch]$FailOnMissingEngine
)

Set-StrictMode -Off

function Run-CommandWithTimeout {
    param(
        [string]$Command,
        [string]$Arguments = "",
        [int]$TimeoutSeconds = 5
    )
    try {
        $pinfo = New-Object System.Diagnostics.ProcessStartInfo
        $pinfo.RedirectStandardOutput = $true
        $pinfo.RedirectStandardError = $true
        $pinfo.UseShellExecute = $false
        $pinfo.CreateNoWindow = $true

        if ($Command -match '\.ps1$') {
            $pinfo.FileName = "powershell.exe"
            $pinfo.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$Command`" $Arguments"
        } elseif ($Command -match '\.(cmd|bat)$' -or ($Command -notmatch '\.exe$' -and (Test-Path $Command -PathType Leaf))) {
            $pinfo.FileName = "cmd.exe"
            $pinfo.Arguments = "/c call `"$Command`" $Arguments"
        } elseif ($Command -match '^(npm|npx|gemini|codex)$') {
            $pinfo.FileName = "cmd.exe"
            $pinfo.Arguments = "/c $Command $Arguments"
        } else {
            $pinfo.FileName = $Command
            $pinfo.Arguments = $Arguments
        }

        $proc = New-Object System.Diagnostics.Process
        $proc.StartInfo = $pinfo
        if (-not $proc.Start()) {
            return @{ Success = $false; Output = ""; ExitCode = -1 }
        }

        $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
        $stderrTask = $proc.StandardError.ReadToEndAsync()

        if ($proc.WaitForExit($TimeoutSeconds * 1000)) {
            $output = $stdoutTask.Result.Trim()
            if ([string]::IsNullOrWhiteSpace($output)) {
                $output = $stderrTask.Result.Trim()
            }
            return @{
                Success = ($proc.ExitCode -eq 0)
                Output = $output
                ExitCode = $proc.ExitCode
            }
        } else {
            try { $proc.Kill() } catch {}
            return @{ Success = $false; Output = "Timeout after ${TimeoutSeconds}s"; ExitCode = -2 }
        }
    } catch {
        return @{ Success = $false; Output = $_.Exception.Message; ExitCode = -1 }
    }
}

function Test-VersionSatisfied {
    param(
        [string]$Actual,
        [string]$Minimum
    )
    if ([string]::IsNullOrWhiteSpace($Actual) -or [string]::IsNullOrWhiteSpace($Minimum)) {
        return $true
    }
    try {
        $cleanActual = ($Actual -replace '^[^\d]*', '') -replace '[^\d.].*$', ''
        $cleanMin = ($Minimum -replace '^[^\d]*', '') -replace '[^\d.].*$', ''

        $actParts = $cleanActual.Split('.') | ForEach-Object { [int]$_ }
        $minParts = $cleanMin.Split('.') | ForEach-Object { [int]$_ }

        $maxLen = [Math]::Max($actParts.Length, $minParts.Length)
        for ($i = 0; $i -lt $maxLen; $i++) {
            $a = if ($i -lt $actParts.Length) { $actParts[$i] } else { 0 }
            $m = if ($i -lt $minParts.Length) { $minParts[$i] } else { 0 }
            if ($a -gt $m) { return $true }
            if ($a -lt $m) { return $false }
        }
        return $true
    } catch {
        return $true
    }
}

$results = [ordered]@{}

# -------------------------------------------------------------
# 1. Foundation: Git (Minimum: 2.20)
# -------------------------------------------------------------
$gitMin = "2.20"
$gitCmd = Get-Command git -ErrorAction SilentlyContinue | Select-Object -First 1
if ($gitCmd) {
    $res = Run-CommandWithTimeout -Command "git" -Arguments "--version"
    if ($res.Success -and $res.Output -match 'git version (\d+\.\d+[\.\d\w-]*)') {
        $ver = $Matches[1]
        $sat = Test-VersionSatisfied -Actual $ver -Minimum $gitMin
        $results["git"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = if ($sat) { "OK" } else { "Outdated" }
            Version = $ver
            Path = $gitCmd.Source
            Message = if (-not $sat) { "Detected Git version ($ver) is below minimum required ($gitMin)" } else { $null }
        }
    } else {
        $results["git"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = "Error"
            Version = "Unknown"
            Path = $gitCmd.Source
            Message = "git --version failed: $($res.Output)"
        }
    }
} else {
    $results["git"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "git executable not found in PATH"
    }
}

# -------------------------------------------------------------
# 2. Foundation: PowerShell (Minimum: 5.1)
# -------------------------------------------------------------
$psMin = "5.1"
$psVer = $PSVersionTable.PSVersion.ToString()
$psSat = Test-VersionSatisfied -Actual $psVer -Minimum $psMin
$results["powershell"] = [ordered]@{
    Category = "Foundation"
    Required = $true
    Status = if ($psSat) { "OK" } else { "Outdated" }
    Version = $psVer
    Path = (Get-Process -Id $PID).Path
    Message = if (-not $psSat) { "Detected PowerShell version ($psVer) is below minimum required ($psMin)" } else { $null }
}

# -------------------------------------------------------------
# 3. Foundation: Python & Pillow (Python min: 3.10, Pillow min: 10.0)
# -------------------------------------------------------------
$pyMin = "3.10"
$pilMin = "10.0"
$pythonExecutable = $null
$pyCmd = Get-Command python.exe, py.exe, python, py -ErrorAction SilentlyContinue | Select-Object -First 1
if ($pyCmd) {
    $pythonExecutable = $pyCmd.Source
}

if ($pythonExecutable) {
    $verRes = Run-CommandWithTimeout -Command $pythonExecutable -Arguments "--version"
    $pyVer = if ($verRes.Output -match 'Python (\d+\.\d+\.\d+)') { $Matches[1] } else { $verRes.Output }
    $pySat = ($verRes.Success -and (Test-VersionSatisfied -Actual $pyVer -Minimum $pyMin))

    $results["python"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = if (-not $verRes.Success) { "Error" } elseif ($pySat) { "OK" } else { "Outdated" }
        Version = $pyVer
        Path = $pythonExecutable
        Message = if (-not $pySat -and $verRes.Success) { "Detected Python ($pyVer) is below minimum required ($pyMin)" } else { $null }
    }

    # Check Pillow through detected Python
    $pilRes = Run-CommandWithTimeout -Command $pythonExecutable -Arguments '-c "import PIL; print(PIL.__version__)"'
    if ($pilRes.Success -and -not [string]::IsNullOrWhiteSpace($pilRes.Output)) {
        $pilVer = $pilRes.Output.Trim()
        $pilSat = Test-VersionSatisfied -Actual $pilVer -Minimum $pilMin
        $results["pillow"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = if ($pilSat) { "OK" } else { "Outdated" }
            Version = $pilVer
            Path = "via $pythonExecutable"
            Message = if (-not $pilSat) { "Detected Pillow ($pilVer) is below minimum required ($pilMin)" } else { $null }
        }
    } else {
        $results["pillow"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = "Missing"
            Version = $null
            Path = $null
            Message = "Pillow library not installed in detected Python (run: pip install Pillow)"
        }
    }
} else {
    $results["python"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "Python interpreter not found in PATH"
    }
    $results["pillow"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "Requires Python interpreter"
    }
}

# -------------------------------------------------------------
# 4. Foundation: Node.js & npm / npx (Node min: 18.0, npm/npx min: 9.0)
# -------------------------------------------------------------
$nodeMin = "18.0"
$npmMin = "9.0"

$nodeCmd = Get-Command node.exe, node -ErrorAction SilentlyContinue | Select-Object -First 1
if ($nodeCmd) {
    $res = Run-CommandWithTimeout -Command $nodeCmd.Source -Arguments "-v"
    if ($res.Success) {
        $nVer = $res.Output.TrimStart('v')
        $nSat = Test-VersionSatisfied -Actual $nVer -Minimum $nodeMin
        $results["node"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = if ($nSat) { "OK" } else { "Outdated" }
            Version = $nVer
            Path = $nodeCmd.Source
            Message = if (-not $nSat) { "Detected Node.js ($nVer) is below minimum required ($nodeMin)" } else { $null }
        }
    } else {
        $results["node"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = "Error"
            Version = "Unknown"
            Path = $nodeCmd.Source
            Message = "node -v failed: $($res.Output)"
        }
    }
} else {
    $results["node"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "node executable not found in PATH"
    }
}

$npmCmd = Get-Command npm.cmd, npm -ErrorAction SilentlyContinue | Select-Object -First 1
if ($npmCmd) {
    $res = Run-CommandWithTimeout -Command $npmCmd.Source -Arguments "-v"
    if ($res.Success) {
        $npmVer = $res.Output.Trim()
        $npmSat = Test-VersionSatisfied -Actual $npmVer -Minimum $npmMin
        $results["npm"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = if ($npmSat) { "OK" } else { "Outdated" }
            Version = $npmVer
            Path = $npmCmd.Source
            Message = if (-not $npmSat) { "Detected npm ($npmVer) is below minimum required ($npmMin)" } else { $null }
        }
    } else {
        $results["npm"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = "Error"
            Version = "Unknown"
            Path = $npmCmd.Source
            Message = "npm -v failed: $($res.Output)"
        }
    }
} else {
    $results["npm"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "npm not found in PATH"
    }
}

$npxCmd = Get-Command npx.cmd, npx -ErrorAction SilentlyContinue | Select-Object -First 1
if ($npxCmd) {
    $res = Run-CommandWithTimeout -Command $npxCmd.Source -Arguments "-v"
    if ($res.Success) {
        $npxVer = $res.Output.Trim()
        $npxSat = Test-VersionSatisfied -Actual $npxVer -Minimum $npmMin
        $results["npx"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = if ($npxSat) { "OK" } else { "Outdated" }
            Version = $npxVer
            Path = $npxCmd.Source
            Message = if (-not $npxSat) { "Detected npx ($npxVer) is below minimum required ($npmMin)" } else { $null }
        }
    } else {
        $results["npx"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = "Error"
            Version = "Unknown"
            Path = $npxCmd.Source
            Message = "npx -v failed: $($res.Output)"
        }
    }
} else {
    $results["npx"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "npx not found in PATH"
    }
}

# -------------------------------------------------------------
# 5. Foundation: AI Agents (Gemini CLI / Codex CLI - Optional)
# -------------------------------------------------------------
$geminiCmd = Get-Command gemini.cmd, gemini -ErrorAction SilentlyContinue | Select-Object -First 1
if ($geminiCmd) {
    $res = Run-CommandWithTimeout -Command $geminiCmd.Source -Arguments "--version"
    $results["gemini_cli"] = [ordered]@{
        Category = "AI Agents (Optional)"
        Required = $false
        Status = if ($res.Success) { "OK" } else { "Error" }
        Version = $res.Output
        Path = $geminiCmd.Source
    }
} else {
    $results["gemini_cli"] = [ordered]@{
        Category = "AI Agents (Optional)"
        Required = $false
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "Gemini CLI not found in PATH (install: npm install -g @google/gemini-cli)"
    }
}

$codexCmd = Get-Command codex.cmd, codex -ErrorAction SilentlyContinue | Select-Object -First 1
if ($codexCmd) {
    $res = Run-CommandWithTimeout -Command $codexCmd.Source -Arguments "--version"
    $results["codex_cli"] = [ordered]@{
        Category = "AI Agents (Optional)"
        Required = $false
        Status = if ($res.Success) { "OK" } else { "Error" }
        Version = $res.Output
        Path = $codexCmd.Source
    }
} else {
    $results["codex_cli"] = [ordered]@{
        Category = "AI Agents (Optional)"
        Required = $false
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "Codex CLI not found in PATH"
    }
}

# -------------------------------------------------------------
# 6. Future Engine Phase: Godot 4.x (Required for I00-P03+)
# -------------------------------------------------------------
$detectedGodot = $null
$explicitPathFailed = $false
$explicitFailureMessage = $null

if (-not [string]::IsNullOrWhiteSpace($GodotPath)) {
    if (Test-Path $GodotPath) {
        $detectedGodot = (Resolve-Path $GodotPath).Path
    } else {
        $explicitPathFailed = $true
        $explicitFailureMessage = "Specified Godot path does not exist: $GodotPath"
    }
} elseif (-not [string]::IsNullOrWhiteSpace($env:GODOT_BIN) -and (Test-Path $env:GODOT_BIN)) {
    $detectedGodot = (Resolve-Path $env:GODOT_BIN).Path
} elseif (-not [string]::IsNullOrWhiteSpace($env:GODOT4_BIN) -and (Test-Path $env:GODOT4_BIN)) {
    $detectedGodot = (Resolve-Path $env:GODOT4_BIN).Path
} else {
    # Check system PATH
    $gCmd = Get-Command godot.exe, godot4.exe, godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($gCmd) {
        $detectedGodot = $gCmd.Source
    } else {
        # Check standard installation locations (generic only, no machine-specific hardcoded paths)
        $standardLocations = @(
            "${env:ProgramFiles}\Godot\godot.exe",
            "${env:ProgramFiles}\Godot\Godot_v4.exe",
            "${env:ProgramFiles(x86)}\Steam\steamapps\common\Godot Engine\godot.exe",
            "$env:LOCALAPPDATA\Programs\Godot\godot.exe",
            "$env:USERPROFILE\scoop\shims\godot.exe",
            "${env:ProgramData}\chocolatey\bin\godot.exe"
        )
        foreach ($loc in $standardLocations) {
            if (Test-Path $loc) {
                $detectedGodot = $loc
                break
            }
        }
    }
}

if ($explicitPathFailed) {
    $results["godot4"] = [ordered]@{
        Category = "Engine (I00-P03+)"
        Required = $FailOnMissingEngine.IsPresent
        Status = "Missing"
        Version = $null
        Path = $GodotPath
        Message = $explicitFailureMessage
    }
} elseif ($detectedGodot) {
    $res = Run-CommandWithTimeout -Command $detectedGodot -Arguments "--version"
    $detectedVer = if ($res.Success) { $res.Output.Trim() } else { $null }
    $isV4 = ($res.Success -and ($detectedVer -match '^4\.'))
    $isExactRef = ($res.Success -and ($detectedVer -eq $ExpectedGodotVersion))

    $status = "OK"
    $msg = $null

    if (-not $res.Success) {
        $status = "Error"
        $msg = "Godot binary failed to execute: $($res.Output)"
    } elseif (-not $isV4) {
        $status = "VersionMismatch"
        $msg = "Detected Godot version is not 4.x ($detectedVer)"
    } elseif (-not $isExactRef) {
        if ($FailOnMissingEngine.IsPresent) {
            $status = "VersionMismatch"
            $msg = "Detected Godot version ($detectedVer) does not match project reference version ($ExpectedGodotVersion)"
        } else {
            $status = "OK"
            $msg = "Detected version ($detectedVer) differs from project reference ($ExpectedGodotVersion)"
        }
    }

    $results["godot4"] = [ordered]@{
        Category = "Engine (I00-P03+)"
        Required = $FailOnMissingEngine.IsPresent
        Status = $status
        Version = $detectedVer
        Path = $detectedGodot
        Message = $msg
    }
} else {
    $results["godot4"] = [ordered]@{
        Category = "Engine (I00-P03+)"
        Required = $FailOnMissingEngine.IsPresent
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "Godot 4 executable not found. Pass -GodotPath, set GODOT_BIN, or place in PATH."
    }
}

# -------------------------------------------------------------
# 7. Optional Tooling & MCP Integrations
# -------------------------------------------------------------
$rgCmd = Get-Command rg.exe, ripgrep.exe, rg -ErrorAction SilentlyContinue | Select-Object -First 1
if ($rgCmd) {
    $res = Run-CommandWithTimeout -Command $rgCmd.Source -Arguments "--version"
    $rgSuccess = ($res.Success -and $res.ExitCode -eq 0 -and ($res.Output -match 'ripgrep (\d+\.\d+\.\d+)'))
    $results["ripgrep"] = [ordered]@{
        Category = "Optional"
        Required = $false
        Status = if ($rgSuccess) { "OK" } else { "Error" }
        Version = if ($rgSuccess) { $Matches[1] } else { $null }
        Path = $rgCmd.Source
        Message = if (-not $rgSuccess) { "rg execution failed: $($res.Output)" } else { $null }
    }
} else {
    $results["ripgrep"] = [ordered]@{
        Category = "Optional"
        Required = $false
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "ripgrep (rg) not found in PATH (useful for fast code searches)"
    }
}

$cbmPath = "$env:LOCALAPPDATA\Programs\codebase-memory-mcp\codebase-memory-mcp.exe"
if (Test-Path $cbmPath) {
    $res = Run-CommandWithTimeout -Command $cbmPath -Arguments "--version"
    $cbmSuccess = ($res.Success -and $res.ExitCode -eq 0 -and ($res.Output -match 'codebase-memory-mcp\s+(\d+\.\d+\.\d+)'))
    $results["codebase_memory_mcp"] = [ordered]@{
        Category = "Optional MCP"
        Required = $false
        Status = if ($cbmSuccess) { "OK" } else { "Error" }
        Version = if ($cbmSuccess) { $Matches[1] } else { $res.Output.Trim() }
        Path = $cbmPath
        Message = if (-not $cbmSuccess) { "codebase-memory-mcp failed: $($res.Output)" } else { $null }
    }
} else {
    $results["codebase_memory_mcp"] = [ordered]@{
        Category = "Optional MCP"
        Required = $false
        Status = "Missing"
        Version = $null
        Path = $null
        Message = "Local codebase-memory-mcp binary not found at standard path"
    }
}

# -------------------------------------------------------------
# Output Formatting
# -------------------------------------------------------------
if ($Json) {
    $results | ConvertTo-Json -Depth 4
} else {
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "  Triumvirat - Environment Diagnostic Doctor (I00-P04)" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""

    $categories = @()
    foreach ($entry in $results.Values) {
        $c = $entry["Category"]
        if ($categories -notcontains $c) {
            $categories += $c
        }
    }

    foreach ($cat in $categories) {
        Write-Host "[$cat]" -ForegroundColor Yellow
        foreach ($key in $results.Keys) {
            $val = $results[$key]
            if ($val["Category"] -ne $cat) { continue }
            $status = $val["Status"]
            $statusColor = switch ($status) {
                "OK" { "Green" }
                "Missing" { if ($val["Required"]) { "Red" } else { "DarkGray" } }
                default { "Yellow" }
            }
            $reqText = if ($val["Required"]) { "(Required)" } else { "(Optional)" }
            $ver = $val["Version"]
            $verText = if ($ver) { "v$ver" } else { "not available" }

            Write-Host ("  {0,-20} {1,-10} {2,-12} {3}" -f $key, $status, $reqText, $verText) -ForegroundColor $statusColor

            if ($Detailed -and $val["Path"]) {
                Write-Host ("    Path: {0}" -f $val["Path"]) -ForegroundColor DarkGray
            }
            if ($val["Message"] -and ($status -ne "OK" -or $Detailed)) {
                Write-Host ("    Note: {0}" -f $val["Message"]) -ForegroundColor DarkYellow
            }
        }
        Write-Host ""
    }
}

# -------------------------------------------------------------
# Exit Code Calculation
# -------------------------------------------------------------
$hasFailure = $false
foreach ($entry in $results.Values) {
    if ($entry["Required"] -and $entry["Status"] -ne "OK") {
        $hasFailure = $true
        break
    }
}

if ($hasFailure) {
    if (-not $Json) {
        Write-Host "RESULT: FAILED - One or more required dependencies are missing or non-operational." -ForegroundColor Red
    }
    exit 1
} else {
    if (-not $Json) {
        Write-Host "RESULT: PASSED - All required environment dependencies are operational." -ForegroundColor Green
    }
    exit 0
}
