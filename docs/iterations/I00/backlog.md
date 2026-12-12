# Iteration I00 — Backlog

This backlog tracks the foundational tasks required to establish the development environment for **Triumvirat**.

> **Iteration Status**: **Approved and Closed** following Product Owner visual playtest approval and successful remote CI verification ([Run #49020661232](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49020661232)). Iteration `I01` is open.

---

## Tasks

| Identifier | Description | Status | Reference |
| :--- | :--- | :--- | :--- |
| **`I00-P01`** | Project governance, AI collaboration and development workflow | **Reviewed** | [prompts/I00-P01.md](prompts/I00-P01.md) |
| **`I00-P02`** | Shared skills, dependency inventory and AI tooling | **Reviewed** | [prompts/I00-P02.md](prompts/I00-P02.md) |
| **`I00-P03`** | Minimal Godot project initialization | **Reviewed** | [prompts/I00-P03.md](prompts/I00-P03.md) |
| **`I00-P04`** | Automated testing and validation tooling | **Reviewed** | [prompts/I00-P04.md](prompts/I00-P04.md) |
| **`I00-P05`** | Windows export and continuous integration | **Reviewed** | [prompts/I00-P05.md](prompts/I00-P05.md) |
| **`I00-P05-F01`** | Build reproducibility and CI fix | **Reviewed** | [prompts/I00-P05-F01.md](prompts/I00-P05-F01.md) |
| **`I00-VAL01`** | Final foundation validation and build hardening | **Reviewed & Approved** | [prompts/I00-VAL01.md](prompts/I00-VAL01.md) |

---

## Task Details

### I00-P01: Project Governance, AI Collaboration and Development Workflow
- **Scope**: Repository structure, README, AGENTS, GEMINI, WORKFLOW, ROADMAP, STATUS, CHANGELOG, product vision, decisions register, art direction, asset pipeline, iteration documents, and Git ignore rules.
- **Status**: Reviewed successfully by ChatGPT project; merged into `develop`.

### I00-P02: Shared Skills, Dependency Inventory and AI Tooling
- **Scope**: Environment diagnostic script (`tools/environment/doctor.ps1`), external skills inventory, progressive context loading (L0–L6) in `docs/technical/ai-tooling.md`, development environment guide in `docs/technical/development-environment.md`, and token efficiency rules in `AGENTS.md`. Addressed review items R01–R06 in I00-P03.
- **Status**: Reviewed successfully by ChatGPT project; merged into `develop`.

### I00-P03: Minimal Godot Project Initialization
- **Scope**: Initialize Godot 4.7.2 project (`project.godot`), configure 2D pixel-art display and GL Compatibility settings, define minimal repository structure (`src/`, `assets/`, `tests/`), and create startup scene with pixel-art test pattern.
- **Status**: Reviewed successfully by ChatGPT project; merged into `develop`.

### I00-P04: Automated Testing and Validation Tooling
- **Scope**: Establish native headless GDScript test runner (`tests/test_runner.gd`), initial test coverage (`tests/`), Python asset validator (`tools/assets/validate_assets.py`), asset unit tests (`tests/test_validate_assets.py`), unified validation script (`tools/validation/validate.ps1`), Full HD resolution (D021), and permanent Windows playtest executable policy (D022).
- **Status**: Reviewed successfully by ChatGPT project; merged into `develop`.

### I00-P05: Windows Export and Continuous Integration
- **Scope**: Deliver standalone Windows playtest executable at `build/windows/Triumvirat.exe`, automated export script with staging and rollback (`tools/build/build_windows.ps1`), export preset (`export_presets.cfg`), build provenance (`build/windows/build-info.json`), and CI workflow (`.github/workflows/validate.yml`). Addressed review observations R01–R08.
- **Status**: Reviewed and verified in iteration review.

### I00-P05-F01: Build Reproducibility and CI Fix
- **Scope**: Anchor build directory exclusion in `.gitignore` (`/build/`) so `tools/build/build_windows.ps1` is tracked; create `requirements.txt` for pip caching in GitHub Actions; improve validation error detection and timeouts.
- **Status**: Reviewed and verified in iteration review.

### I00-VAL01: Final Foundation Validation and Build Hardening
- **Scope**: Finalize foundation validation before I01. Addressed review items R01–R06: mandatory validation gate (`-RequireAll`, removed `-SkipValidation`), executable/manifest consistency and pre-promotion pair validation, dynamic metadata discovery (`project.godot`, `STATUS.md`), terminating error handling and non-destructive locked instance check, Git tracking verification in hygiene check (7e), and partial validation reporting (`PASSED (PARTIAL)` vs `PASSED`). Executed full automated validation (7/7 passed, 24 assertions), built and verified updated standalone Windows executable (`build/windows/Triumvirat.exe`, 104.22 MB, SHA-256 verified), and tested headless and graphical launch.
- **Status**: Reviewed & Approved. Full automated validation passed, remote CI completed successfully, and visual playtest was approved by the Product Owner. Iteration I00 is closed.
