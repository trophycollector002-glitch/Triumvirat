<#
.SYNOPSIS
    Automated Windows Build Pipeline for Triumvirat.
.DESCRIPTION
    Builds the standalone Windows executable for Triumvirat:
    1. Resolves and validates Godot 4.7.2 engine binary
    2. Verifies matching release export templates
    3. Runs the mandatory automated validation gate (validate.ps1)
    4. Exports to an isolated staging directory
    5. Smoke-tests the staged standalone executable
    6. Safely promotes the build to build/windows/Triumvirat.exe
    7. Generates build provenance manifest (build/windows/build-info.json)
.PARAMETER GodotPath
    Explicit path to the Godot 4 executable.
.PARAMETER SkipValidation
    Bypasses validation gate (for emergency local testing only).
#>
[CmdletBinding()]
param(
    [string]$GodotPath = "",
    [switch]$SkipValidation
)

Set-StrictMode -Off

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $RepoRoot

. (Join-Path $PSScriptRoot "..\common\discovery.ps1")

$ErrorActionPreference = "Continue"

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  Triumvirat - Windows Build & Export Pipeline (I00-P05)" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "Repository Root: $RepoRoot" -ForegroundColor DarkGray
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
# 3. Validation Gate
# -------------------------------------------------------------
if (-not $SkipValidation) {
    Write-Host "[Step 2/5] Running Mandatory Validation Gate..." -ForegroundColor Yellow
    $valScript = Join-Path $RepoRoot "tools\validation\validate.ps1"
    $valRes = Run-ProcessWithTimeout -Command "powershell.exe" -Arguments "-NoProfile -ExecutionPolicy Bypass -File `"$valScript`" -GodotPath `"$resolvedGodot`"" -TimeoutSeconds 180

    if (-not $valRes.Success) {
        Write-Host "CRITICAL: Validation gate failed! Build aborted to prevent publishing broken build." -ForegroundColor Red
        if ($valRes.Output) { Write-Host $valRes.Output }
        exit 1
    }
    Write-Host "  -> Validation gate PASSED.`n" -ForegroundColor Green
} else {
    Write-Host "[Step 2/5] Validation Gate SKIPPED (-SkipValidation specified).`n" -ForegroundColor DarkYellow
}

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
# 6. Safe Promotion & Provenance Generation
# -------------------------------------------------------------
Write-Host "[Step 5/5] Promoting Build to Canonical Location..." -ForegroundColor Yellow
$canonicalDir = Join-Path $RepoRoot "build\windows"
if (-not (Test-Path $canonicalDir)) {
    New-Item -ItemType Directory -Path $canonicalDir -Force | Out-Null
}

$canonicalExe = Join-Path $canonicalDir "Triumvirat.exe"
$backupExe = Join-Path $canonicalDir "Triumvirat.exe.bak"

# Check if target is locked
if (Test-Path $canonicalExe) {
    try {
        $stream = [System.IO.File]::Open($canonicalExe, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        $stream.Close()
    } catch {
        Write-Host "CRITICAL: Cannot replace $canonicalExe because it is currently running or locked by another process." -ForegroundColor Red
        Write-Host "Please close any running Triumvirat instances and try again." -ForegroundColor Yellow
        Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
        exit 1
    }
    # Create backup before replacing
    Move-Item -Path $canonicalExe -Destination $backupExe -Force
}

try {
    Move-Item -Path $stagingExe -Destination $canonicalExe -Force
    if (Test-Path $backupExe) {
        Remove-Item -Path $backupExe -Force -ErrorAction SilentlyContinue
    }
} catch {
    Write-Host "CRITICAL: Failed to promote staged executable to $($canonicalExe): $_" -ForegroundColor Red
    if (Test-Path $backupExe) {
        Move-Item -Path $backupExe -Destination $canonicalExe -Force
        Write-Host "Restored previous functional build from backup." -ForegroundColor Yellow
    }
    Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}

# Clean up staging
Remove-Item -Path $stagingDir -Recurse -Force -ErrorAction SilentlyContinue

# Record build provenance manifest
$gitCommit = (& git rev-parse HEAD 2>$null).Trim()
$gitBranch = (& git rev-parse --abbrev-ref HEAD 2>$null).Trim()
$gitDirty = [bool]((& git status --porcelain 2>$null).Trim())
$exeHash = (Get-FileHash -Path $canonicalExe -Algorithm SHA256).Hash
$finalSize = (Get-Item $canonicalExe).Length

$provenance = [ordered]@{
    project_name = "Triumvirat"
    current_iteration = "I00"
    current_task = "I00-P05"
    version = "0.0.1-pre"
    canonical_executable = "build/windows/Triumvirat.exe"
    file_size_bytes = $finalSize
    sha256_hash = $exeHash
    godot_version = $godotInfo.Version
    build_timestamp_utc = [DateTime]::UtcNow.ToString("o")
    git_commit = $gitCommit
    git_branch = $gitBranch
    working_tree_dirty = $gitDirty
    export_preset = "Windows Desktop"
    renderer = "gl_compatibility"
    reference_resolution = "1920x1080"
    validation_status = if ($SkipValidation) { "SKIPPED" } else { "PASSED" }
    smoke_test_status = "PASSED"
}

$manifestPath = Join-Path $canonicalDir "build-info.json"
$provenance | ConvertTo-Json -Depth 4 | Set-Content -Path $manifestPath -Encoding UTF8

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  BUILD SUCCESSFUL" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "Executable Path : $canonicalExe" -ForegroundColor White
Write-Host "File Size       : $([Math]::Round($finalSize / 1MB, 2)) MB ($finalSize bytes)" -ForegroundColor White
Write-Host "SHA-256 Hash    : $exeHash" -ForegroundColor White
Write-Host "Build Manifest  : $manifestPath" -ForegroundColor White
Write-Host ""
Write-Host "To launch the game directly:" -ForegroundColor Yellow
Write-Host "  & `"$canonicalExe`"" -ForegroundColor Cyan
Write-Host ""

exit 0
