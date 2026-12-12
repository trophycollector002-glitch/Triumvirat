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
| **`I00-P05`** | Windows export & CI | **Yes** (Verified against P05 acceptance checklist) | **Implemented (Pending Review)** |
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

Task `I00-P05` was validated against its specific acceptance criteria:
- [x] I00-P04 review corrections addressed:
  - R01: Python bytecode untracked and `.gitignore` updated for `__pycache__/` and `*.pyc`.
  - R02: `tests/test_main_scene.gd` tests true SceneTree lifecycle (`add_child` to active tree, no manual `_ready()`, texture non-null assert, clean cleanup).
  - R03: `tests/test_runner.gd` enforces TestCase contract, fails on 0-assertion tests, fresh isolated test instances, fails on 0 discovered tests.
  - R04: `tools/validation/validate.ps1` preserves actionable diagnostics on failures, avoids unconditional suppression.
  - R05: Bounded execution and timeout enforcement integrated (`Run-ProcessWithTimeout`).
  - R06: `tile` profile in `tools/assets/validate_assets.py` strictly enforces 32-bit RGBA (rejects `LA` and indexed transparency; 12 unit tests passing).
  - R07: Shared executable discovery consolidated in `tools/common/discovery.ps1`, explicit invalid paths cause immediate failure.
  - R08: `WORKFLOW.md` iteration lifecycle updated to require standalone executable delivery before owner playtesting (D022).
- [x] Full automated validation succeeds via `tools/validation/validate.ps1` (7/7 steps passed).
- [x] Godot 4.7.2 engine and matching release export templates verified in `%APPDATA%\Godot\export_templates\4.7.2.stable\`.
- [x] Version-controlled Windows export preset created in `export_presets.cfg` (`Windows Desktop`).
- [x] Reusable Windows build script implemented (`tools/build/build_windows.ps1`).
- [x] Standalone Windows executable generated at canonical path `build/windows/Triumvirat.exe` (104.22 MB, embedded PCK).
- [x] Exported executable passes independent headless smoke test (`--headless --quit-after 30`) and graphical execution.
- [x] Repeated builds reuse the same canonical location.
- [x] Failed builds preserve previous functional executable (verified via exclusive file lock test).
- [x] Build provenance accurately recorded in `build/windows/build-info.json`.
- [x] Unique Full HD reference resolution (1920 × 1080) preserved.
- [x] Minimal GitHub Actions CI workflow configured (`.github/workflows/validate.yml`).
- [x] CI status honestly reported: local validation passes; remote execution pending first push of workflow.
- [x] Generated binaries and caches excluded from Git (`build/`, `__pycache__/`).
- [x] Operational documentation updated (`build-and-export.md`, `STATUS.md`, `CHANGELOG.md`, `README.md`, `WORKFLOW.md`).
- [x] No gameplay mechanics or production art assets introduced.
- [x] Git diff whitespace and repository hygiene clean (`git diff --check`).
