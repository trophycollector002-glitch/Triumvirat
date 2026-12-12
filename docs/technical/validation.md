# Technical Validation Framework

This document details the automated validation architecture, test harnesses, and quality gate commands for **Triumvirat**.

---

## 1. Unified Validation Command

The canonical entry point for all project verification is `tools/validation/validate.ps1`.

### Orchestrated Verification Steps
1. **Environment Diagnostics**: Invokes `tools/environment/doctor.ps1 -FailOnMissingEngine`, verifying required toolchains and strict Godot reference version matching (`4.7.2.stable.official.ed1daf0bf`).
2. **Headless Project Import**: Executes `godot --headless --path . --editor --quit` to ensure all scene files, resources, and script references are fully registered in the engine cache.
3. **Headless GDScript Test Suite**: Runs `tests/test_runner.gd` headlessly, executing all discovered test cases.
4. **Python Asset Validator Unit Tests**: Runs `tests/test_validate_assets.py` using synthetic Pillow fixtures to ensure the validator itself remains fully functional.
5. **Production Asset Directory Validation**: Validates all PNG assets in production directories (e.g. `assets/tiles/` with `--profile tile`), cleanly reporting empty directories without false failures.
6. **Main Scene Startup Smoke Test**: Runs `godot --headless --path . --quit-after 30` to verify clean runtime initialization and absence of engine errors.
7. **Repository Hygiene & Integrity**: Verifies no unstaged or staged Git whitespace regressions (`git diff --check`, `git diff --cached --check`), detects accidental tracking of Python bytecode (`*.pyc`) or build artifacts (`build/*`), and verifies that all required development scripts (`tools/`) are actively tracked or staged in Git.

### Usage
```powershell
# Full standard validation pass (recommended before PR / review)
powershell -ExecutionPolicy Bypass -File .\tools\validation\validate.ps1

# Explicit Godot executable override
powershell -ExecutionPolicy Bypass -File .\tools\validation\validate.ps1 -GodotPath "C:\Path\To\godot.exe"

# Fast validation pass (skips doctor and asset unit tests - reports PASSED (PARTIAL))
powershell -ExecutionPolicy Bypass -File .\tools\validation\validate.ps1 -Fast

# Strict validation gate (mandatory for canonical build promotion - fails if any step is skipped)
powershell -ExecutionPolicy Bypass -File .\tools\validation\validate.ps1 -RequireAll
```

### Exit Codes & Reporting
- `0`: All validation steps executed and passed (`OVERALL RESULT: PASSED`), or passed partially during rapid local development (`OVERALL RESULT: PASSED (PARTIAL)`).
- `1`: One or more validation checks failed, or `-RequireAll` was specified and one or more steps were skipped.

---

## 2. Headless GDScript Testing Harness

The GDScript test harness runs natively on Godot 4 without external dependencies (no GUT or GdUnit4 required).

### Structure
- **Runner**: `tests/test_runner.gd` (extends `SceneTree`). Discovers all `test_*.gd` scripts in `res://tests/`, executes all methods starting with `test_`, records failures, and calls `quit(1 if failed > 0 else 0)`.
- **Test Case Base**: `tests/test_case.gd` (extends `RefCounted`). Provides structured assertion methods:
  - `assert_true(condition, msg)`
  - `assert_false(condition, msg)`
  - `assert_eq(actual, expected, msg)`
  - `assert_ne(actual, expected, msg)`
  - `assert_not_null(actual, msg)`
  - `assert_null(actual, msg)`
- **Writing Tests**: Test scripts should inherit `tests/test_case.gd` using:
  ```gdscript
  extends "res://tests/test_case.gd"

  func test_example_feature() -> void:
      var value: int = 42
      assert_eq(value, 42, "Value should match")
  ```

---

## 3. Graphical Asset Validation Tool

The Python/Pillow asset validation tool lives at `tools/assets/validate_assets.py`.

### Capabilities
- **File Format**: Enforces valid 32-bit PNG format and inspects decode integrity via Pillow.
- **Dimensions & Geometry**: Configurable dimensions (`--width`, `--height`) and square geometry verification (`--square`).
- **Tile Profile (`--profile tile`)**: Standardized rule for illustrated tiles:
  - Dimensions: `128 x 128` pixels.
  - Geometry: Square.
  - Channel: Requires alpha channel (`RGBA`). Fully illustrated opaque tiles (all alpha == 255) are valid and preserved.
  - Transparency: Rejects fully transparent images (all alpha == 0).
- **Clean Empty State**: Accurately reports empty directories without failing or falsely claiming validated content.

### Usage
```powershell
# Validate production tile assets
python tools/assets/validate_assets.py assets/tiles --profile tile

# Validate a specific PNG asset
python tools/assets/validate_assets.py assets/tiles/grass.png --profile tile

# Machine-readable JSON output
python tools/assets/validate_assets.py assets/tiles --profile tile --json
```

---

## 4. Integration with Build Pipeline (I00-P05 / I00-VAL01)

Per decision [D022](../decisions.md#d022-permanent-windows-playtest-executable), every completed iteration must produce a standalone Windows executable at `build/windows/Triumvirat.exe`.
The build pipeline:
1. Calls `tools/validation/validate.ps1 -RequireAll` (mandatory validation gate).
2. Upon complete pass, exports the executable to an isolated staging directory (`build/staging/`).
3. Smoke-tests the staged standalone binary headlessly.
4. Generates and validates the staged build provenance manifest (`build-info.json`).
5. Checks for running game instances (non-destructive check) and backs up the existing functional build pair.
6. Promotes both executable and manifest to `build/windows/` and verifies their integrity and hash consistency.
7. Automatically rolls back to the previous functional pair if promotion or verification fails.
