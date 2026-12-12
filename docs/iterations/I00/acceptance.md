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

> **Iteration Closure Notice**: All completion conditions (1 through 9) have been satisfied and formally verified.
> - **Technical Validation**: Completed (all 7 automated checks passed).
> - **Repository Review**: Completed.
> - **Remote CI**: Successfully completed ([Run #49020661232](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49020661232) on commit `a1cf711827fafe4048a141f5766d773659ac25a4`).
> - **Product Owner Acceptance**: Explicitly approved by Product Owner (Franck): *"Je valide visuellement l'exécutable et j'approuve la clôture de I00. Nous pouvons commencer I01."*
> - **Iteration Status**: **Approved and Closed**. Iteration `I01` is formally opened.

---

## Task Acceptance Status

| Task ID | Description | Acceptance Criteria Met? | Status |
| :--- | :--- | :--- | :--- |
| **`I00-P01`** | Governance, AI workflow & documentation | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P02`** | Shared skills, dependency inventory and AI tooling | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P03`** | Minimal Godot project initialization | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P04`** | Automated testing & validation tooling | **Yes** (Reviewed by ChatGPT project) | **Reviewed** |
| **`I00-P05`** | Windows export & CI | **Yes** (Reviewed in iteration review) | **Reviewed** |
| **`I00-P05-F01`** | Build reproducibility and CI fix | **Yes** (Reviewed in iteration review) | **Reviewed** |
| **`I00-VAL01`** | Final foundation validation and build hardening | **Yes** (Reviewed and approved by Product Owner) | **Reviewed & Approved** |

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
Task `I00-P05` has delivered the standalone executable (`build/windows/Triumvirat.exe`), build script (`tools/build/build_windows.ps1`), export preset (`export_presets.cfg`), and CI configuration (`.github/workflows/validate.yml`). Task `I00-P05-F01` addressed review defects B01 and B02. Verified in iteration review.

---

## Task I00-P05-F01 Acceptance Verification
Task `I00-P05-F01` addressed build script tracking, Python dependency manifest, and CI configuration. Verified in iteration review.

---

## Task I00-VAL01 Acceptance Verification

Task `I00-VAL01` addressed final review corrections R01–R06 and validated the foundation before I01:
- [x] **R01 (Mandatory validation gate)**: Removed `-SkipValidation` option from `tools/build/build_windows.ps1`. Canonical executable delivery strictly requires complete automated validation.
- [x] **R02 (Executable and manifest consistency)**: Generates and verifies `build/staging/build-info.json` before build promotion. Treats executable and provenance manifest as a consistent build pair. Retains previous functional pair during promotion and automatically restores it upon failure.
- [x] **R03 (Dynamic build identification)**: Removed hardcoded iteration, task, and application version from `tools/build/build_windows.ps1`. Discovers metadata dynamically from `project.godot` (`config/name`, `config/version`) and `STATUS.md` (`Current Iteration`, `Last Implemented Task`), with optional CLI overrides.
- [x] **R04 (Reliable error handling)**: Terminating error handling (`-ErrorAction Stop`) on critical PowerShell filesystem operations. Non-destructive lock check avoids killing running Product Owner instances. Backup and rollback mechanism ensures failed promotion never leaves a broken build.
- [x] **R05 (Repository hygiene)**: Extended Step 7e in `tools/validation/validate.ps1` to explicitly verify that all required scripts (`tools/`) are tracked or staged in Git, not merely present locally and unignored. Preserves Git exclusions for generated binaries, manifests, and Python caches.
- [x] **R06 (Partial validation reporting)**: Added `-RequireAll` parameter to `tools/validation/validate.ps1`. Skipping validation steps clearly reports `OVERALL RESULT: PASSED (PARTIAL)` and fails when `-RequireAll` is set.
- [x] **Full automated validation passes**: All 7 checks passed cleanly (`tools/validation/validate.ps1 -RequireAll`, 7 GDScript tests, 24 assertions).
- [x] **Updated standalone Windows executable**: Built at `build/windows/Triumvirat.exe` (104.22 MB, SHA-256 verified against `build-info.json`). Passed headless and graphical windowed smoke tests (60 frames).
- [x] **Remote CI status verified**: Subsequent CI run ([#49020661232](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49020661232)) on commit `a1cf711827fafe4048a141f5766d773659ac25a4` completed with success across all steps (setup, Python, Godot 4.7.2, and unified validation suite).
- [x] **Product Owner visual playtest approved**: Product Owner Franck explicitly confirmed visual validation and approved closure of iteration I00: *"Je valide visuellement l'exécutable et j'approuve la clôture de I00. Nous pouvons commencer I01."*
- [x] **Honest documentation and closure**:
  - Technical validation completed.
  - Remote CI verified and passed.
  - Product Owner visual playtest approved.
  - Iteration I00 formally approved and closed; Iteration I01 opened.
  - No gameplay mechanics or speculative architecture introduced.
