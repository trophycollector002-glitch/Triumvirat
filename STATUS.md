# Current Operational Status

This document provides a concise operational status of the **Triumvirat** project for human contributors and AI development agents.

---

## 1. Project Snapshot

- **Current Iteration**: `I01 — First Playable Prototype`
- **Project State**: Active prototype development (internal playtest candidate)
- **Current Version**: `0.1.0` (internal playtest candidate)
- **Playable Build**: **Available** (`build/windows/Triumvirat.exe`, standalone `0.1.0` internal candidate).
- **Last Implemented Task**: `[I01-P05] Complete gameplay interface and playable Windows build`
- **Current Review Status**: `I01-P04 technically reviewed and CI verified. I01-P05 implemented. Product Owner visual acceptance and iteration sign-off pending.`
- **Next Planned Task**: `[I01-VAL01] End-to-end validation and owner playtest`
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
  - Authored iteration scope, functional specification, technical specification, backlog, and acceptance criteria.
  - Recorded deferred technical review observations from `I00` for resolution in `I01-VAL01`.

- **Minimal Gameplay Engine (I01-P02, Reviewed & CI Verified)**:
  - Two-player headless match logic supporting configured initialization, territorial placement, start-of-turn gold, victory, and restart.
  - Symmetrical starting positions at `(0, 5)` and `(11, 5)`.
  - Code review passed. Remote CI run [#49025821117](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49025821117) completed successfully.

- **Initial Graphical Assets (I01-P03, Technically Reviewed — Pending Artistic Approval)**:
  - Integrated AI-generated medieval pixel-art tiles: `assets/tiles/ground.png` and `assets/tiles/house.png`.
  - Both assets normalized to exact 128 × 128 PNG RGBA mode and verified with `validate_assets.py --profile tile`.
  - Preserved raw source images in `assets/raw/` (`ground.png`, `house.png`).
  - Generated representative board preview compositions (`build/previews/board_preview_12x12_100.png`, `board_preview_12x12_50.png`, `board_preview_detail_4x4.png`) via `tools/assets/create_board_preview.py`.
  - Created standalone Godot asset review scene (`src/scenes/review/asset_review.tscn`).
  - Added unit test in `tests/test_production.gd` confirming texture loading and 128 × 128 dimensions in Godot engine.
  - Full automated validation suite passing (26 GDScript tests, 589 assertions, 12 Python tests).
  - Technical repository review passed, including remote CI [#49029219140](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49029219140). Product Owner artistic approval is pending.

- **Interactive Board and Camera (I01-P04, Technically Reviewed & CI Verified)**:
  - Reusable clipped board viewport with bounded camera, numbered ownership outlines, authoritative placement highlights and preview, and deferred match refresh.
  - The standalone review scene exercises turns, restart and placement. Remote CI [#49030734437](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49030734437) passed. Product Owner visual acceptance is pending.

- **Complete Gameplay Interface and Windows Build (I01-P05, Implemented)**:
  - The production entry point opens a playable hot-seat match with a French HUD, construction panel and restartable victory modal.
  - The canonical executable passed the required build gate (38 GDScript tests, 1,021 assertions, 12 Python tests) and starts directly on the production match. Windows interaction verified both winners, resizing and restart.
  - The build pipeline identifies the actual dirty working tree, and verifies rollback. The embedded PCK excludes raw art, review content, tests, tools, documentation and generated build previews.

### Deferred Presentation Considerations
- **I01-VAL01**: Complete final owner playtest and approval.
- **Future asset tasks**: Distinguish size/mode normalization from genuine pixel-grid consistency.

### Active Iteration Backlog (I01)
| Task ID | Description | Status |
| :--- | :--- | :--- |
| `I01-P01` | Functional and technical specifications | **Reviewed & Accepted** |
| `I01-P02` | Minimal gameplay engine | **Reviewed & CI Verified** |
| `I01-P03` | Initial graphical assets | **Technically Reviewed (Artistic Approval Pending)** |
| `I01-P04` | Interactive board and camera | **Technically Reviewed & CI Verified** |
| `I01-P05` | Gameplay interface and complete match | **Implemented** |
| `I01-VAL01` | End-to-end validation and playtest delivery | Planned |

---

## 3. Essential References

- [WORKFLOW.md](WORKFLOW.md) — Collaboration rules, lifecycle, and definition of done.
- [AGENTS.md](AGENTS.md) — Mandatory development and validation constraints for AI agents.
- [docs/decisions.md](docs/decisions.md) — Canonical architectural and design decisions (D001–D032).
- [docs/art/art-direction.md](docs/art/art-direction.md) — Artistic identity, pixel art standards, and rendering baseline.
- [docs/art/asset-pipeline.md](docs/art/asset-pipeline.md) — Asset production workflow, technical validation, and budgets.
- [docs/iterations/I01/scope.md](docs/iterations/I01/scope.md) — Scope and goals for iteration I01.
- [docs/iterations/I01/functional-specification.md](docs/iterations/I01/functional-specification.md) — Authoritative gameplay rules and match lifecycle.
- [docs/iterations/I01/technical-specification.md](docs/iterations/I01/technical-specification.md) — Component architecture and technical constraints.
- [docs/iterations/I01/acceptance.md](docs/iterations/I01/acceptance.md) — Acceptance criteria and verification scenarios.
- [docs/technical/validation.md](docs/technical/validation.md) — Unified validation command and test framework guide.
- [docs/technical/build-and-export.md](docs/technical/build-and-export.md) — Windows build pipeline & export guide.
