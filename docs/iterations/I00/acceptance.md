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
| **`I00-P02`** | Shared skills, dependency inventory and AI tooling | **Yes** (Verified against P02 acceptance checklist) | **Implemented (Pending Review)** |
| `I00-P03` | Minimal Godot project initialization | Pending | Planned |
| `I00-P04` | Automated testing & validation tooling | Pending | Planned |
| `I00-P05` | Windows export & CI | Pending | Planned |
| `I00-VAL01` | Foundation validation | Pending | Planned |

---

## Task I00-P01 Acceptance Verification
Task `I00-P01` has been formally reviewed and approved by the ChatGPT project and merged into `develop`.

---

## Task I00-P02 Acceptance Verification

Task `I00-P02` was validated against its specific acceptance criteria:
- [x] Development environment inventory performed and accurately recorded.
- [x] `tools/environment/doctor.ps1` created, portable, and operational.
- [x] Supported diagnostic modes tested (default, `-Detailed`, `-Json`, `-FailOnMissingEngine`, `-GodotPath`).
- [x] Missing dependencies handled gracefully with appropriate exit codes (0 for OK, 1 for required failure).
- [x] External skills in `.agents/skills/` remain ignored by Git.
- [x] Project-specific skills (`.agents/skills/triumvirat-*/`) remain eligible for versioning.
- [x] Selected external skills documented with upstream reference in `docs/technical/development-environment.md`.
- [x] Installation and verification status reported honestly (Godot 4.7.2 detected; Ripgrep/Codex CLI missing in PATH).
- [x] Codebase Memory MCP usage, GDScript parsing support, and fallbacks documented in `docs/technical/ai-tooling.md`.
- [x] Context7 operational access rules and privacy protections documented in `docs/technical/ai-tooling.md`.
- [x] Caveman evaluated without forced activation or proxy installation in `docs/technical/ai-tooling.md`.
- [x] `AGENTS.md` updated with concise token-efficiency guidance (< 150 lines: 70 lines).
- [x] `GEMINI.md` still imports `AGENTS.md` correctly (`@./AGENTS.md`).
- [x] Project vision updated to remove unapproved commitment postponing multiplayer until post-v1.0 while preserving unresolved status.
- [x] Internal Markdown links resolve to valid target files.
- [x] No credentials or machine-specific secrets are committed.
- [x] No gameplay implementation or Godot project files introduced prematurely.
- [x] Git diff whitespace checks pass without errors.
