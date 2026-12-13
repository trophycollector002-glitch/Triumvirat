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
    Target iteration identifier (e.g. "I01"). If omitted, dynamically extracted from STATUS.md.
.PARAMETER Task
    Target task identifier (e.g. "I01-P05"). If omitted, dynamically extracted from STATUS.md.
.PARAMETER AppVersion
    Expected application version. Must match the version in project.godot.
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
function Get-GitOutput {
    param([string[]]$Arguments)
    $lines = @(& git @Arguments 2>$null)
    if ($LASTEXITCODE -ne 0) {
        throw "Cannot read Git provenance (git $($Arguments -join ' '))."
    }
    return ($lines -join "`n").Trim()
}

function Assert-BuildPair {
    param(
        [string]$Executable, [string]$Manifest,
        [string]$ExpectedHash = "", [long]$ExpectedSize = -1
    )
    $exe = Get-Item -LiteralPath $Executable -ErrorAction Stop
    $manifestData = Get-Content -LiteralPath $Manifest -Raw -ErrorAction Stop |
        ConvertFrom-Json -ErrorAction Stop
    $hash = (Get-FileHash -LiteralPath $Executable -Algorithm SHA256 -ErrorAction Stop).Hash
    if ($manifestData.sha256_hash -ne $hash -or $manifestData.file_size_bytes -ne $exe.Length) {
        throw "Manifest hash or size does not match executable '$Executable'."
    }
    if (($ExpectedHash -and $hash -ne $ExpectedHash) -or ($ExpectedSize -ge 0 -and $exe.Length -ne $ExpectedSize)) {
        throw "Executable '$Executable' does not match the staged artifacts."
    }
}

