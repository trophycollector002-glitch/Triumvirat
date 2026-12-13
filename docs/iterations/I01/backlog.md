# Iteration I01 — Backlog: First Playable Prototype

This backlog tracks the foundational gameplay tasks required to deliver the first playable prototype of **Triumvirat** (`v0.1.0`).

---
## Tasks Overview

| Identifier | Description | Status | Reference |
| :--- | :--- | :--- | :--- |
| **`I01-P01`** | Functional and technical specifications | **Reviewed & Accepted** | [prompts/I01-P01.md](prompts/I01-P01.md) |
| **`I01-P02`** | Minimal gameplay engine | **Reviewed & CI Verified** | [prompts/I01-P02.md](prompts/I01-P02.md) |
| **`I01-P03`** | Initial graphical assets | **Reviewed & CI Verified (Art Accepted by PO)** | [prompts/I01-P03.md](prompts/I01-P03.md) |
| **`I01-P04`** | Interactive board and camera | **Reviewed & CI Verified (Visuals Accepted by PO)** | [prompts/I01-P04.md](prompts/I01-P04.md) |
| **`I01-P05`** | Gameplay interface and complete match | **Reviewed & CI Verified (Playtested by PO)** | [prompts/I01-P05.md](prompts/I01-P05.md) |
| **`I01-VAL01`** | Final playtest corrections and iteration validation | **Reviewed & CI Verified (Approved by PO)** | [prompts/I01-VAL01.md](prompts/I01-VAL01.md) |
| **`I01-REL01`** | Iteration closure and repository versioning | **Implemented (Release Prepared)** | [prompts/I01-REL01.md](prompts/I01-REL01.md) |

---

## Task Details

### I01-P01: Functional and Technical Specifications
...
- **Scope**:
  - Consolidate approved decisions `D023` through `D032` in `docs/decisions.md`.
  - Formally record the approval and closure of Iteration `I00`.
  - Author iteration scope (`docs/iterations/I01/scope.md`), functional specification (`docs/iterations/I01/functional-specification.md`), and technical specification (`docs/iterations/I01/technical-specification.md`).
  - Define measurable acceptance criteria (`docs/iterations/I01/acceptance.md`) and task backlog (`docs/iterations/I01/backlog.md`).
  - Record deferred technical review observations from `I00` for resolution in `I01-VAL01`.
- **Status**: Reviewed and accepted.

### I01-P02: Minimal Gameplay Engine
- **Scope**:
  - Implement core domain models in `src/core/`: `match_config.gd`, `board_state.gd`, `player_state.gd`, `tile_instance.gd`, `placement_validator.gd`, `production_service.gd`, `match_controller.gd`.
  - Implement declarative Maison resource (`src/data/tiles/house.tres`) and single-entry lookup (`src/data/tile_catalog.gd`).
  - Implement contiguous orthogonal placement validation rules, turn state machine, start-of-turn gold production, victory detection ($\ge 20$ gold), and match reset logic.
  - Implement comprehensive headless unit test suites in `tests/`: `test_board_state.gd`, `test_placement_rules.gd`, `test_production.gd`, `test_match_controller.gd`.
