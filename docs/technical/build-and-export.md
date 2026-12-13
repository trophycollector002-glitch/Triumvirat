# Windows Build and Export Guide

This document details the build pipeline, export configuration, safe executable promotion, and provenance tracking for **Triumvirat**.

---

## 1. Permanent Executable Policy (D022)

In accordance with approved decision [D022](../decisions.md#d022-permanent-windows-playtest-executable), every completed iteration must produce an updated standalone Windows executable at:

```text
build/windows/Triumvirat.exe
```

### Key Principles
- **Directly Runnable**: The executable must run standalone without launching Godot Editor or installing developer tools.
- **Embedded Resources**: Resources and scenes are packaged directly into the executable (embedded PCK).
- **Mandatory Quality Gate**: A build cannot be generated without passing the unified validation suite (`tools/validation/validate.ps1`).
- **Safe Rollback**: Failed exports, validation errors, or locked file conditions never overwrite the last known functional executable.
- **Git Exclusion**: Generated binaries in `build/` are excluded from version control.

### Operational Rebuild Convention (D022 Extension)

As established in [D022](../decisions.md#d022-permanent-windows-playtest-executable) and consolidated during `I01`:
- Rebuild the canonical executable after any coherent player-visible gameplay or graphical increment.
- Rebuild after gameplay or usability corrections requiring Product Owner verification.
- Do not require rebuilds for documentation-only or internal non-visible refactorings.
- Always rebuild the executable at iteration closure from the clean final release commit.
- Preserve the permanent canonical path: `build/windows/Triumvirat.exe`. Intermediate review scenes remain useful for isolated development, while the canonical executable is the authoritative playtest entry point.

---

## 2. Export Configuration (`export_presets.cfg`)

The project uses a version-controlled preset named `Windows Desktop`:
- **Platform**: Windows Desktop (x86_64).
- **Renderer**: `gl_compatibility` (OpenGL 3.3).
- **Logical Viewport**: Full HD `1920 x 1080` (D021).
- **Embed PCK**: `true` (single `.exe` file distribution).
- **Excluded Content**: `assets/raw/*`, `src/scenes/review/*` (including the I00 technical demo), `tests/*`, `tools/*`, `docs/*`, `.agents/*`, `build/*`.
- **Runtime Assets**: `all_resources` retains production tiles, including `assets/tiles/house.png` resolved by the House definition at runtime.

---

## 3. Required Export Templates

The build pipeline requires official Godot release export templates matching the reference version:
- **Reference Version**: `4.7.2.stable.official.ed1daf0bf`
- **Location on Windows**: `%APPDATA%\Godot\export_templates\4.7.2.stable\`
- **Key File**: `windows_release_x86_64.exe`

### Manual Template Installation (Fresh Machine)
1. Download official templates `.tpz` archive:
   `https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz`
2. Extract archive contents to:
   `%APPDATA%\Godot\export_templates\4.7.2.stable\`
3. Verify that `windows_release_x86_64.exe` exists in that directory.

---

## 4. Canonical Build Command

To generate or update the playtest executable:

```powershell
# Run canonical build pipeline with mandatory validation gate
powershell -ExecutionPolicy Bypass -File .\tools\build\build_windows.ps1

# Specify explicit Godot executable path
powershell -ExecutionPolicy Bypass -File .\tools\build\build_windows.ps1 -GodotPath "C:\Tools\Godot\godot.exe"

# Explicit target and version assertion for the I01-P05 internal candidate
powershell -ExecutionPolicy Bypass -File .\tools\build\build_windows.ps1 -Iteration "I01" -Task "I01-P05" -AppVersion "0.1.0"
```

### Pipeline Lifecycle
1. **Dynamic Metadata Discovery (R03)**: Reads project name and application version from `project.godot`, with iteration and task from `STATUS.md` or explicit arguments. Missing or inconsistent metadata aborts the build. An explicit `-AppVersion` must match the project configuration.
2. **Engine & Template Discovery**: Verifies Godot binary and matching release export templates.
3. **Mandatory Validation Gate (R01, R06, D022)**: Executes `tools/validation/validate.ps1 -RequireAll` (all 7 validation checks must execute and pass; partial validation is rejected).
4. **Isolated Staging**: Exports to `build/staging/<build-id>/Triumvirat.exe`.
5. **Staged Smoke Test**: Launches the staged executable headlessly from `$env:TEMP` to verify clean initialization.
6. **Consistent Manifest Generation & Validation (R02)**: Generates `build/staging/<build-id>/build-info.json` from the staged executable's SHA-256 and size, and verifies JSON integrity before promotion.
7. **Safe Promotion & Rollback (R02, R04)**:
   - Non-destructive running instance check: aborts safely if target is locked without killing running game processes.
   - Serializes promotions and verifies backup copies of existing canonical files inside staging.
   - Promotes the staged pair to `build/windows/` and verifies SHA-256, size and manifest integrity.
   - Restores each prior file after failure and verifies its original SHA-256 and the restored pair where applicable. A rollback that cannot be verified is reported as an error with the staging path.
   - Cleans staging and backups after successful promotion.

---

## 5. Build Provenance Manifest (`build-info.json`)

Each successful build produces a metadata manifest beside the executable. `git_commit` is the actual base revision. `working_tree_dirty` records tracked changes, staged changes and untracked non-ignored files so an uncommitted candidate cannot be mistaken for a clean committed build.

```json
{
    "project_name":  "Triumvirat",
    "current_iteration":  "I01",
    "current_task":  "I01-P05",
    "version":  "0.1.0",
    "canonical_executable":  "build/windows/Triumvirat.exe",
    "file_size_bytes":  109437624,
    "sha256_hash":  "A9D940B38838CD7EDE7474CB87D12A4FE04455C4C5B609397E18E029E49B250C",
    "godot_version":  "4.7.2.stable.official.ed1daf0bf",
    "build_timestamp_utc":  "2026-12-12T22:07:45.4856944Z",
    "git_commit":  "1d307d2dce9984795b8323e2fc523ea981d824ca",
    "git_branch":  "develop",
    "working_tree_dirty":  true,
    "export_preset":  "Windows Desktop",
    "renderer":  "gl_compatibility",
    "reference_resolution":  "1920x1080",
    "validation_status":  "PASSED",
    "smoke_test_status":  "PASSED"
}
```

---

## 6. Troubleshooting

- **Error: "Specified Godot path does not exist"**: Pass a valid path via `-GodotPath` or set `$env:GODOT_BIN`.
- **Error: "Missing Godot 4.7.2 Windows release export template"**: Follow Section 3 to install matching export templates.
- **Error: "Cannot replace Triumvirat.exe because it is currently running or locked"**: Close any open game window running `Triumvirat.exe` and re-run the build script.
- **Error: "Validation gate failed"**: Check the console output from `validate.ps1` to resolve GDScript, asset, or environment errors before rebuilding.
