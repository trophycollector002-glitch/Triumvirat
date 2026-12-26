<#
.SYNOPSIS
    Unified Validation Command for Triumvirat.
.DESCRIPTION
    Orchestrates the entire automated validation suite:
    1. Environment diagnostics (doctor.ps1 with strict engine validation)
    2. Headless project import
    3. Headless GDScript test suite (tests/test_runner.gd)
    4. Python asset validator unit tests (tests/test_validate_assets.py)
    5. Production asset directory validation (tiles and resource icons)
    6. Main scene startup smoke test (30 frames)
    7. Repository hygiene and whitespace checks (git diff --check, build script tracking)
.PARAMETER GodotPath
    Explicit path to the Godot 4 executable.
.PARAMETER SkipDoctor
    Skips environment diagnostic step.
.PARAMETER SkipAssetTests
    Skips Python asset validator tests.
.PARAMETER Fast
    Runs a fast validation pass (skips doctor, runs GDScript tests and smoke test).
.PARAMETER RequireAll
    Strict validation gate mode: fails if any validation step is skipped (required for canonical build delivery).
#>
[CmdletBinding()]
param(
    [string]$GodotPath = "",
    [switch]$SkipDoctor,
    [switch]$SkipAssetTests,
    [switch]$Fast,
    [switch]$RequireAll
)

Set-StrictMode -Off

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $RepoRoot

. (Join-Path $PSScriptRoot "..\common\discovery.ps1")

$ErrorActionPreference = "Continue"

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  Triumvirat - Unified Automated Validation Suite (I00-VAL01)" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "Repository Root: $RepoRoot" -ForegroundColor DarkGray
Write-Host ""

$stepResults = [ordered]@{}
$skippedSteps = @()
$overallFailed = $false

# ---------------------------------------------------------------------------
# Resolve Shared Executables (R07)
# ---------------------------------------------------------------------------
$godotInfo = Resolve-GodotBinary -ExplicitPath $GodotPath
if (-not $godotInfo.Path) {
    Write-Host "CRITICAL: $($godotInfo.Error)" -ForegroundColor Red
    exit 1
}
$resolvedGodot = $godotInfo.Path
$resolvedPython = Resolve-PythonBinary

# -------------------------------------------------------------
# 1. Environment Diagnostics
# -------------------------------------------------------------
if (-not $SkipDoctor -and -not $Fast) {
    Write-Host "[Step 1/7] Running Environment Diagnostics..." -ForegroundColor Yellow
    $doctorScript = Join-Path $RepoRoot "tools\environment\doctor.ps1"
    $res = Run-ProcessWithTimeout -Command "powershell.exe" -Arguments "-NoProfile -ExecutionPolicy Bypass -File `"$doctorScript`" -GodotPath `"$resolvedGodot`" -FailOnMissingEngine" -TimeoutSeconds 30

    if (-not $res.Success) {
        $stepResults["Environment Diagnostics"] = "FAILED"
        $overallFailed = $true
        Write-Host "  -> Environment diagnostics failed." -ForegroundColor Red
        if ($res.Output) { Write-Host $res.Output -ForegroundColor DarkGray }
        if ($res.StdErr) { Write-Host $res.StdErr -ForegroundColor Red }
        Write-Host ""
    } else {
        $stepResults["Environment Diagnostics"] = "PASSED"
        Write-Host "  -> Environment diagnostics passed." -ForegroundColor Green
        Write-Host ""
    }
} else {
    $stepResults["Environment Diagnostics"] = "SKIPPED"
    $skippedSteps += "Environment Diagnostics"
    Write-Host "  -> Environment diagnostics SKIPPED.`n" -ForegroundColor DarkYellow
}

# -------------------------------------------------------------
# 2. Godot Headless Project Import
# -------------------------------------------------------------
Write-Host "[Step 2/7] Running Godot Headless Project Import..." -ForegroundColor Yellow
$importRes = Run-ProcessWithTimeout -Command $resolvedGodot -Arguments "--headless --path `"$RepoRoot`" --editor --quit" -TimeoutSeconds 60

$combinedImportOutput = "$($importRes.Output)`n$($importRes.StdErr)"
$hasImportError = (-not $importRes.Success) -or ($combinedImportOutput -match '(?m)(SCRIPT ERROR:|^ERROR:|Parse Error:)')
if ($hasImportError) {
    $stepResults["Project Import"] = "FAILED"
    $overallFailed = $true
    Write-Host "  -> Headless import failed (ExitCode: $($importRes.ExitCode))." -ForegroundColor Red
    if ($importRes.Output) { Write-Host $importRes.Output -ForegroundColor DarkGray }
    if ($importRes.StdErr) { Write-Host $importRes.StdErr -ForegroundColor Red }
    Write-Host ""
} else {
    $stepResults["Project Import"] = "PASSED"
    Write-Host "  -> Project imported successfully." -ForegroundColor Green
    Write-Host ""
}

