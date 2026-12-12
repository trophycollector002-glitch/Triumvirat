<#
.SYNOPSIS
    Unified Validation Command for Triumvirat.
.DESCRIPTION
    Orchestrates the entire automated validation suite:
    1. Environment diagnostics (doctor.ps1 with strict engine validation)
    2. Headless project import
    3. Headless GDScript test suite (tests/test_runner.gd)
    4. Python asset validator unit tests (tests/test_validate_assets.py)
    5. Production asset directory validation (assets/tiles)
    6. Main scene startup smoke test (30 frames)
    7. Repository hygiene and whitespace checks (git diff --check)
.PARAMETER GodotPath
    Explicit path to the Godot 4 executable.
.PARAMETER SkipDoctor
    Skips environment diagnostic step.
.PARAMETER SkipAssetTests
    Skips Python asset validator tests.
.PARAMETER Fast
    Runs a fast validation pass (skips doctor, runs GDScript tests and smoke test).
#>
[CmdletBinding()]
param(
    [string]$GodotPath = "",
    [switch]$SkipDoctor,
    [switch]$SkipAssetTests,
    [switch]$Fast
)

Set-StrictMode -Off

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $RepoRoot

$ErrorActionPreference = "Continue"

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  Triumvirat - Unified Automated Validation Suite (I00-P04)" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "Repository Root: $RepoRoot" -ForegroundColor DarkGray
Write-Host ""

$stepResults = [ordered]@{}
$overallFailed = $false

# Helper function to find Godot executable
function Resolve-GodotExecutable {
    param([string]$ExplicitPath)
    if (-not [string]::IsNullOrWhiteSpace($ExplicitPath) -and (Test-Path $ExplicitPath)) {
        return (Resolve-Path $ExplicitPath).Path
    }
    if (-not [string]::IsNullOrWhiteSpace($env:GODOT_BIN) -and (Test-Path $env:GODOT_BIN)) {
        return (Resolve-Path $env:GODOT_BIN).Path
    }
    if (-not [string]::IsNullOrWhiteSpace($env:GODOT4_BIN) -and (Test-Path $env:GODOT4_BIN)) {
        return (Resolve-Path $env:GODOT4_BIN).Path
    }
    $cmd = Get-Command godot.exe, godot4.exe, godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) {
        return $cmd.Source
    }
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
            return $loc
        }
    }
    return $null
}

$resolvedGodot = Resolve-GodotExecutable -ExplicitPath $GodotPath

# ---------------------------------------------------------------------------
# 1. Environment Diagnostics
# ---------------------------------------------------------------------------
if (-not $SkipDoctor -and -not $Fast) {
    Write-Host "[Step 1/7] Running Environment Diagnostics..." -ForegroundColor Yellow
    $doctorArgs = @("-ExecutionPolicy", "Bypass", "-File", "tools/environment/doctor.ps1", "-FailOnMissingEngine")
    if ($resolvedGodot) {
        $doctorArgs += @("-GodotPath", $resolvedGodot)
    }
    & powershell @doctorArgs
    if ($LASTEXITCODE -ne 0) {
        $stepResults["Environment Diagnostics"] = "FAILED"
        $overallFailed = $true
        Write-Host "  -> Environment diagnostics failed." -ForegroundColor Red
        Write-Host ""
    } else {
        $stepResults["Environment Diagnostics"] = "PASSED"
        Write-Host "  -> Environment diagnostics passed." -ForegroundColor Green
        Write-Host ""
    }
} else {
    $stepResults["Environment Diagnostics"] = "SKIPPED"
}

if (-not $resolvedGodot) {
    Write-Host "CRITICAL: Unable to locate Godot executable. Please pass -GodotPath or set GODOT_BIN." -ForegroundColor Red
    exit 1
}

# ---------------------------------------------------------------------------
# 2. Godot Headless Project Import
# ---------------------------------------------------------------------------
Write-Host "[Step 2/7] Running Godot Headless Project Import..." -ForegroundColor Yellow
& $resolvedGodot --headless --path $RepoRoot --editor --quit *>$null
if ($LASTEXITCODE -ne 0) {
    $stepResults["Project Import"] = "FAILED"
    $overallFailed = $true
    Write-Host "  -> Headless import failed with exit code $($LASTEXITCODE)." -ForegroundColor Red
    Write-Host ""
} else {
    $stepResults["Project Import"] = "PASSED"
    Write-Host "  -> Project imported successfully." -ForegroundColor Green
    Write-Host ""
}

