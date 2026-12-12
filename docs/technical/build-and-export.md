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
# Run full build pipeline with validation gate
powershell -ExecutionPolicy Bypass -File .\tools\build\build_windows.ps1

# Specify explicit Godot executable path
powershell -ExecutionPolicy Bypass -File .\tools\build\build_windows.ps1 -GodotPath "C:\Tools\Godot\godot.exe"
```

### Pipeline Lifecycle
1. **Engine & Template Discovery**: Verifies Godot binary and matching export templates.
2. **Validation Gate**: Executes `tools/validation/validate.ps1` (all 7 steps must pass).
3. **Isolated Staging**: Exports to `build/staging/Triumvirat.exe`.
4. **Smoke Test**: Launches the staged executable headlessly from `$env:TEMP` to verify clean initialization.
5. **Safe Promotion**: Moves staged executable to `build/windows/Triumvirat.exe`. If target is locked by a running instance, the build is safely aborted and the existing build is preserved.
6. **Provenance Manifest**: Generates `build/windows/build-info.json`.

---

## 5. Build Provenance Manifest (`build-info.json`)

Each successful build produces a metadata manifest beside the executable:

```json
{
  "project_name": "Triumvirat",
  "current_iteration": "I00",
  "current_task": "I00-P05",
  "version": "0.0.1-pre",
  "canonical_executable": "build/windows/Triumvirat.exe",
  "file_size_bytes": 109284432,
  "sha256_hash": "8AF72CE65B097659A4BBACD2194E11FF796E23A057C83E1FA331C79285ECE807",
  "godot_version": "4.7.2.stable.official.ed1daf0bf",
  "build_timestamp_utc": "2026-12-12T17:12:16Z",
  "git_commit": "8c6a36bb8d0afdb0504a6b67922ecd87c4dba5bb",
  "git_branch": "develop",
  "working_tree_dirty": false,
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
