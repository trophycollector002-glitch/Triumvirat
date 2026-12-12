# Iteration I00 — Acceptance Criteria

This document records the acceptance criteria for Iteration `I00` (Project Foundation) as well as the status of individual task acceptance.

---

## Overall Iteration I00 Completion Conditions

The complete foundation iteration `I00` will be considered complete and ready for owner sign-off when all of the following conditions are satisfied:

1. **Governance Operational**: Repository governance, collaboration rules, and definitions of done are documented and agreed upon.
2. **Shared Agent Instructions**: Interchangeable instructions for Codex and Gemini CLI are established and active.
3. **Development Tooling Identified**: Required CLI, engine, and scripting environments are verified.
4. **Relevant Skills Available**: Project-specific and auxiliary skills are organized and versioned where appropriate.
5. **Godot Project Operable**: A valid Godot 4.x project opens cleanly in the engine without errors or missing references.
6. **Minimal Application Launches**: A baseline application scene launches successfully in windowed and headless modes.
7. **Automated Validation Executable**: Headless GDScript testing and Python asset validation harnesses can be run via CLI.
8. **Windows Export Operational**: A functional Windows desktop executable can be built through headless export.
9. **Readiness for Gameplay**: The repository structure is ready for the first gameplay prototype in `I01`.

> **Status Notice**: The conditions above represent the **future completion criteria** for the entire `I00` iteration. They are not yet fully satisfied at this stage of initialization.

---

## Task Acceptance Status

| Task ID | Description | Acceptance Criteria Met? | Status |
| :--- | :--- | :--- | :--- |
| **`I00-P01`** | Governance, AI workflow & documentation | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P02`** | Shared skills, dependency inventory and AI tooling | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P03`** | Minimal Godot project initialization | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P04`** | Automated testing & validation tooling | **Yes** (Verified against P04 acceptance checklist) | **Implemented (Pending Review)** |
| `I00-P05` | Windows export & CI | Pending | Planned |
| `I00-VAL01` | Foundation validation | Pending | Planned |

---

## Task I00-P01 Acceptance Verification
Task `I00-P01` has been formally reviewed and approved by the ChatGPT project and merged into `develop`.

---

## Task I00-P02 Acceptance Verification
Task `I00-P02` has been formally reviewed and approved by the ChatGPT project. Review corrections R01–R06 were addressed in I00-P03.

---

## Task I00-P03 Acceptance Verification
Task `I00-P03` has been formally reviewed and approved by the ChatGPT project. Review observations R01–R02 were addressed in I00-P04.

---

## Task I00-P04 Acceptance Verification

Task `I00-P04` was validated against its specific acceptance criteria:
- [x] I00-P03 marked as reviewed in operational documentation.
- [x] Review observations addressed:
  - R01: `skills-lock.json` hash semantics and upstream tracking limitation explicitly documented in `docs/technical/development-environment.md`.
  - R02: Strict Godot reference version checking (`4.7.2.stable.official.ed1daf0bf`) enforced in `tools/environment/doctor.ps1`.
- [x] Single Full HD reference resolution (1920 × 1080, 16:9) approved and recorded as decision `D021`.
- [x] `project.godot` configured with `viewport_width=1920`, `viewport_height=1080`, `canvas_items` mode, `keep` aspect ratio.
- [x] Permanent Windows playtest executable policy (`build/windows/Triumvirat.exe`) approved and recorded as decision `D022`.
- [x] Iteration workflow and definition of done updated in `WORKFLOW.md` and `AGENTS.md`.
- [x] Native headless GDScript test runner created (`tests/test_runner.gd`) without external dependencies.
- [x] Initial project test coverage implemented and passing (6 tests, 19 assertions):
  - Viewport resolution is 1920x1080.
  - Stretch mode is canvas_items, aspect is keep, resizable is true.
  - Renderer is gl_compatibility.
  - Default texture filter is Nearest (0).
  - Main scene resource exists, loads, and instantiates cleanly.
  - Required scene nodes exist and technical test pattern dimensions/filter are verified.
- [x] Test failure detection empirically verified (runner reports expected vs actual and exits with code 1).
- [x] Python/Pillow graphical asset validation tool implemented (`tools/assets/validate_assets.py`).
- [x] Asset validator automated test suite implemented and passing (10/10 tests in `tests/test_validate_assets.py`).
- [x] Unified validation command created (`tools/validation/validate.ps1`) orchestrating all checks.
- [x] Exit codes verified: 0 on success, 1 on failure.
- [x] Startup scene updated to dynamic engine info (no obsolete hardcoded 1280x720).
- [x] No premature gameplay or production assets introduced.
- [x] Git diff whitespace and repository hygiene clean (`git diff --check`).
