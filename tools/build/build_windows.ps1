<#
.SYNOPSIS
    Automated Windows Build Pipeline for Triumvirat.
.DESCRIPTION
    Builds the standalone Windows executable for Triumvirat:
    1. Resolves and validates Godot 4.7.2 engine binary
    2. Verifies matching release export templates
    3. Runs the mandatory automated validation gate (validate.ps1 -RequireAll)
    4. Exports to an isolated staging directory
    5. Smoke-tests the staged standalone executable
    6. Generates and validates the staged build provenance manifest
    7. Safely promotes the executable and manifest pair to build/windows/
.PARAMETER GodotPath
    Explicit path to the Godot 4 executable.
.PARAMETER Iteration
    Target iteration identifier (e.g. "I00"). If omitted, dynamically extracted from STATUS.md.
.PARAMETER Task
    Target task identifier (e.g. "I00-VAL01"). If omitted, dynamically extracted from STATUS.md.
.PARAMETER AppVersion
    Application semantic version (e.g. "0.0.1-pre"). If omitted, dynamically extracted from project metadata.
#>
[CmdletBinding()]
param(
    [string]$GodotPath = "",
    [string]$Iteration = "",
    [string]$Task = "",
    [string]$AppVersion = ""
)

Set-StrictMode -Off

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $RepoRoot

. (Join-Path $PSScriptRoot "..\common\discovery.ps1")

# -------------------------------------------------------------
# Dynamic Project Metadata Discovery (R03)
# -------------------------------------------------------------
$projectName = "Triumvirat"
$projectFile = Join-Path $RepoRoot "project.godot"
if (Test-Path $projectFile) {
    $projContent = Get-Content -Path $projectFile -Raw
    if ($projContent -match '(?m)^config/name="([^"]+)"') {
        $projectName = $Matches[1].Trim()
    }
    if (-not $AppVersion -and $projContent -match '(?m)^config/version="([^"]+)"') {
        $AppVersion = $Matches[1].Trim()
    }
}

$statusFile = Join-Path $RepoRoot "STATUS.md"
if (Test-Path $statusFile) {
    $statusContent = Get-Content -Path $statusFile -Raw
    if (-not $Iteration -and $statusContent -match '(?m)^\s*-\s*\*\*Current Iteration\*\*:\s*`([^`\s—]+)') {
        $Iteration = $Matches[1].Trim()
    }
    if (-not $Task -and $statusContent -match '(?m)^\s*-\s*\*\*Last Implemented Task\*\*:\s*`\[([^\]]+)\]') {
        $Task = $Matches[1].Trim()
    }
    if (-not $AppVersion -and $statusContent -match '(?m)^\s*-\s*\*\*Current Version\*\*:\s*`?([^`\r\n]+)`?') {
        $verRaw = $Matches[1].Trim()
        if ($verRaw -match 'v?(\d+\.\d+\.\d+.*)') {
            $AppVersion = $verRaw
        }
    }
}

# Authoritative fallbacks if metadata is not yet populated
if (-not $Iteration) { $Iteration = "I00" }
if (-not $Task) { $Task = "I00-VAL01" }
if (-not $AppVersion) { $AppVersion = "0.0.1-pre" }

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  $projectName - Windows Build & Export Pipeline ($Iteration / $Task)" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "Repository Root: $RepoRoot" -ForegroundColor DarkGray
Write-Host "Build Target   : $projectName v$AppVersion ($Iteration / $Task)" -ForegroundColor DarkGray
Write-Host ""

# -------------------------------------------------------------
# 1. Resolve Godot Executable
# -------------------------------------------------------------
$godotInfo = Resolve-GodotBinary -ExplicitPath $GodotPath
if (-not $godotInfo.Path) {
    Write-Host "CRITICAL: $($godotInfo.Error)" -ForegroundColor Red
    exit 1
}
if (-not $godotInfo.IsExactRef) {
    Write-Host "CRITICAL: Detected Godot version ($($godotInfo.Version)) does not match reference version ($GODOT_REFERENCE_VERSION)." -ForegroundColor Red
    exit 1
}
$resolvedGodot = $godotInfo.Path
Write-Host "Godot Engine: $resolvedGodot ($($godotInfo.Version))`n" -ForegroundColor DarkGray

