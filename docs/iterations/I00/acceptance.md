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

> **Status Notice**: Conditions 1 through 8 are currently satisfied. Condition 9 will be formally proven in iteration closure task `I00-VAL01`.

---

## Task Acceptance Status

| Task ID | Description | Acceptance Criteria Met? | Status |
| :--- | :--- | :--- | :--- |
| **`I00-P01`** | Governance, AI workflow & documentation | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P02`** | Shared skills, dependency inventory and AI tooling | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P03`** | Minimal Godot project initialization | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P04`** | Automated testing & validation tooling | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P05`** | Windows export & CI | **Yes** (Implementation complete; pending remote CI verification) | **Pending Final Review** |
| **`I00-P05-F01`** | Build reproducibility and CI fix | **Yes** (Verified against P05-F01 acceptance checklist) | **Implemented (Pending Review)** |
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
Task `I00-P04` has been formally reviewed and approved by the ChatGPT project. Review observations R01–R08 were addressed in I00-P05.

---

## Task I00-P05 Acceptance Verification
Task `I00-P05` has delivered the standalone executable (`build/windows/Triumvirat.exe`), build script (`tools/build/build_windows.ps1`), export preset (`export_presets.cfg`), and CI configuration (`.github/workflows/validate.yml`). Task `I00-P05-F01` addressed review defects B01 and B02.

---

## Task I00-P05-F01 Acceptance Verification

Task `I00-P05-F01` was validated against its specific acceptance criteria:
- [x] Build script `tools/build/build_windows.ps1` is eligible for Git tracking (not ignored) and ready for staging.
- [x] Generated executable (`build/windows/Triumvirat.exe`) and build manifest (`build/windows/build-info.json`) remain properly excluded by root-anchored `/build/`.
- [x] Python dependency manifest `requirements.txt` (`Pillow==12.1.1`) exists at repository root.
- [x] CI Python cache failure addressed in `.github/workflows/validate.yml` (`cache-dependency-path: "requirements.txt"` and `pip install -r requirements.txt`).
- [x] CI workflow prefers console executable (`*console*.exe`) for headless validation and strictly verifies `4.7.2.stable.official.ed1daf0bf`.
- [x] Validation diagnostics and hygiene checks corrected in `tools/validation/validate.ps1`:
  - Detects multiline Godot errors (`SCRIPT ERROR:`, `^ERROR:`, `Parse Error:`) across both stdout and stderr.
  - Removes hardcoded test count strings.
  - Verifies staged and unstaged whitespace checks (`git diff --check`, `git diff --cached --check`).
  - Verifies that `tools/build/build_windows.ps1` is not ignored and exists.
  - Detects accidentally tracked Python bytecode (`*.pyc`) and build artifacts.
- [x] Full local validation passes (`tools/validation/validate.ps1` 7/7 steps passed).
- [x] Windows executable generation and smoke test pass (`tools/build/build_windows.ps1`, `build/windows/Triumvirat.exe`).
- [x] Existing build protection remains operational (locked file detection preserves previous functional build).
- [x] No unrelated changes introduced.
- [x] Remote CI status reported honestly: **Pending remote CI execution** (local tests pass; remote run will trigger upon commit and push).