# ---------------------------------------------------------------------------
# 3. Headless GDScript Test Suite
# ---------------------------------------------------------------------------
Write-Host "[Step 3/7] Running GDScript Test Suite..." -ForegroundColor Yellow
& $resolvedGodot --headless --path $RepoRoot --script res://tests/test_runner.gd
if ($LASTEXITCODE -ne 0) {
    $stepResults["GDScript Tests"] = "FAILED"
    $overallFailed = $true
    Write-Host "  -> GDScript test suite failed." -ForegroundColor Red
    Write-Host ""
} else {
    $stepResults["GDScript Tests"] = "PASSED"
    Write-Host "  -> GDScript test suite passed." -ForegroundColor Green
    Write-Host ""
}

# ---------------------------------------------------------------------------
# 4. Python Asset Validator Unit Tests
# ---------------------------------------------------------------------------
if (-not $SkipAssetTests -and -not $Fast) {
    Write-Host "[Step 4/7] Running Python Asset Validator Unit Tests..." -ForegroundColor Yellow
    python tests/test_validate_assets.py
    if ($LASTEXITCODE -ne 0) {
        $stepResults["Asset Validator Tests"] = "FAILED"
        $overallFailed = $true
        Write-Host "  -> Asset validator tests failed." -ForegroundColor Red
        Write-Host ""
    } else {
        $stepResults["Asset Validator Tests"] = "PASSED"
        Write-Host "  -> Asset validator tests passed." -ForegroundColor Green
        Write-Host ""
    }
} else {
    $stepResults["Asset Validator Tests"] = "SKIPPED"
}

# ---------------------------------------------------------------------------
# 5. Production Asset Directory Check
# ---------------------------------------------------------------------------
Write-Host "[Step 5/7] Checking Production Asset Directories..." -ForegroundColor Yellow
python tools/assets/validate_assets.py assets/tiles --profile tile
if ($LASTEXITCODE -ne 0) {
    $stepResults["Asset Directory Check"] = "FAILED"
    $overallFailed = $true
    Write-Host "  -> Asset directory validation failed." -ForegroundColor Red
    Write-Host ""
} else {
    $stepResults["Asset Directory Check"] = "PASSED"
    Write-Host "  -> Asset directory check completed cleanly." -ForegroundColor Green
    Write-Host ""
}

# ---------------------------------------------------------------------------
# 6. Main Scene Startup Smoke Test
# ---------------------------------------------------------------------------
Write-Host "[Step 6/7] Running Main Scene Startup Smoke Test (30 frames)..." -ForegroundColor Yellow
& $resolvedGodot --headless --path $RepoRoot --quit-after 30 *>$null
if ($LASTEXITCODE -ne 0) {
    $stepResults["Startup Smoke Test"] = "FAILED"
    $overallFailed = $true
    Write-Host "  -> Smoke test execution failed with exit code $($LASTEXITCODE)." -ForegroundColor Red
    Write-Host ""
} else {
    $stepResults["Startup Smoke Test"] = "PASSED"
    Write-Host "  -> Main scene loaded and executed cleanly." -ForegroundColor Green
    Write-Host ""
}

# ---------------------------------------------------------------------------
# 7. Repository Hygiene & Git Whitespace Checks
# ---------------------------------------------------------------------------
Write-Host "[Step 7/7] Verifying Git Whitespace and Repository Hygiene..." -ForegroundColor Yellow
git diff --check
if ($LASTEXITCODE -ne 0) {
    $stepResults["Git Hygiene"] = "FAILED"
    $overallFailed = $true
    Write-Host "  -> Git whitespace errors detected." -ForegroundColor Red
    Write-Host ""
} else {
    $stepResults["Git Hygiene"] = "PASSED"
    Write-Host "  -> Git whitespace and repository hygiene clean." -ForegroundColor Green
    Write-Host ""
}

# ---------------------------------------------------------------------------
# Final Summary and Exit Code
# ---------------------------------------------------------------------------
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  Validation Summary" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan

foreach ($step in $stepResults.Keys) {
    $res = $stepResults[$step]
    $color = switch ($res) {
        "PASSED" { "Green" }
        "SKIPPED" { "DarkGray" }
        default { "Red" }
    }
    Write-Host ("  {0,-35} [{1}]" -f $step, $res) -ForegroundColor $color
}

Write-Host ""
if ($overallFailed) {
    Write-Host "OVERALL RESULT: FAILED - One or more validation checks failed." -ForegroundColor Red
    exit 1
} else {
    Write-Host "OVERALL RESULT: PASSED - All automated validation checks succeeded." -ForegroundColor Green
    exit 0
}
