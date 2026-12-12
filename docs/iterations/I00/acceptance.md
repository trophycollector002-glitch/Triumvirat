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
| **`I00-P01`** | Governance, AI workflow & documentation | **Yes** (Verified against P01 acceptance checklist) | **Implemented (Pending Review)** |
| `I00-P02` | Shared skills & dependency inventory | Pending | Planned |
| `I00-P03` | Minimal Godot project initialization | Pending | Planned |
| `I00-P04` | Automated testing & validation tooling | Pending | Planned |
| `I00-P05` | Windows export & CI | Pending | Planned |
| `I00-VAL01` | Foundation validation | Pending | Planned |

---

## Task I00-P01 Acceptance Verification

Task `I00-P01` was validated against its specific acceptance criteria:
- [x] All 15 required repository files created in specified paths.
- [x] Internal Markdown links resolve to existing files.
- [x] `README.md` is concise (< 100 lines: ~68 lines).
- [x] `AGENTS.md` is concise (< 150 lines: ~65 lines).
- [x] `STATUS.md` is concise (< 100 lines: ~46 lines).
- [x] `GEMINI.md` imports `AGENTS.md` correctly (`@./AGENTS.md`).
- [x] `WORKFLOW.md` establishes complete collaboration model, roles, and definitions of done.
- [x] Foundational principles (Gameplay First, Artistic Consistency) documented.
- [x] Pixel art confirmed as visual direction; AI generation as primary art source; Python/Pillow for technical checks.
- [x] Artistic iteration budget defined.
- [x] `ROADMAP.md` distinguishes planned vs implemented work; no gameplay marked implemented.
- [x] `STATUS.md` accurately describes pre-development status and lack of playable build.
- [x] Decisions register (`docs/decisions.md`) distinguishes approved decisions (`D001`–`D020`) from unresolved topics in `docs/vision.md`.
- [x] Project-specific skills (`.agents/skills/triumvirat-*/`) eligible for versioning; external skills ignored.
- [x] No gameplay implementation introduced.
- [x] No graphical assets generated.
- [x] No unrelated repository changes introduced.
- [x] Git diff whitespace checks pass.