# -------------------------------------------------------------
# 3. Headless GDScript Test Suite
# -------------------------------------------------------------
Write-Host "[Step 3/7] Running GDScript Test Suite..." -ForegroundColor Yellow
$testRunnerScript = "res://tests/test_runner.gd"
$testRes = Run-ProcessWithTimeout -Command $resolvedGodot -Arguments "--headless --path `"$RepoRoot`" --script $testRunnerScript" -TimeoutSeconds 180

if ($testRes.Output) {
    Write-Host $testRes.Output
}

$combinedTestOutput = "$($testRes.Output)`n$($testRes.StdErr)"
$hasTestError = (-not $testRes.Success) -or ($combinedTestOutput -match '(?m)(SCRIPT ERROR:|RESULT: FAILED)')
if ($hasTestError) {
    $stepResults["GDScript Tests"] = "FAILED"
    $overallFailed = $true
    Write-Host "  -> GDScript test suite failed (ExitCode: $($testRes.ExitCode))." -ForegroundColor Red
    if ($testRes.StdErr) { Write-Host $testRes.StdErr -ForegroundColor Red }
    Write-Host ""
} else {
    $stepResults["GDScript Tests"] = "PASSED"
    Write-Host "  -> GDScript test suite passed." -ForegroundColor Green
    Write-Host ""
}

# -------------------------------------------------------------
# 4. Python Asset Validator Unit Tests
# -------------------------------------------------------------
if (-not $SkipAssetTests -and -not $Fast) {
    Write-Host "[Step 4/7] Running Python Asset Validator Unit Tests..." -ForegroundColor Yellow
    $assetTestScript = Join-Path $RepoRoot "tests\test_validate_assets.py"
    $assetTestRes = Run-ProcessWithTimeout -Command $resolvedPython -Arguments "`"$assetTestScript`"" -TimeoutSeconds 30

    if (-not $assetTestRes.Success) {
        $stepResults["Asset Validator Tests"] = "FAILED"
        $overallFailed = $true
        Write-Host "  -> Asset validator tests failed (ExitCode: $($assetTestRes.ExitCode))." -ForegroundColor Red
        if ($assetTestRes.Output) { Write-Host $assetTestRes.Output -ForegroundColor DarkGray }
        if ($assetTestRes.StdErr) { Write-Host $assetTestRes.StdErr -ForegroundColor Red }
        Write-Host ""
    } else {
        $stepResults["Asset Validator Tests"] = "PASSED"
        $ranMatches = [regex]::Match($assetTestRes.StdErr, "Ran (\d+) tests")
        $countText = if ($ranMatches.Success) { " ($($ranMatches.Groups[1].Value) tests)" } else { "" }
        Write-Host "  -> Asset validator unit tests passed$countText." -ForegroundColor Green
        Write-Host ""
    }
} else {
    $stepResults["Asset Validator Tests"] = "SKIPPED"
    $skippedSteps += "Asset Validator Tests"
    Write-Host "  -> Asset validator unit tests SKIPPED.`n" -ForegroundColor DarkYellow
}

# -------------------------------------------------------------
# 5. Production Asset Directory Check
# -------------------------------------------------------------
Write-Host "[Step 5/7] Checking Production Asset Directories..." -ForegroundColor Yellow
$validatorScript = Join-Path $RepoRoot "tools\assets\validate_assets.py"
$stepResults["Asset Directory Check"] = "PASSED"
$assetDirectories = [ordered]@{
    "tile" = "assets\tiles"
    "resource-icon" = "assets\icons\resources"
}
foreach ($profile in $assetDirectories.Keys) {
    $directory = Join-Path $RepoRoot $assetDirectories[$profile]
    $assetDirRes = Run-ProcessWithTimeout -Command $resolvedPython -Arguments "`"$validatorScript`" `"$directory`" --profile $profile --fail-on-empty" -TimeoutSeconds 30
    if (-not $assetDirRes.Success) {
        $stepResults["Asset Directory Check"] = "FAILED"
        $overallFailed = $true
        Write-Host "  -> Asset directory validation failed ($profile)." -ForegroundColor Red
        if ($assetDirRes.Output) { Write-Host $assetDirRes.Output -ForegroundColor DarkGray }
        if ($assetDirRes.StdErr) { Write-Host $assetDirRes.StdErr -ForegroundColor Red }
    } else {
        Write-Host "  -> Asset directory check passed ($profile)." -ForegroundColor Green
    }
}
Write-Host ""