# -------------------------------------------------------------
# 2. Verify Windows Export Templates
# -------------------------------------------------------------
Write-Host "[Step 1/5] Verifying Export Templates..." -ForegroundColor Yellow
$templateDir = Join-Path $env:APPDATA "Godot\export_templates\4.7.2.stable"
$templateExe = Join-Path $templateDir "windows_release_x86_64.exe"

if (-not (Test-Path $templateExe)) {
    Write-Host "CRITICAL: Missing Godot 4.7.2 Windows release export template at:" -ForegroundColor Red
    Write-Host "  $templateExe" -ForegroundColor DarkRed
    Write-Host "Please install official Godot 4.7.2 export templates into %APPDATA%\Godot\export_templates\4.7.2.stable\" -ForegroundColor Yellow
    exit 1
}
Write-Host "  -> Verified matching release export template.`n" -ForegroundColor Green

# -------------------------------------------------------------
# 3. Mandatory Validation Gate (R01, R06, D022)
# -------------------------------------------------------------
Write-Host "[Step 2/5] Running Mandatory Validation Gate (-RequireAll)..." -ForegroundColor Yellow
$valScript = Join-Path $RepoRoot "tools\validation\validate.ps1"
$valRes = Run-ProcessWithTimeout -Command "powershell.exe" -Arguments "-NoProfile -ExecutionPolicy Bypass -File `"$valScript`" -GodotPath `"$resolvedGodot`" -RequireAll" -TimeoutSeconds 180

if (-not $valRes.Success -or ($valRes.Output -notmatch 'OVERALL RESULT: PASSED - All automated validation checks succeeded\.')) {
    Write-Host "CRITICAL: Mandatory validation gate failed! Build aborted to prevent publishing broken build." -ForegroundColor Red
    if ($valRes.Output) { Write-Host $valRes.Output }
    if ($valRes.StdErr) { Write-Host $valRes.StdErr -ForegroundColor Red }
    exit 1
}
Write-Host "  -> Mandatory validation gate PASSED (all checks executed cleanly).`n" -ForegroundColor Green

# -------------------------------------------------------------
# 4. Export to Isolated Staging Directory
# -------------------------------------------------------------
Write-Host "[Step 3/5] Exporting to Staging Directory..." -ForegroundColor Yellow
$stagingDir = Join-Path $RepoRoot "build\staging"
if (Test-Path $stagingDir) {
    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
}
New-Item -ItemType Directory -Path $stagingDir -Force | Out-Null

$stagingExe = Join-Path $stagingDir "Triumvirat.exe"

$exportRes = Run-ProcessWithTimeout -Command $resolvedGodot -Arguments "--headless --path `"$RepoRoot`" --export-release `"Windows Desktop`" `"$stagingExe`"" -TimeoutSeconds 120

if (-not $exportRes.Success -or -not (Test-Path $stagingExe)) {
    Write-Host "CRITICAL: Export failed with exit code $($exportRes.ExitCode)." -ForegroundColor Red
    if ($exportRes.Output) { Write-Host $exportRes.Output -ForegroundColor DarkGray }
    if ($exportRes.StdErr) { Write-Host $exportRes.StdErr -ForegroundColor Red }
    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}

$stagedSize = (Get-Item $stagingExe).Length
if ($stagedSize -lt 1000000) {
    Write-Host "CRITICAL: Exported executable is suspiciously small ($stagedSize bytes)." -ForegroundColor Red
    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}
Write-Host "  -> Exported staged executable ($([Math]::Round($stagedSize / 1MB, 2)) MB).`n" -ForegroundColor Green

# -------------------------------------------------------------
# 5. Smoke-Test Staged Executable
# -------------------------------------------------------------
Write-Host "[Step 4/5] Smoke-Testing Staged Standalone Executable..." -ForegroundColor Yellow
$pinfo = New-Object System.Diagnostics.ProcessStartInfo
$pinfo.FileName = $stagingExe
$pinfo.Arguments = "--headless --quit-after 30"
$pinfo.WorkingDirectory = $env:TEMP
$pinfo.RedirectStandardOutput = $true
$pinfo.RedirectStandardError = $true
$pinfo.UseShellExecute = $false
$pinfo.CreateNoWindow = $true

$proc = [System.Diagnostics.Process]::Start($pinfo)
$stdoutTask = $proc.StandardOutput.ReadToEndAsync()
$stderrTask = $proc.StandardError.ReadToEndAsync()

