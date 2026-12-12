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
| **`I00-P03`** | Minimal Godot project initialization | **Yes** (Verified against P03 acceptance checklist) | **Implemented (Pending Review)** |
| `I00-P04` | Automated testing & validation tooling | Pending | Planned |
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

Task `I00-P03` was validated against its specific acceptance criteria:
- [x] I00-P02 review corrections addressed:
  - R01: Machine-specific hardcoded paths removed from `tools/environment/doctor.ps1`.
  - R02: Dependency minimum version checks implemented and enforced.
  - R03: Health and exit codes checked for optional tools (`rg`, `codebase-memory-mcp`).
  - R04: Specific error message preserved on invalid explicit Godot path.
  - R05: External skills restoration documented based on `skills-lock.json`.
  - R06: Actual Godot reference version documented as `Godot 4.7.2-stable`.
- [x] Environment diagnostics pass with strict engine enforcement (`doctor.ps1 -FailOnMissingEngine`).
- [x] Actual Godot reference version documented in `docs/technical/development-environment.md`.
- [x] External skills restoration documented in `docs/technical/development-environment.md`.
- [x] Valid root-level `project.godot` exists and is properly configured.
- [x] Project uses native 2D rendering with `gl_compatibility` method.
- [x] Pixel-art texture filtering configured to Nearest (`default_texture_filter=0`).
- [x] Main scene configured (`res://src/scenes/main/main.tscn`) and loads cleanly.
- [x] Headless project import succeeds without errors (ExitCode: 0).
- [x] Headless application execution succeeds without errors or warnings (ExitCode: 0).
- [x] Script validation passes cleanly (`check_scripts_compile.gd`: 1 checked, 0 broken).
- [x] Scene structure integrity passes cleanly (`check_godot_project.py`: 0 errors, 0 warnings).
- [x] Graphical launch verified (`OpenGL API 3.3.0 NVIDIA - Compatibility`, ExitCode: 0).
- [x] Repository structure is clean and reproducible (`src/core`, `src/scenes`, `src/ui`, `src/data`, `assets/`, `tests/` with `.gitkeep`).
- [x] No workstation-specific dependencies or paths are embedded in project files.
- [x] No gameplay mechanics have been introduced.
- [x] No production art assets have been generated.
- [x] No speculative architecture has been introduced.
- [x] Operational documentation updated (`STATUS.md`, `CHANGELOG.md`, `README.md`, `backlog.md`, `acceptance.md`).
- [x] Git whitespace and repository hygiene checks pass.
