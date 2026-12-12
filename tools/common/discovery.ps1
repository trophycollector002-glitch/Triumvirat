# Shared Environment Discovery and Process Execution Helper for Triumvirat
# Used by doctor.ps1, validate.ps1, and build_windows.ps1

$GODOT_REFERENCE_VERSION = "4.7.2.stable.official.ed1daf0bf"

function Run-ProcessWithTimeout {
    param(
        [string]$Command,
        [string]$Arguments = "",
        [int]$TimeoutSeconds = 60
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
            return @{ Success = $false; Output = ""; StdErr = "Failed to start process"; ExitCode = -1; TimedOut = $false }
        }

        $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
        $stderrTask = $proc.StandardError.ReadToEndAsync()

        if ($proc.WaitForExit($TimeoutSeconds * 1000)) {
            $out = $stdoutTask.Result.Trim()
            $err = $stderrTask.Result.Trim()
            return @{
                Success = ($proc.ExitCode -eq 0)
                Output = $out
                StdErr = $err
                ExitCode = $proc.ExitCode
                TimedOut = $false
            }
        } else {
            try {
                # Terminate child process and all its children safely
                & taskkill.exe /F /T /PID $proc.Id *>$null
            } catch {
                try { $proc.Kill() } catch {}
            }
            return @{
                Success = $false
                Output = ""
                StdErr = "Execution timed out after ${TimeoutSeconds}s"
                ExitCode = -2
                TimedOut = $true
            }
        }
    } catch {
        return @{ Success = $false; Output = ""; StdErr = $_.Exception.Message; ExitCode = -1; TimedOut = $false }
    }
}

function Resolve-GodotBinary {
    param(
        [string]$ExplicitPath = ""
    )

    $result = [ordered]@{
        Path = $null
        Version = $null
        IsV4 = $false
        IsExactRef = $false
        Error = $null
    }

    # 1. If explicit path provided, check ONLY this path (no silent fallback!)
    if (-not [string]::IsNullOrWhiteSpace($ExplicitPath)) {
        if (-not (Test-Path $ExplicitPath)) {
            $result.Error = "Specified Godot path does not exist: $ExplicitPath"
            return $result
        }
        $resolved = (Resolve-Path $ExplicitPath).Path
        $res = Run-ProcessWithTimeout -Command $resolved -Arguments "--version" -TimeoutSeconds 10
        if (-not $res.Success) {
            $result.Error = "Failed to execute specified Godot binary ($resolved): $($res.StdErr)"
            return $result
        }
        $ver = $res.Output.Trim()
        $result.Path = $resolved
        $result.Version = $ver
        $result.IsV4 = ($ver -match '^4\.')
        $result.IsExactRef = ($ver -eq $GODOT_REFERENCE_VERSION)
        if (-not $result.IsExactRef) {
            $result.Error = "Detected Godot version ($ver) does not match project reference ($GODOT_REFERENCE_VERSION)"
        }
        return $result
    }

    # 2. Check GODOT_BIN environment variable
    if (-not [string]::IsNullOrWhiteSpace($env:GODOT_BIN) -and (Test-Path $env:GODOT_BIN)) {
        $p = (Resolve-Path $env:GODOT_BIN).Path
        $res = Run-ProcessWithTimeout -Command $p -Arguments "--version" -TimeoutSeconds 10
        if ($res.Success) {
            $ver = $res.Output.Trim()
            $result.Path = $p
            $result.Version = $ver
            $result.IsV4 = ($ver -match '^4\.')
            $result.IsExactRef = ($ver -eq $GODOT_REFERENCE_VERSION)
            return $result
        }
    }

    # 3. Check GODOT4_BIN environment variable
    if (-not [string]::IsNullOrWhiteSpace($env:GODOT4_BIN) -and (Test-Path $env:GODOT4_BIN)) {
        $p = (Resolve-Path $env:GODOT4_BIN).Path
        $res = Run-ProcessWithTimeout -Command $p -Arguments "--version" -TimeoutSeconds 10
        if ($res.Success) {
            $ver = $res.Output.Trim()
            $result.Path = $p
            $result.Version = $ver
            $result.IsV4 = ($ver -match '^4\.')
            $result.IsExactRef = ($ver -eq $GODOT_REFERENCE_VERSION)
            return $result
        }
    }

    # 4. Check system PATH
    $cmd = Get-Command godot.exe, godot4.exe, godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) {
        $p = $cmd.Source
        $res = Run-ProcessWithTimeout -Command $p -Arguments "--version" -TimeoutSeconds 10
        if ($res.Success) {
            $ver = $res.Output.Trim()
            $result.Path = $p
            $result.Version = $ver
            $result.IsV4 = ($ver -match '^4\.')
            $result.IsExactRef = ($ver -eq $GODOT_REFERENCE_VERSION)
            return $result
        }
    }

    # 5. Check standard generic installation locations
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
            $res = Run-ProcessWithTimeout -Command $loc -Arguments "--version" -TimeoutSeconds 10
            if ($res.Success) {
                $ver = $res.Output.Trim()
                $result.Path = $loc
                $result.Version = $ver
                $result.IsV4 = ($ver -match '^4\.')
                $result.IsExactRef = ($ver -eq $GODOT_REFERENCE_VERSION)
                return $result
            }
        }
    }

    $result.Error = "Godot 4 executable not found. Pass -GodotPath, set GODOT_BIN, or install to a standard location."
    return $result
}

function Resolve-PythonBinary {
    $pyCmd = Get-Command python.exe, py.exe, python, py -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($pyCmd) {
        return $pyCmd.Source
    }
    return "python"
}