if ($proc.WaitForExit(30000)) {
    $smokeOut = $stdoutTask.Result.Trim()
    $smokeErr = $stderrTask.Result.Trim()
    if ($proc.ExitCode -ne 0 -or $smokeErr -match 'SCRIPT ERROR:|^ERROR:') {
        Write-Host "CRITICAL: Standalone executable smoke test failed (ExitCode: $($proc.ExitCode))." -ForegroundColor Red
        if ($smokeOut) { Write-Host $smokeOut -ForegroundColor DarkGray }
        if ($smokeErr) { Write-Host $smokeErr -ForegroundColor Red }
        Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
        exit 1
    }
} else {
    try { $proc.Kill() } catch {}
    Write-Host "CRITICAL: Staged executable smoke test timed out after 30s." -ForegroundColor Red
    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}
Write-Host "  -> Standalone executable smoke test PASSED.`n" -ForegroundColor Green

# -------------------------------------------------------------
# 6. Generate & Validate Staged Provenance Manifest (R02, R03)
# -------------------------------------------------------------
Write-Host "[Step 5/5] Generating Build Provenance & Promoting Build Pair..." -ForegroundColor Yellow
$gitCommit = (& git rev-parse HEAD 2>$null).Trim()
$gitBranch = (& git rev-parse --abbrev-ref HEAD 2>$null).Trim()
$gitDirty = [bool]((& git status --porcelain 2>$null).Trim())
$stagedHash = (Get-FileHash -Path $stagingExe -Algorithm SHA256).Hash

$stagingManifest = Join-Path $stagingDir "build-info.json"
$provenance = [ordered]@{
    project_name = $projectName
    current_iteration = $Iteration
    current_task = $Task
    version = $AppVersion
    canonical_executable = "build/windows/Triumvirat.exe"
    file_size_bytes = $stagedSize
    sha256_hash = $stagedHash
    godot_version = $godotInfo.Version
    build_timestamp_utc = [DateTime]::UtcNow.ToString("o")
    git_commit = $gitCommit
    git_branch = $gitBranch
    working_tree_dirty = $gitDirty
    export_preset = "Windows Desktop"
    renderer = "gl_compatibility"
    reference_resolution = "1920x1080"
    validation_status = "PASSED"
    smoke_test_status = "PASSED"
}

# Write staged manifest with terminating error handling (R04)
try {
    $provenance | ConvertTo-Json -Depth 4 | Set-Content -Path $stagingManifest -Encoding UTF8 -ErrorAction Stop
} catch {
    Write-Host "CRITICAL: Failed to write staged provenance manifest: $_" -ForegroundColor Red
    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}

# Pre-promotion validation: verify staged build pair consistency (R02)
if (-not (Test-Path $stagingExe) -or -not (Test-Path $stagingManifest)) {
    Write-Host "CRITICAL: Staged build pair is incomplete before promotion." -ForegroundColor Red
    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}
try {
    $manifestValidation = Get-Content -Path $stagingManifest -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
    if ($manifestValidation.sha256_hash -ne $stagedHash -or $manifestValidation.file_size_bytes -ne $stagedSize) {
        throw "Staged manifest values do not match staged executable."
    }
} catch {
    Write-Host "CRITICAL: Staged provenance manifest validation failed: $_" -ForegroundColor Red
    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}
Write-Host "  -> Staged build pair verified (executable & provenance manifest consistent)." -ForegroundColor Green

# -------------------------------------------------------------
# 7. Safe Build Promotion with Rollback (R02, R04, D022)
# -------------------------------------------------------------
$canonicalDir = Join-Path $RepoRoot "build\windows"
if (-not (Test-Path $canonicalDir)) {
    New-Item -ItemType Directory -Path $canonicalDir -Force -ErrorAction Stop | Out-Null
}

$canonicalExe = Join-Path $canonicalDir "Triumvirat.exe"
$canonicalManifest = Join-Path $canonicalDir "build-info.json"
$backupExe = Join-Path $canonicalDir "Triumvirat.exe.bak"
$backupManifest = Join-Path $canonicalDir "build-info.json.bak"