# -------------------------------------------------------------
# 6. Main Scene Startup Smoke Test
# -------------------------------------------------------------
Write-Host "[Step 6/7] Running Main Scene Startup Smoke Test (30 frames)..." -ForegroundColor Yellow
$smokeRes = Run-ProcessWithTimeout -Command $resolvedGodot -Arguments "--headless --path `"$RepoRoot`" --quit-after 30" -TimeoutSeconds 30

$combinedSmokeOutput = "$($smokeRes.Output)`n$($smokeRes.StdErr)"
$hasSmokeError = (-not $smokeRes.Success) -or ($combinedSmokeOutput -match '(?m)(SCRIPT ERROR:|^ERROR:)')
if ($hasSmokeError) {
    $stepResults["Startup Smoke Test"] = "FAILED"
    $overallFailed = $true
    Write-Host "  -> Smoke test execution failed with exit code $($smokeRes.ExitCode)." -ForegroundColor Red
    if ($smokeRes.Output) { Write-Host $smokeRes.Output -ForegroundColor DarkGray }
    if ($smokeRes.StdErr) { Write-Host $smokeRes.StdErr -ForegroundColor Red }
    Write-Host ""
} else {
    $stepResults["Startup Smoke Test"] = "PASSED"
    Write-Host "  -> Main scene loaded and executed cleanly." -ForegroundColor Green
    Write-Host ""
}

# -------------------------------------------------------------
# 7. Repository Hygiene & Git Checks
# -------------------------------------------------------------
Write-Host "[Step 7/7] Verifying Git Hygiene and Repository Integrity..." -ForegroundColor Yellow
$hygieneErrors = @()

# 7a. Unstaged whitespace
$gitDiff = Run-ProcessWithTimeout -Command "git" -Arguments "diff --check" -TimeoutSeconds 20
if (-not $gitDiff.Success -or $gitDiff.Output) {
    $hygieneErrors += "Unstaged Git whitespace errors detected: $($gitDiff.Output)"
}

# 7b. Staged whitespace
$gitCached = Run-ProcessWithTimeout -Command "git" -Arguments "diff --cached --check" -TimeoutSeconds 20
if (-not $gitCached.Success -or $gitCached.Output) {
    $hygieneErrors += "Staged Git whitespace errors detected: $($gitCached.Output)"
}

# 7c. Accidental Python bytecode tracking
$pycFiles = (& git ls-files "*.pyc" "*__pycache__*" 2>$null)
if ($pycFiles) {
    $hygieneErrors += "Accidentally tracked Python bytecode detected: $pycFiles"
}

# 7d. Accidental build binary tracking
$buildFiles = (& git ls-files "build/*" 2>$null)
if ($buildFiles) {
    $hygieneErrors += "Accidentally tracked build artifacts detected: $buildFiles"
}

# 7e. Verify required scripts are tracked or staged in Git, not merely present locally (R05)
$requiredScripts = @(
    "tools/build/build_windows.ps1",
    "tools/validation/validate.ps1",
    "tools/environment/doctor.ps1",
    "tools/common/discovery.ps1",
    "tools/assets/validate_assets.py"
)
foreach ($script in $requiredScripts) {
    if (-not (Test-Path $script)) {
        $hygieneErrors += "Required script missing from filesystem: $script"
    } else {
        & git check-ignore -q $script
        if ($LASTEXITCODE -eq 0) {
            $hygieneErrors += "Script $script is incorrectly ignored by .gitignore!"
        }
        $tracked = "$(& git ls-files -- $script 2>$null)".Trim()
        $staged = "$(& git diff --cached --name-only -- $script 2>$null)".Trim()
        if (-not $tracked -and -not $staged) {
            $hygieneErrors += "Required script is untracked (neither tracked nor staged in Git): $script"
        }
    }
}

if ($hygieneErrors.Count -gt 0) {
    $stepResults["Git Hygiene"] = "FAILED"
    $overallFailed = $true
    Write-Host "  -> Repository hygiene checks failed:" -ForegroundColor Red
    foreach ($err in $hygieneErrors) {
        Write-Host "     - $err" -ForegroundColor Red
    }
    Write-Host ""
} else {
    $stepResults["Git Hygiene"] = "PASSED"
    Write-Host "  -> Git whitespace, ignore rules, and repository hygiene clean." -ForegroundColor Green
    Write-Host ""
}

# -------------------------------------------------------------
# Strict Validation Check (RequireAll)
# -------------------------------------------------------------
if ($RequireAll -and $skippedSteps.Count -gt 0) {
    Write-Host "CRITICAL: Strict validation gate failed (-RequireAll specified but $($skippedSteps.Count) check(s) were skipped: $($skippedSteps -join ', '))." -ForegroundColor Red
    Write-Host "Canonical build delivery requires all validation checks to execute and pass.`n" -ForegroundColor DarkYellow
    $overallFailed = $true
}

# -------------------------------------------------------------
# Final Summary and Exit Code
# -------------------------------------------------------------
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
} elseif ($skippedSteps.Count -gt 0) {
    $passedCount = ($stepResults.Values | Where-Object { $_ -eq "PASSED" }).Count
    Write-Host "OVERALL RESULT: PASSED (PARTIAL) - $passedCount passed, $($skippedSteps.Count) skipped ($($skippedSteps -join ', ')). Incomplete validation cannot serve as canonical validation gate." -ForegroundColor Yellow
    exit 0
} else {
    Write-Host "OVERALL RESULT: PASSED - All automated validation checks succeeded." -ForegroundColor Green
    exit 0
}
