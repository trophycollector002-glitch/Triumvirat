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

---

## 2. Export Configuration (`export_presets.cfg`)

The project uses a version-controlled preset named `Windows Desktop`:
- **Platform**: Windows Desktop (x86_64).
- **Renderer**: `gl_compatibility` (OpenGL 3.3).
- **Logical Viewport**: Full HD `1920 x 1080` (D021).
- **Embed PCK**: `true` (single `.exe` file distribution).
- **Excluded Content**: `tests/*`, `tools/*`, `docs/*`, `.agents/*`.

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

# Optional explicit metadata overrides (by default discovered dynamically from project.godot and STATUS.md)
powershell -ExecutionPolicy Bypass -File .\tools\build\build_windows.ps1 -Iteration "I00" -Task "I00-VAL01" -AppVersion "0.0.1-pre"
```

### Pipeline Lifecycle
1. **Dynamic Metadata Discovery (R03)**: Automatically extracts project name, application version (`project.godot`), iteration, and task (`STATUS.md`).
2. **Engine & Template Discovery**: Verifies Godot binary and matching release export templates.
3. **Mandatory Validation Gate (R01, R06, D022)**: Executes `tools/validation/validate.ps1 -RequireAll` (all 7 validation checks must execute and pass; partial validation is rejected).
4. **Isolated Staging**: Exports to `build/staging/Triumvirat.exe`.
5. **Staged Smoke Test**: Launches the staged executable headlessly from `$env:TEMP` to verify clean initialization.
6. **Consistent Manifest Generation & Validation (R02)**: Generates `build/staging/build-info.json` from the staged executable's SHA-256 and size, and verifies JSON integrity before promotion.
7. **Safe Promotion & Rollback (R02, R04)**:
   - Non-destructive running instance check: aborts safely if target is locked without killing running game processes.
   - Stages safety backups of existing functional build pair (`Triumvirat.exe.bak`, `build-info.json.bak`).
   - Promotes staged pair to `build/windows/` and verifies SHA-256 and manifest integrity.
   - Automatically rolls back to the previous functional pair if promotion or verification fails.
   - Cleans up backups upon confirmed successful promotion.

---

## 5. Build Provenance Manifest (`build-info.json`)

Each successful build produces a metadata manifest beside the executable:

```json
{
  "project_name": "Triumvirat",
  "current_iteration": "I00",
  "current_task": "I00-P05-F01",
  "version": "0.0.1-pre",
  "canonical_executable": "build/windows/Triumvirat.exe",
  "file_size_bytes": 109285336,
  "sha256_hash": "8F949DE36E8B0515C4593AF4244D683536FAA9D74C58A6AF50641291614BCA89",
  "godot_version": "4.7.2.stable.official.ed1daf0bf",
  "build_timestamp_utc": "2026-12-12T20:05:31.5134808Z",
  "git_commit": "cde9735fe31b4ee4d50b02930ff0ddcb94cf9be4",
  "git_branch": "develop",
  "working_tree_dirty": true,
  "export_preset": "Windows Desktop",
  "renderer": "gl_compatibility",
  "reference_resolution": "1920x1080",
  "validation_status": "PASSED",
  "smoke_test_status": "PASSED"
}
```

---

## 6. Troubleshooting

- **Error: "Specified Godot path does not exist"**: Pass a valid path via `-GodotPath` or set `$env:GODOT_BIN`.
- **Error: "Missing Godot 4.7.2 Windows release export template"**: Follow Section 3 to install matching export templates.
- **Error: "Cannot replace Triumvirat.exe because it is currently running or locked"**: Close any open game window running `Triumvirat.exe` and re-run the build script.
- **Error: "Validation gate failed"**: Check the console output from `validate.ps1` to resolve GDScript, asset, or environment errors before rebuilding.
