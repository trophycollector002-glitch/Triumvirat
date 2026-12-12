# Iteration I00 — Backlog

This backlog tracks the foundational tasks required to establish the development environment for **Triumvirat**.

---

## Tasks

| Identifier | Description | Status | Reference |
| :--- | :--- | :--- | :--- |
| **`I00-P01`** | Project governance, AI collaboration and development workflow | **Reviewed** | [prompts/I00-P01.md](prompts/I00-P01.md) |
| **`I00-P02`** | Shared skills, dependency inventory and AI tooling | **Reviewed** | [prompts/I00-P02.md](prompts/I00-P02.md) |
| **`I00-P03`** | Minimal Godot project initialization | **Reviewed** | [prompts/I00-P03.md](prompts/I00-P03.md) |
| **`I00-P04`** | Automated testing and validation tooling | **Reviewed** | [prompts/I00-P04.md](prompts/I00-P04.md) |
| **`I00-P05`** | Windows export and continuous integration | **Pending Final Review** | [prompts/I00-P05.md](prompts/I00-P05.md) |
| **`I00-P05-F01`** | Build reproducibility and CI fix | **Implemented (Pending Review)** | [prompts/I00-P05-F01.md](prompts/I00-P05-F01.md) |
| **`I00-VAL01`** | Foundation validation | Planned | *To be prepared* |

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
- **Status**: Implemented; pending final review and remote CI verification.

### I00-P05-F01: Build Reproducibility and CI Fix
- **Scope**: Anchor build directory exclusion in `.gitignore` (`/build/`) so `tools/build/build_windows.ps1` is tracked; create `requirements.txt` for pip caching in GitHub Actions; improve validation error detection and timeouts.
- **Status**: Implemented and pending repository review.

### I00-VAL01: Foundation Validation
- **Scope**: Full dry-run of build, headless test suite, asset check, and development flow before opening Iteration I01.
- **Status**: Planned (Next task).