function Remove-BuildStaging {
    if (-not (Test-Path -LiteralPath $stagingDir -PathType Container)) {
        return
    }
    $target = Get-Item -LiteralPath $stagingDir -ErrorAction Stop
    if ($target.Parent.FullName -ne $stagingRoot -or ($target.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Refusing to clean unexpected staging path '$($target.FullName)'."
    }
    Remove-Item -LiteralPath $target.FullName -Recurse -Force -ErrorAction Stop
}

try {
    $projectFile = Join-Path $RepoRoot "project.godot"
    $projectContent = Get-Content -LiteralPath $projectFile -Raw -Encoding UTF8 -ErrorAction Stop
    if ($projectContent -notmatch '(?m)^config/name="([^"]+)"') {
        throw "Missing application name in project.godot."
    }
    $projectName = $Matches[1].Trim()
    if ($projectContent -notmatch '(?m)^config/version="([^"]+)"') {
        throw "Missing application version in project.godot."
    }
    $projectVersion = $Matches[1].Trim()
    if ($AppVersion -and $AppVersion -ne $projectVersion) {
        throw "Requested version '$AppVersion' does not match project.godot ('$projectVersion')."
    }
    $AppVersion = $projectVersion

    if (-not $Iteration -or -not $Task) {
        $statusFile = Join-Path $RepoRoot "STATUS.md"
        $statusContent = Get-Content -LiteralPath $statusFile -Raw -Encoding UTF8 -ErrorAction Stop
        if (-not $Iteration -and $statusContent -match '(?m)^-\s+\*\*Current Iteration\*\*:\s*`(I\d+)\b') {
            $Iteration = $Matches[1]
        }
        if (-not $Task -and $statusContent -match '(?m)^-\s+\*\*Last Implemented Task\*\*:\s*`\[([^\]]+)\]') {
            $Task = $Matches[1]
        }
    }
    if ($Iteration -notmatch '^I\d+$' -or $Task -notmatch "^$Iteration-[A-Z0-9]+(?:-[A-Z0-9]+)*$") {
        throw "Provide a matching -Iteration and -Task or populate the corresponding fields in STATUS.md."
    }

    $gitCommit = Get-GitOutput -Arguments @("rev-parse", "--verify", "HEAD")
    $gitBranch = Get-GitOutput -Arguments @("rev-parse", "--abbrev-ref", "HEAD")
    $gitStatus = Get-GitOutput -Arguments @("status", "--porcelain=v1", "--untracked-files=normal")
    if (-not $gitCommit -or -not $gitBranch) {
        throw "Git did not return a revision and branch."
    }
    $gitDirty = [bool]$gitStatus
} catch {
    Write-Host "CRITICAL: Build metadata error: $_" -ForegroundColor Red
    exit 1
}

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
$stagingRoot = Join-Path $RepoRoot "build\staging"
$stagingDir = Join-Path $stagingRoot ([Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $stagingDir -ErrorAction Stop | Out-Null

$stagingExe = Join-Path $stagingDir "Triumvirat.exe"

$exportRes = Run-ProcessWithTimeout -Command $resolvedGodot -Arguments "--headless --path `"$RepoRoot`" --export-release `"Windows Desktop`" `"$stagingExe`"" -TimeoutSeconds 120

if (-not $exportRes.Success -or -not (Test-Path -LiteralPath $stagingExe -PathType Leaf) -or
    "$($exportRes.Output)`n$($exportRes.StdErr)" -match '(?m)SCRIPT ERROR:|^ERROR:') {
    Write-Host "CRITICAL: Export failed with exit code $($exportRes.ExitCode)." -ForegroundColor Red
    if ($exportRes.Output) { Write-Host $exportRes.Output -ForegroundColor DarkGray }
    if ($exportRes.StdErr) { Write-Host $exportRes.StdErr -ForegroundColor Red }
    Remove-BuildStaging
    exit 1
}

$stagedSize = (Get-Item $stagingExe).Length
if ($stagedSize -lt 1000000) {
    Write-Host "CRITICAL: Exported executable is suspiciously small ($stagedSize bytes)." -ForegroundColor Red
    Remove-BuildStaging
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
    if ($proc.ExitCode -ne 0 -or "$smokeOut`n$smokeErr" -match '(?m)SCRIPT ERROR:|^ERROR:') {
        Write-Host "CRITICAL: Standalone executable smoke test failed (ExitCode: $($proc.ExitCode))." -ForegroundColor Red
        if ($smokeOut) { Write-Host $smokeOut -ForegroundColor DarkGray }
        if ($smokeErr) { Write-Host $smokeErr -ForegroundColor Red }
        Remove-BuildStaging
        exit 1
    }
} else {
    try { $proc.Kill() } catch {}
    Write-Host "CRITICAL: Staged executable smoke test timed out after 30s." -ForegroundColor Red
    Remove-BuildStaging
    exit 1
}
Write-Host "  -> Standalone executable smoke test PASSED.`n" -ForegroundColor Green

# -------------------------------------------------------------
# 6. Generate & Validate Staged Provenance Manifest (R02, R03)
# -------------------------------------------------------------
Write-Host "[Step 5/5] Generating Build Provenance & Promoting Build Pair..." -ForegroundColor Yellow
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
    Remove-BuildStaging
    exit 1
}

try {
    Assert-BuildPair -Executable $stagingExe -Manifest $stagingManifest -ExpectedHash $stagedHash -ExpectedSize $stagedSize
} catch {
    Write-Host "CRITICAL: Staged provenance manifest validation failed: $_" -ForegroundColor Red
    Remove-BuildStaging
    exit 1
}
Write-Host "  -> Staged build pair verified." -ForegroundColor Green

# -------------------------------------------------------------
# 7. Safe Build Promotion with Rollback (R02, R04, D022)
# -------------------------------------------------------------
function Publish-BuildPair {
    param(
        [string]$StagingExe, [string]$StagingManifest,
        [string]$CanonicalExe, [string]$CanonicalManifest,
        [string]$StagedHash, [long]$StagedSize
    )
    $stage = Split-Path -Parent $StagingExe
    $artifacts = @(
        @{ Source = $StagingExe; Target = $CanonicalExe; Backup = (Join-Path $stage "previous.exe"); PreviousHash = "" }
        @{ Source = $StagingManifest; Target = $CanonicalManifest; Backup = (Join-Path $stage "previous.json"); PreviousHash = "" }
    )

    # Copy both backups before changing either canonical file.
    foreach ($artifact in $artifacts) {
        if (Test-Path -LiteralPath $artifact.Target -PathType Leaf) {
            $artifact.PreviousHash = (Get-FileHash -LiteralPath $artifact.Target -ErrorAction Stop).Hash
            Copy-Item -LiteralPath $artifact.Target -Destination $artifact.Backup -ErrorAction Stop
            if ((Get-FileHash -LiteralPath $artifact.Backup -ErrorAction Stop).Hash -ne $artifact.PreviousHash) {
                throw "Backup verification failed for '$($artifact.Target)'."
            }
        }
    }
    $hadPreviousPair = $artifacts[0].PreviousHash -and $artifacts[1].PreviousHash
    if ($hadPreviousPair) {
        Assert-BuildPair -Executable $artifacts[0].Backup -Manifest $artifacts[1].Backup
    }

    try {
        foreach ($artifact in $artifacts) {
            Move-Item -LiteralPath $artifact.Source -Destination $artifact.Target -Force -ErrorAction Stop
        }
        Assert-BuildPair -Executable $CanonicalExe -Manifest $CanonicalManifest -ExpectedHash $StagedHash -ExpectedSize $StagedSize
        Write-Host "  -> Successfully promoted and verified canonical build pair." -ForegroundColor Green
    } catch {
        $promotionFailure = $_
        $rollbackErrors = @()
        foreach ($artifact in $artifacts) {
            try {
                if ($artifact.PreviousHash) {
                    if ((-not (Test-Path -LiteralPath $artifact.Target -PathType Leaf)) -or
                        ((Get-FileHash -LiteralPath $artifact.Target -ErrorAction Stop).Hash -ne $artifact.PreviousHash)) {
                        Copy-Item -LiteralPath $artifact.Backup -Destination $artifact.Target -Force -ErrorAction Stop
                    }
                    if ((Get-FileHash -LiteralPath $artifact.Target -ErrorAction Stop).Hash -ne $artifact.PreviousHash) {
                        throw "Restored '$($artifact.Target)' does not match its original hash."
                    }
                } elseif (Test-Path -LiteralPath $artifact.Target -PathType Leaf) {
                    Remove-Item -LiteralPath $artifact.Target -Force -ErrorAction Stop
                    if (Test-Path -LiteralPath $artifact.Target) {
                        throw "Unexpected file remains at '$($artifact.Target)'."
                    }
                }
            } catch {
                $rollbackErrors += "$($artifact.Target): $_"
            }
        }
        if ($hadPreviousPair -and $rollbackErrors.Count -eq 0) {
            try {
                Assert-BuildPair -Executable $CanonicalExe -Manifest $CanonicalManifest
            } catch {
                $rollbackErrors += "$_"
            }
        }
        if ($rollbackErrors.Count -gt 0) {
            throw "Promotion failed: $promotionFailure. Rollback could not be verified: $($rollbackErrors -join ' | '). Recovery files retained in '$stage'."
        }
        throw "Promotion failed: $promotionFailure. Verified restoration of the previous canonical file state."
    }
}

$canonicalDir = Join-Path $RepoRoot "build\windows"
$canonicalExe = Join-Path $canonicalDir "Triumvirat.exe"
$canonicalManifest = Join-Path $canonicalDir "build-info.json"
$promotionLock = $null

try {
    if (-not (Test-Path -LiteralPath $canonicalDir -PathType Container)) {
        New-Item -ItemType Directory -Path $canonicalDir -Force -ErrorAction Stop | Out-Null
    }
    $lockPath = Join-Path (Split-Path -Parent $canonicalDir) ".windows-promotion.lock"
    $promotionLock = [IO.File]::Open($lockPath, "OpenOrCreate", "ReadWrite", "None")

    if ((Get-GitOutput -Arguments @("rev-parse", "--verify", "HEAD")) -ne $gitCommit -or
        (Get-GitOutput -Arguments @("rev-parse", "--abbrev-ref", "HEAD")) -ne $gitBranch -or
        (Get-GitOutput -Arguments @("status", "--porcelain=v1", "--untracked-files=normal")) -cne $gitStatus) {
        throw "Git revision, branch or working-tree status changed during the build. Retry from a stable checkout."
    }

    if (Test-Path -LiteralPath $canonicalExe -PathType Leaf) {
        try {
            $stream = [IO.File]::Open($canonicalExe, "Open", "ReadWrite", "None")
            $stream.Dispose()
        } catch {
            throw "Cannot replace '$canonicalExe' because it is running or locked. Close it and retry."
        }
    }

    Publish-BuildPair -StagingExe $stagingExe -StagingManifest $stagingManifest `
        -CanonicalExe $canonicalExe -CanonicalManifest $canonicalManifest -StagedHash $stagedHash -StagedSize $stagedSize
} catch {
    Write-Host "CRITICAL: $_" -ForegroundColor Red
    Write-Host "Staging retained at '$stagingDir'." -ForegroundColor Yellow
    exit 1
} finally {
    if ($null -ne $promotionLock) {
        $promotionLock.Dispose()
    }
}
Remove-BuildStaging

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