- **Status**: Reviewed and approved in code review; remote CI verified ([Run #49025821117](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49025821117)).

### I01-P03: Initial Graphical Assets
- **Scope**:
  - Generate or source the minimal coherent medieval pixel-art tile assets: empty ground tile (`assets/tiles/ground.png`) and House tile (`assets/tiles/house.png`) at 128 × 128 PNG RGBA.
  - Normalize and validate assets using `tools/assets/validate_assets.py --profile tile`.
  - Archive raw source images in `assets/raw/` (`ground.png`, `house.png`).
  - Create representative board composition previews at 100% and 50% display scales using `tools/assets/create_board_preview.py`.
  - Create standalone visual review scene in Godot (`src/scenes/review/asset_review.tscn`).
  - Add unit test coverage in `tests/test_production.gd` confirming texture loading and 128 × 128 dimensions in Godot.
- **Status**: Reviewed and approved. Remote CI verified ([Run #49029219140](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49029219140)). Product Owner accepted initial artistic direction and tile illustrations during I01 playtesting.

### I01-P04: Interactive Board and Camera
- **Scope**:
  - Implement 2D board grid rendering in `src/scenes/match/board_view.gd` using 128 × 128 tile positioning.
  - Render independent player ownership visual indicators (Blue vs. Red).
  - Implement bounded camera edge-scrolling in `src/scenes/match/camera_controller.gd` with boundary clamping and edge margin triggers.
  - Implement mouse coordinate picking, valid placement cell highlighting, semi-transparent preview, and valid/invalid visual feedback.
- **Status**: Reviewed and approved. Remote CI verified ([Run #49030734437](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49030734437)). Product Owner accepted board readability, interactions, and camera navigation during I01 playtesting.

### I01-P05: Gameplay Interface and Complete Match
- **Scope**:
  - Implement Full HD HUD in `src/scenes/match/match_hud.gd`: round/turn counter, player gold balances, victory progression (`X / 20`), active player indicator.
  - Implement construction and action panel in `src/scenes/match/construction_panel.gd`: House card, cost, production stat, `Construire` toggle, and `Terminer le tour` button.
  - Implement victory screen and restart action in `src/scenes/match/victory_modal.gd`.
  - Wire match scene orchestrator `src/scenes/match/match.gd` to match controller domain events.
  - Enable complete two-player local hot-seat match playable from start to victory and restart.
  - Delivered the canonical `0.1.0` Windows playtest candidate and resolved the three I00 build observations.
- **Status**: Reviewed and approved; remote CI verified ([Run #49083118784](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49083118784)). Product Owner successfully playtested the standalone executable and accepted initial art, illustrations, board readability, construction, turns, production, victory/restart, and the full gameplay loop. Two functional issues identified: fullscreen startup and quit controls.

### I01-VAL01: Final Playtest Corrections and Iteration Validation
- **Scope**:
  - Configure production application to start in fullscreen mode by default (`display/window/size/mode=3`), eliminating taskbar obstruction and restoring bottom-edge camera scrolling.
  - Implement French `Quitter le jeu` button in ConstructionPanel secondary action area and VictoryModal overlay, cleanly terminating the application via `get_tree().quit()` with testable `quit_handler` injection.
  - Enrich Gameplay First development principles in `WORKFLOW.md` and `docs/decisions.md` (D015).
  - Add regression and unit tests in `tests/test_project_settings.gd` and `tests/test_match_screen.gd`.
  - Run full unified automated validation suite (`tools/validation/validate.ps1 -RequireAll`).
  - Rebuild and verify canonical standalone Windows executable (`build/windows/Triumvirat.exe`) via `tools/build/build_windows.ps1`.
- **Status**: Reviewed and approved; remote CI verified ([Run #49086279378](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49086279378)). Product Owner hands-on playtest approved: fullscreen startup, vertical scrolling, quit actions, and overall gameplay accepted.

### I01-REL01: Iteration Closure and Repository Versioning
- **Scope**:
  - Formally close Iteration `I01` and establish release version `0.1.0` as the first playable prototype milestone.
  - Record Product Owner acceptance across all acceptance criteria and document playtest feedback.
  - Establish lightweight Git versioning conventions (Semantic Versioning, annotated tags, `develop`/`master` branch flow).
  - Prepare annotated tags: historical foundation tag `v0.0.1-pre` (`a1cf711827fafe4048a141f5766d773659ac25a4`) and playable prototype tag `v0.1.0` (validated I01 release commit).
  - Prepare GitHub repository metadata (description, 12 recommended topics).
  - Enhance `README.md` with dynamic badges, gameplay guide, vision decoupling, and build/run instructions.
  - Consolidate D022 operational rebuild convention in canonical documentation.
  - Prepare draft GitHub Release notes for `v0.1.0 — First Playable Prototype` (Pre-release).
  - Execute clean standalone build and verify build provenance.
  - Formulate structured release checklist and await Product Owner authorization for remote branch synchronization and tagging.
- **Status**: Implemented and validated; release operations prepared.
