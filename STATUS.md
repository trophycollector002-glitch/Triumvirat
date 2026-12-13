# Current Operational Status

This document provides a concise operational status of the **Triumvirat** project for human contributors and AI development agents.

---

## 1. Project Snapshot

- **Current Iteration**: `I01 — First Playable Prototype`
- **Project State**: Active prototype development (internal playtest candidate)
- **Current Version**: `0.1.0` (internal playtest candidate)
- **Playable Build**: **Available** (`build/windows/Triumvirat.exe`, standalone `0.1.0` candidate with fullscreen startup and quit controls).
- **Last Implemented Task**: `[I01-VAL01] Final playtest corrections and iteration validation`
- **Current Review Status**: `I01-P05 technically reviewed and CI verified (run #49083118784). Product Owner accepted initial gameplay and artistic direction. I01-VAL01 implemented (fullscreen startup, quit controls, Gameplay First guidance). Final PO sign-off pending verification of both corrections.`
- **Next Planned Task**: `Final Product Owner verification and Iteration I01 closure`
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

- **Initial Graphical Assets (I01-P03, Reviewed & CI Verified — Art Accepted by PO)**:
  - Integrated AI-generated medieval pixel-art tiles: `assets/tiles/ground.png` and `assets/tiles/house.png`.
  - Both assets normalized to exact 128 × 128 PNG RGBA mode and verified with `validate_assets.py --profile tile`.
  - Preserved raw source images in `assets/raw/` (`ground.png`, `house.png`).
  - Generated representative board preview compositions (`build/previews/board_preview_12x12_100.png`, `board_preview_12x12_50.png`, `board_preview_detail_4x4.png`) via `tools/assets/create_board_preview.py`.
  - Created standalone Godot asset review scene (`src/scenes/review/asset_review.tscn`).
  - Added unit test in `tests/test_production.gd` confirming texture loading and 128 × 128 dimensions in Godot engine.
  - Technical repository review and remote CI [#49029219140](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49029219140) passed. Product Owner accepted initial art direction and illustrations during I01 playtesting.

- **Interactive Board and Camera (I01-P04, Reviewed & CI Verified — Visuals Accepted by PO)**:
  - Reusable clipped board viewport with bounded camera, numbered ownership outlines, authoritative placement highlights and preview, and deferred match refresh.
  - The standalone review scene exercises turns, restart and placement. Remote CI [#49030734437](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49030734437) passed. Product Owner accepted board readability, interaction, and camera navigation during I01 playtesting.

- **Complete Gameplay Interface and Windows Build (I01-P05, Reviewed & CI Verified — Playtested by PO)**:
  - The production entry point opens a playable hot-seat match with a French HUD, construction panel and restartable victory modal.
  - Remote CI [#49083118784](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49083118784) completed successfully.
  - Product Owner successfully playtested the standalone candidate and accepted initial art direction, illustrations, board readability, construction interactions, turn management, resource production, victory/restart, and the full gameplay loop. Two functional issues were identified: windowed mode causing taskbar interference with bottom-edge scrolling, and lack of an explicit quit button.

- **Final Playtest Corrections and Iteration Validation (I01-VAL01, Implemented)**:
  - Configured default fullscreen startup (`display/window/size/mode=3`), eliminating Windows taskbar obstruction and restoring bottom-edge camera scrolling access.
  - Added French `Quitter le jeu` button in ConstructionPanel secondary action area and VictoryModal overlay, cleanly terminating the application via `get_tree().quit()` with testable `quit_handler` injection.
  - Enriched Gameplay First development principles in `WORKFLOW.md` and `docs/decisions.md` (D015).
  - Added focused unit tests in `tests/test_project_settings.gd` and `tests/test_match_screen.gd` (40 GDScript tests, 1,088 assertions).
  - Rebuilt canonical Windows standalone executable `build/windows/Triumvirat.exe`.

### Deferred Presentation Considerations
- **Future asset tasks**: Distinguish size/mode normalization from genuine pixel-grid consistency.
- **Dedicated Polish Phase**: High-end visual and ergonomic refinements deferred to a dedicated polish phase once core systems stabilize, preserving long-term AAA ambition without delaying gameplay increments.

### Active Iteration Backlog (I01)
| Task ID | Description | Status |
| :--- | :--- | :--- |
| `I01-P01` | Functional and technical specifications | **Reviewed & Accepted** |
| `I01-P02` | Minimal gameplay engine | **Reviewed & CI Verified** |
| `I01-P03` | Initial graphical assets | **Reviewed & CI Verified (Art Accepted by PO)** |
| `I01-P04` | Interactive board and camera | **Reviewed & CI Verified (Visuals Accepted by PO)** |
| `I01-P05` | Gameplay interface and complete match | **Reviewed & CI Verified (Playtested by PO)** |
| `I01-VAL01` | Final playtest corrections and iteration validation | **Implemented (Final PO Sign-off Pending)** |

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
