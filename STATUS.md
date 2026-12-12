# Current Operational Status

This document provides a concise operational status of the **Triumvirat** project for human contributors and AI development agents.

---

## 1. Project Snapshot

- **Current Iteration**: `I00 — Project Foundation` (Technical initialization exception)
- **Project State**: Foundation validation completed; ready for Product Owner visual playtest
- **Current Version**: `0.0.1-pre` (`v0.1.0` planned for `I01`)
- **Playable Build**: **Available** (`build/windows/Triumvirat.exe`, 104.22 MB, standalone Full HD executable)
- **Last Implemented Task**: `[I00-VAL01] Final foundation validation and build hardening`
- **Current Review Status**: `Technical validation completed; Product Owner playtest & iteration approval pending`
- **Next Planned Task**: `[I01-P01] First gameplay iteration planning` (upon PO approval of I00)
- **Known Blockers**: None

---

## 2. Implementation Progress

### Implemented Functionality & Tooling
- **Gameplay & Art**: No gameplay logic or production art assets yet (initialization phase).
- **Governance & Configuration (I00-P01, Reviewed)**:
  - Repository documentation, collaboration workflow ([WORKFLOW.md](WORKFLOW.md)), and agent guidelines ([AGENTS.md](AGENTS.md)).
  - Branching model (`master` stable, `develop` integration) and skills ignore rules in `.gitignore`.
- **Environment & Tooling (I00-P02, Reviewed)**:
  - Portable diagnostic script (`tools/environment/doctor.ps1`), progressive context loading (L0–L6) in [docs/technical/ai-tooling.md](docs/technical/ai-tooling.md), and skills inventory in [docs/technical/development-environment.md](docs/technical/development-environment.md).
- **Engine Initialization (I00-P03, Reviewed)**:
  - Root `project.godot` configured for Godot 4.7.2, GL Compatibility renderer, and Nearest pixel-art filtering.
  - Minimal repository structure established with `.gitkeep` files.
  - Startup scene (`src/scenes/main/main.tscn`) displaying procedural pixel-art test pattern.
- **Validation Framework & Full HD (I00-P04, Reviewed)**:
  - Full HD logical reference resolution (1920 × 1080, D021).
  - Permanent Windows playtest executable policy at `build/windows/Triumvirat.exe` (D022).
  - Headless GDScript test runner (`tests/test_runner.gd`) and project test suite (`tests/`).
  - Python/Pillow asset validation tool (`tools/assets/validate_assets.py`) and unit tests (`tests/test_validate_assets.py`).
  - Unified validation entry point (`tools/validation/validate.ps1`).
- **Playtest Executable & CI (I00-P05, Reviewed)**:
  - Delivered first standalone Windows executable (`build/windows/Triumvirat.exe`) with embedded PCK.
  - Automated build script (`tools/build/build_windows.ps1`), export preset (`export_presets.cfg`), and build manifest (`build/windows/build-info.json`).
  - Configured GitHub Actions CI workflow (`.github/workflows/validate.yml`).
- **Build Reproducibility & CI Fix (I00-P05-F01, Reviewed)**:
  - Root-anchored `/build/` in `.gitignore` allowing `tools/build/build_windows.ps1` to be tracked.
  - Created root `requirements.txt` (`Pillow==12.1.1`) resolving CI pip cache failure.
  - Enhanced error detection and timeouts in validation script.
- **Final Foundation Validation & Hardening (I00-VAL01, Technical Validation Completed)**:
  - R01: Enforced mandatory validation gate in `tools/build/build_windows.ps1` (`-RequireAll`) and removed `-SkipValidation`.
  - R02: Staged provenance manifest generated and verified before build promotion; consistent pair promotion with automatic rollback.
  - R03: Dynamic build metadata discovery from `project.godot` (`config/name`, `config/version`) and `STATUS.md`, with optional CLI overrides.
  - R04: Terminating error handling (`-ErrorAction Stop`), non-destructive lock check preserving running PO game instances, and safety backup/rollback.
  - R05: Step 7e in `tools/validation/validate.ps1` explicitly verifies all required scripts (`tools/`) are tracked or staged in Git.
  - R06: Added `-RequireAll` parameter to `tools/validation/validate.ps1` and introduced distinct `OVERALL RESULT: PASSED (PARTIAL)` reporting when steps are skipped.
  - Full automated validation executed cleanly (7/7 passed, 24 assertions).
  - Standalone Windows executable rebuilt at `build/windows/Triumvirat.exe` (104.22 MB) with verified provenance manifest, passing headless and graphical smoke tests.

### Active Iteration Backlog (I00)
| Task ID | Description | Status |
| :--- | :--- | :--- |
| `I00-P01` | Project governance and AI workflow | **Reviewed** |
| `I00-P02` | Shared skills, dependency inventory and AI tooling | **Reviewed** |
| `I00-P03` | Minimal Godot project initialization | **Reviewed** |
| `I00-P04` | Automated testing and validation tooling | **Reviewed** |
| `I00-P05` | Windows export and continuous integration | **Reviewed** |
| `I00-P05-F01` | Build reproducibility and CI fix | **Reviewed** |
| `I00-VAL01` | Final foundation validation and build hardening | **Implemented (Technical Validation Completed)** |

---

## 3. Essential References

- [WORKFLOW.md](WORKFLOW.md) — Collaboration rules, lifecycle, and definition of done.
- [AGENTS.md](AGENTS.md) — Mandatory development and validation constraints for AI agents.
- [docs/decisions.md](docs/decisions.md) — Canonical architectural and design decisions (D001–D022).
- [docs/technical/validation.md](docs/technical/validation.md) — Unified validation command and test framework guide.
- [docs/technical/build-and-export.md](docs/technical/build-and-export.md) — Windows build pipeline & export guide.
- [docs/technical/development-environment.md](docs/technical/development-environment.md) — Environment setup & diagnostic guide.
- [docs/iterations/I00/scope.md](docs/iterations/I00/scope.md) — Scope and goals for iteration I00.
