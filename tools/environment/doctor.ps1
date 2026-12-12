<#
.SYNOPSIS
    Environment Diagnostic Script for Triumvirat.
.DESCRIPTION
    Checks availability, versions, and operational status of required and optional
    tools for Triumvirat development. Distinguishes current foundation dependencies
    from upcoming engine/gameplay requirements.
.PARAMETER GodotPath
    Explicit path to the Godot 4 executable. If omitted, checks environment variables
    (GODOT_BIN, GODOT4_BIN), system PATH, and common default locations.
.PARAMETER Json
    Outputs structured JSON instead of human-readable text.
.PARAMETER Detailed
    Shows expanded diagnostic details (executable paths, raw versions).
.PARAMETER FailOnMissingEngine
    Treats missing Godot 4 as a hard failure (exit code 1). By default, Godot is
    flagged as required for I00-P03+ without blocking I00-P02 foundation tasks.
#>
[CmdletBinding()]
param(
    [string]$GodotPath = "",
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

$results = [ordered]@{}

# -------------------------------------------------------------
# 1. Foundation: Git
# -------------------------------------------------------------
$gitCmd = Get-Command git -ErrorAction SilentlyContinue | Select-Object -First 1
if ($gitCmd) {
    $res = Run-CommandWithTimeout -Command "git" -Arguments "--version"
    if ($res.Success -and $res.Output -match 'git version (\d+\.\d+[\.\d\w-]*)') {
        $results["git"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = "OK"
            Version = $Matches[1]
            Path = $gitCmd.Source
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
# 2. Foundation: PowerShell
# -------------------------------------------------------------
$psVer = $PSVersionTable.PSVersion.ToString()
$results["powershell"] = [ordered]@{
    Category = "Foundation"
    Required = $true
    Status = "OK"
    Version = $psVer
    Path = (Get-Process -Id $PID).Path
}

# -------------------------------------------------------------
# 3. Foundation: Python & Pillow
# -------------------------------------------------------------
$pythonExecutable = $null
$pyCmd = Get-Command python.exe, py.exe, python, py -ErrorAction SilentlyContinue | Select-Object -First 1
if ($pyCmd) {
    $pythonExecutable = $pyCmd.Source
}

if ($pythonExecutable) {
    $verRes = Run-CommandWithTimeout -Command $pythonExecutable -Arguments "--version"
    $pyVer = if ($verRes.Output -match 'Python (\d+\.\d+\.\d+)') { $Matches[1] } else { $verRes.Output }

    $results["python"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = if ($verRes.Success) { "OK" } else { "Error" }
        Version = $pyVer
        Path = $pythonExecutable
    }

    # Check Pillow through detected Python
    $pilRes = Run-CommandWithTimeout -Command $pythonExecutable -Arguments '-c "import PIL; print(PIL.__version__)"'
    if ($pilRes.Success -and -not [string]::IsNullOrWhiteSpace($pilRes.Output)) {
        $results["pillow"] = [ordered]@{
            Category = "Foundation"
            Required = $true
            Status = "OK"
            Version = $pilRes.Output.Trim()
            Path = "via $pythonExecutable"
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
# 4. Foundation: Node.js & npm / npx
# -------------------------------------------------------------
$nodeCmd = Get-Command node.exe, node -ErrorAction SilentlyContinue | Select-Object -First 1
if ($nodeCmd) {
    $res = Run-CommandWithTimeout -Command $nodeCmd.Source -Arguments "-v"
    $results["node"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = if ($res.Success) { "OK" } else { "Error" }
        Version = $res.Output.TrimStart('v')
        Path = $nodeCmd.Source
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
    $results["npm"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = if ($res.Success) { "OK" } else { "Error" }
        Version = $res.Output
        Path = $npmCmd.Source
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
    $results["npx"] = [ordered]@{
        Category = "Foundation"
        Required = $true
        Status = if ($res.Success) { "OK" } else { "Error" }
        Version = $res.Output
        Path = $npxCmd.Source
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
# 5. Foundation: AI Agents (Gemini CLI / Codex CLI)
# -------------------------------------------------------------
$geminiCmd = Get-Command gemini.cmd, gemini -ErrorAction SilentlyContinue | Select-Object -First 1
if ($geminiCmd) {
    $res = Run-CommandWithTimeout -Command $geminiCmd.Source -Arguments "--version"
    $results["gemini_cli"] = [ordered]@{
        Category = "Foundation"
        Required = $false
        Status = if ($res.Success) { "OK" } else { "Error" }
        Version = $res.Output
        Path = $geminiCmd.Source
    }
} else {
    $results["gemini_cli"] = [ordered]@{
        Category = "Foundation"
        Required = $false
        Status = "Missing"
        Version = $null
        Path = $null
    }
}

$codexCmd = Get-Command codex.cmd, codex -ErrorAction SilentlyContinue | Select-Object -First 1
if ($codexCmd) {
    $res = Run-CommandWithTimeout -Command $codexCmd.Source -Arguments "--version"
    $results["codex_cli"] = [ordered]@{
        Category = "Foundation"
        Required = $false
        Status = if ($res.Success) { "OK" } else { "Error" }
        Version = $res.Output
        Path = $codexCmd.Source
    }
} else {
    $results["codex_cli"] = [ordered]@{
        Category = "Foundation"
        Required = $false
        Status = "Missing"
        Version = $null
        Path = $null
    }
}

# -------------------------------------------------------------
# 6. Future Engine Phase: Godot 4.x (Required for I00-P03+)
# -------------------------------------------------------------
$detectedGodot = $null
if (-not [string]::IsNullOrWhiteSpace($GodotPath)) {
    if (Test-Path $GodotPath) {
        $detectedGodot = (Resolve-Path $GodotPath).Path
    } else {
        $detectedGodot = $null
        # Explicit path provided but not found
        $results["godot4"] = [ordered]@{
            Category = "Engine (I00-P03+)"
            Required = $FailOnMissingEngine.IsPresent
            Status = "Missing"
            Version = $null
            Path = $GodotPath
            Message = "Specified Godot path does not exist: $GodotPath"
        }
    }
} elseif (-not [string]::IsNullOrWhiteSpace($env:GODOT_BIN) -and (Test-Path $env:GODOT_BIN)) {
    $detectedGodot = (Resolve-Path $env:GODOT_BIN).Path
} elseif (-not [string]::IsNullOrWhiteSpace($env:GODOT4_BIN) -and (Test-Path $env:GODOT4_BIN)) {
    $detectedGodot = (Resolve-Path $env:GODOT4_BIN).Path
} else {
    $gCmd = Get-Command godot.exe, godot4.exe, godot -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($gCmd) {
        $detectedGodot = $gCmd.Source
    } else {
        $candidates = @(
            "D:\Temp\Godot_v4.7.2-stable_win64_console.exe",
            "D:\Temp\Godot_v4.7.2-stable_win64.exe",
            "C:\Program Files\Godot\godot.exe"
        )
        foreach ($c in $candidates) {
            if (Test-Path $c) {
                $detectedGodot = $c
                break
            }
        }
    }
}

if ($detectedGodot) {
    $res = Run-CommandWithTimeout -Command $detectedGodot -Arguments "--version"
    $isV4 = $res.Output -match '^4\.'
    $results["godot4"] = [ordered]@{
        Category = "Engine (I00-P03+)"
        Required = $FailOnMissingEngine.IsPresent
        Status = if ($res.Success -and $isV4) { "OK" } else { "VersionMismatch" }
        Version = $res.Output
        Path = $detectedGodot
        Message = if (-not $isV4) { "Detected Godot version is not 4.x ($($res.Output))" } else { $null }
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
    $results["ripgrep"] = [ordered]@{
        Category = "Optional"
        Required = $false
        Status = "OK"
        Version = if ($res.Output -match 'ripgrep (\d+\.\d+\.\d+)') { $Matches[1] } else { $res.Output }
        Path = $rgCmd.Source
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
    $results["codebase_memory_mcp"] = [ordered]@{
        Category = "Optional MCP"
        Required = $false
        Status = "OK"
        Version = $res.Output.Trim()
        Path = $cbmPath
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
    Write-Host "  Triumvirat - Environment Diagnostic Doctor (I00-P02)" -ForegroundColor Cyan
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
        Write-Host "RESULT: PASSED - All foundation environment dependencies are operational." -ForegroundColor Green
    }
    exit 0
}