# Non-destructive running instance check (R04): do not forcibly terminate running PO instances
if (Test-Path $canonicalExe) {
    try {
        $stream = [System.IO.File]::Open($canonicalExe, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        $stream.Close()
    } catch {
        Write-Host "CRITICAL: Cannot replace $canonicalExe because it is currently running or locked by another process." -ForegroundColor Red
        Write-Host "Please close any running Triumvirat instances and retry. Existing build remains intact." -ForegroundColor Yellow
        Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
        exit 1
    }
}

$hasPreviousExe = Test-Path $canonicalExe
$hasPreviousManifest = Test-Path $canonicalManifest

# Stage backup of existing functional pair before promotion
try {
    if ($hasPreviousExe) {
        Move-Item -Path $canonicalExe -Destination $backupExe -Force -ErrorAction Stop
    }
    if ($hasPreviousManifest) {
        Move-Item -Path $canonicalManifest -Destination $backupManifest -Force -ErrorAction Stop
    }
} catch {
    Write-Host "CRITICAL: Failed to create safety backup of previous functional build pair: $_" -ForegroundColor Red
    if (Test-Path $backupExe -and -not (Test-Path $canonicalExe)) {
        Move-Item -Path $backupExe -Destination $canonicalExe -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path $backupManifest -and -not (Test-Path $canonicalManifest)) {
        Move-Item -Path $backupManifest -Destination $canonicalManifest -Force -ErrorAction SilentlyContinue
    }
    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}

# Promote staged pair to canonical location and verify
$promotionSucceeded = $false
try {
    Move-Item -Path $stagingExe -Destination $canonicalExe -Force -ErrorAction Stop
    Move-Item -Path $stagingManifest -Destination $canonicalManifest -Force -ErrorAction Stop

    # Verify canonical promoted pair
    if (-not (Test-Path $canonicalExe) -or -not (Test-Path $canonicalManifest)) {
        throw "Canonical file missing after promotion move."
    }
    $promotedHash = (Get-FileHash -Path $canonicalExe -Algorithm SHA256 -ErrorAction Stop).Hash
    if ($promotedHash -ne $stagedHash) {
        throw "Promoted executable SHA-256 ($promotedHash) does not match staged SHA-256 ($stagedHash)."
    }
    $promotedManifestJson = Get-Content -Path $canonicalManifest -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
    if ($promotedManifestJson.sha256_hash -ne $stagedHash) {
        throw "Promoted manifest SHA-256 ($($promotedManifestJson.sha256_hash)) does not match executable ($stagedHash)."
    }

    $promotionSucceeded = $true
    Write-Host "  -> Successfully promoted and verified canonical build pair.`n" -ForegroundColor Green
} catch {
    Write-Host "CRITICAL: Promotion of new build pair failed: $_" -ForegroundColor Red
    Write-Host "Restoring previous functional build pair from backup..." -ForegroundColor Yellow

    if (Test-Path $canonicalExe) {
        Remove-Item -Path $canonicalExe -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path $canonicalManifest) {
        Remove-Item -Path $canonicalManifest -Force -ErrorAction SilentlyContinue
    }
    if ($hasPreviousExe -and (Test-Path $backupExe)) {
        Move-Item -Path $backupExe -Destination $canonicalExe -Force -ErrorAction SilentlyContinue
        Write-Host "  -> Restored previous functional executable." -ForegroundColor Yellow
    }
    if ($hasPreviousManifest -and (Test-Path $backupManifest)) {
        Move-Item -Path $backupManifest -Destination $canonicalManifest -Force -ErrorAction SilentlyContinue
        Write-Host "  -> Restored previous functional manifest." -ForegroundColor Yellow
    }

    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}

# Clean up backups and staging upon confirmed successful promotion
if ($promotionSucceeded) {
    if (Test-Path $backupExe) {
        Remove-Item -Path $backupExe -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path $backupManifest) {
        Remove-Item -Path $backupManifest -Force -ErrorAction SilentlyContinue
    }
    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
}

$finalSize = (Get-Item $canonicalExe).Length

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  BUILD SUCCESSFUL" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "Executable Path : $canonicalExe" -ForegroundColor White
Write-Host "File Size       : $([Math]::Round($finalSize / 1MB, 2)) MB ($finalSize bytes)" -ForegroundColor White
Write-Host "SHA-256 Hash    : $stagedHash" -ForegroundColor White
Write-Host "Build Manifest  : $canonicalManifest" -ForegroundColor White
Write-Host "Build Version   : $projectName v$AppVersion ($Iteration / $Task)" -ForegroundColor White
Write-Host ""
Write-Host "To launch the game directly:" -ForegroundColor Yellow
Write-Host "  & `"$canonicalExe`"" -ForegroundColor Cyan
Write-Host ""

exit 0
