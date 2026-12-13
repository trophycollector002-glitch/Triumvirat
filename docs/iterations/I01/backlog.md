# Iteration I01 — Backlog: First Playable Prototype

This backlog tracks the foundational gameplay tasks required to deliver the first playable prototype of **Triumvirat** (`v0.1.0`).

---

## Tasks Overview

| Identifier | Description | Status | Reference |
| :--- | :--- | :--- | :--- |
| **`I01-P01`** | Functional and technical specifications | **Reviewed** | [prompts/I01-P01.md](prompts/I01-P01.md) |
| **`I01-P02`** | Minimal gameplay engine | **Reviewed & CI Verified** | [prompts/I01-P02.md](prompts/I01-P02.md) |
| **`I01-P03`** | Initial graphical assets | **Technically Reviewed (Artistic Approval Pending)** | [prompts/I01-P03.md](prompts/I01-P03.md) |
| **`I01-P04`** | Interactive board and camera | **Technically Reviewed & CI Verified** | [prompts/I01-P04.md](prompts/I01-P04.md) |
| **`I01-P05`** | Gameplay interface and complete match | **Implemented** | [prompts/I01-P05.md](prompts/I01-P05.md) |
| **`I01-VAL01`** | End-to-end validation and playtest delivery | Planned | — |

---

## Task Details

### I01-P01: Functional and Technical Specifications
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
- **Status**: Technical repository review and [remote CI #49029219140](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49029219140) passed. Product Owner artistic approval is pending. Future asset tasks should assess pixel-grid consistency separately from size/mode normalization.

### I01-P04: Interactive Board and Camera
- **Scope**:
  - Implement 2D board grid rendering in `src/scenes/match/board_view.gd` using 128 × 128 tile positioning.
  - Render independent player ownership visual indicators (Blue vs. Red).
  - Implement bounded camera edge-scrolling in `src/scenes/match/camera_controller.gd` with boundary clamping and edge margin triggers.
  - Implement mouse coordinate picking, valid placement cell highlighting, semi-transparent preview, and valid/invalid visual feedback.
- **Status**: Technically reviewed. [Remote CI #49030734437](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49030734437) passed. Product Owner visual acceptance is pending.

### I01-P05: Gameplay Interface and Complete Match
- **Scope**:
  - Implement Full HD HUD in `src/scenes/match/match_hud.gd`: round/turn counter, player gold balances, victory progression (`X / 20`), active player indicator.
  - Implement construction and action panel in `src/scenes/match/construction_panel.gd`: House card, cost, production stat, `Construire` toggle, and `Terminer le tour` button.
  - Implement victory screen and restart action in `src/scenes/match/victory_modal.gd`.
  - Wire match scene orchestrator `src/scenes/match/match.gd` to match controller domain events.
  - Enable complete two-player local hot-seat match playable from start to victory and restart.
  - Delivered the canonical `0.1.0` Windows playtest candidate and resolved the three I00 build observations.
- **Status**: Implemented and verified locally, including play to victory and restart from the executable. Owner playtest pending.

### I01-VAL01: End-to-End Validation and Playtest Delivery
- **Scope**:
  - Run full unified automated validation suite (`tools/validation/validate.ps1 -RequireAll`).
  - Recheck the provenance, rollback and export filtering implemented in I01-P05.
  - Run the final end-to-end playtest on the standalone candidate and rebuild if fixes require it.
  - Verify build provenance manifest (`build/windows/build-info.json`).
  - Verify export excludes raw source artwork and review-only scenes where appropriate.
  - Deliver candidate `v0.1.0` executable for Product Owner playtest and milestone review.
- **Status**: Planned.
