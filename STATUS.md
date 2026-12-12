# Current Operational Status

This document provides a concise operational status of the **Triumvirat** project for human contributors and AI development agents.

---

## 1. Project Snapshot

- **Current Iteration**: `I01 — First Playable Prototype`
- **Project State**: Active prototype development (gameplay implementation phase)
- **Current Version**: `0.0.1-pre` (`v0.1.0` target for `I01`)
- **Playable Build**: **Available** (`build/windows/Triumvirat.exe`, 104.22 MB, standalone Full HD executable)
- **Last Implemented Task**: `[I01-P02] Minimal gameplay engine`
- **Current Review Status**: `Iteration I00 approved & closed. I01-P01 reviewed and accepted. I01-P02 implemented and validated headlessly`
- **Next Planned Task**: `[I01-P03] Initial graphical assets`
- **Known Blockers**: None

---

## 2. Implementation Progress

### Completed Foundation (Iteration I00 — Approved & Closed)
- **Governance & Configuration (I00-P01, Reviewed)**: Repository documentation, workflow, agent guidelines, branching model.
- **Environment & Tooling (I00-P02, Reviewed)**: Diagnostic doctor (`tools/environment/doctor.ps1`), progressive context loading (L0–L6), skills inventory.
- **Engine Initialization (I00-P03, Reviewed)**: Root `project.godot` (Godot 4.7.2, GL Compatibility, Nearest filter), folder layout, startup scene.
- **Validation Framework & Full HD (I00-P04, Reviewed)**: Full HD logical resolution (D021), headless GDScript test runner (`tests/test_runner.gd`), Python asset validator (`tools/assets/validate_assets.py`), unified validation script (`tools/validation/validate.ps1`), permanent executable policy (D022).
- **Playtest Executable & CI (I00-P05, Reviewed)**: Standalone Windows executable export, export preset (`export_presets.cfg`), provenance manifest (`build-info.json`), CI workflow (`.github/workflows/validate.yml`).
- **Build Reproducibility & CI Fix (I00-P05-F01, Reviewed)**: Root-anchored `/build/` in `.gitignore`, `requirements.txt` for pip caching, timeout and error handling enhancements.
- **Final Foundation Validation & Hardening (I00-VAL01, Reviewed & Approved)**: Mandatory validation gate (`-RequireAll`), staged manifest validation, safe rollback, non-destructive lock check, dynamic metadata discovery, Git tracking checks in hygiene. Remote CI run [#49020661232](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49020661232) verified. Product Owner visual playtest approved.

### Active Iteration Progress (Iteration I01 — First Playable Prototype)
- **Specifications & Formal Setup (I01-P01, Reviewed & Accepted)**:
  - Formally closed Iteration `I00` with authoritative Product Owner sign-off.
  - Registered approved game design decisions `D023` through `D032` in `docs/decisions.md`.
  - Authored iteration scope (`docs/iterations/I01/scope.md`), functional specification (`docs/iterations/I01/functional-specification.md`), and technical specification (`docs/iterations/I01/technical-specification.md`).
  - Defined measurable acceptance criteria (`docs/iterations/I01/acceptance.md`) and implementation backlog (`docs/iterations/I01/backlog.md`).
  - Recorded deferred technical review observations from `I00` for resolution in `I01-VAL01`.

- **Minimal Gameplay Engine (I01-P02, Implemented)**:
  - Two-player headless matches support configured initialization, territorial placement, start-of-turn gold, victory, and restart.
  - The Maison tile resolves from a declarative catalog. Turn identifiers reject obsolete commands across turns and restarts.
  - The available Windows executable is the I00 foundation build. Graphical gameplay acceptance and the I01 export are pending.

### Active Iteration Backlog (I01)
| Task ID | Description | Status |
| :--- | :--- | :--- |
| `I01-P01` | Functional and technical specifications | **Reviewed** |
| `I01-P02` | Minimal gameplay engine | **Implemented** |
| `I01-P03` | Initial graphical assets | Planned |
| `I01-P04` | Interactive board and camera | Planned |
| `I01-P05` | Gameplay interface and complete match | Planned |
| `I01-VAL01` | End-to-end validation and playtest delivery | Planned |

---

## 3. Essential References

- [WORKFLOW.md](WORKFLOW.md) — Collaboration rules, lifecycle, and definition of done.
- [AGENTS.md](AGENTS.md) — Mandatory development and validation constraints for AI agents.
- [docs/decisions.md](docs/decisions.md) — Canonical architectural and design decisions (D001–D032).
- [docs/iterations/I01/scope.md](docs/iterations/I01/scope.md) — Scope and goals for iteration I01.
- [docs/iterations/I01/functional-specification.md](docs/iterations/I01/functional-specification.md) — Authoritative gameplay rules and match lifecycle.
- [docs/iterations/I01/technical-specification.md](docs/iterations/I01/technical-specification.md) — Component architecture and technical constraints.
- [docs/iterations/I01/acceptance.md](docs/iterations/I01/acceptance.md) — Acceptance criteria and verification scenarios.
- [docs/technical/validation.md](docs/technical/validation.md) — Unified validation command and test framework guide.
- [docs/technical/build-and-export.md](docs/technical/build-and-export.md) — Windows build pipeline & export guide.
