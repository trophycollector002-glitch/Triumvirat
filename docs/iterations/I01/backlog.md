# Iteration I01 — Backlog: First Playable Prototype

This backlog tracks the foundational gameplay tasks required to deliver the first playable prototype of **Triumvirat** (`v0.1.0`).

---

## Tasks Overview

| Identifier | Description | Status | Reference |
| :--- | :--- | :--- | :--- |
| **`I01-P01`** | Functional and technical specifications | **Implemented (Pending Review)** | [prompts/I01-P01.md](prompts/I01-P01.md) |
| **`I01-P02`** | Minimal gameplay engine | Planned | [prompts/I01-P02.md](prompts/I01-P02.md) |
| **`I01-P03`** | Initial graphical assets | Planned | [prompts/I01-P03.md](prompts/I01-P03.md) |
| **`I01-P04`** | Interactive board and camera | Planned | [prompts/I01-P04.md](prompts/I01-P04.md) |
| **`I01-P05`** | Gameplay interface and complete match | Planned | [prompts/I01-P05.md](prompts/I01-P05.md) |
| **`I01-VAL01`** | End-to-end validation and playtest delivery | Planned | [prompts/I01-VAL01.md](prompts/I01-VAL01.md) |

---

## Task Details

### I01-P01: Functional and Technical Specifications
- **Scope**:
  - Consolidate approved decisions `D023` through `D032` in `docs/decisions.md`.
  - Formally record the approval and closure of Iteration `I00`.
  - Author iteration scope (`docs/iterations/I01/scope.md`), functional specification (`docs/iterations/I01/functional-specification.md`), and technical specification (`docs/iterations/I01/technical-specification.md`).
  - Define measurable acceptance criteria (`docs/iterations/I01/acceptance.md`) and task backlog (`docs/iterations/I01/backlog.md`).
  - Record deferred technical review observations from `I00` for resolution in `I01-VAL01`.
- **Status**: Implemented (Documentation-only task; pending repository review).

### I01-P02: Minimal Gameplay Engine
- **Scope**:
  - Implement core domain models in `src/core/`: `match_config.gd`, `board_state.gd`, `player_state.gd`, `tile_instance.gd`, `placement_validator.gd`, `production_service.gd`, `match_controller.gd`.
  - Implement declarative tile definition in `src/data/tile_definition.gd` and create `house.tres`.
  - Implement contiguous orthogonal placement validation rules, turn state machine, start-of-turn gold production, victory detection ($\ge 20$ gold), and match reset logic.
  - Implement comprehensive headless unit test suites in `tests/`: `test_board_state.gd`, `test_placement_rules.gd`, `test_production.gd`, `test_match_controller.gd`.
- **Status**: Planned (Next task).

### I01-P03: Initial Graphical Assets
- **Scope**:
  - Generate or source the minimal coherent medieval pixel-art tile assets: empty ground tile (`assets/tiles/ground.png`) and House tile (`assets/tiles/house.png`) at 128 × 128 PNG RGBA.
  - Validate assets using `tools/assets/validate_assets.py --profile tile`.
  - Create visual composition test scene to verify pixel-art cohesion and scale.
- **Status**: Planned.

### I01-P04: Interactive Board and Camera
- **Scope**:
  - Implement 2D board grid rendering in `src/scenes/match/board_view.gd` using 128 × 128 tile positioning.
  - Render independent player ownership visual indicators (Blue vs. Red).
  - Implement bounded camera edge-scrolling in `src/scenes/match/camera_controller.gd` with boundary clamping and edge margin triggers.
  - Implement mouse coordinate picking, valid placement cell highlighting, semi-transparent preview, and valid/invalid visual feedback.
- **Status**: Planned.

### I01-P05: Gameplay Interface and Complete Match
- **Scope**:
  - Implement Full HD HUD in `src/scenes/match/match_hud.gd`: round/turn counter, player gold balances, victory progression (`X / 20`), active player indicator.
  - Implement construction and action panel in `src/scenes/match/construction_panel.gd`: House card, cost, production stat, `Construire` toggle, and `Terminer le tour` button.
  - Implement victory screen and restart action in `src/scenes/match/victory_modal.gd`.
  - Wire match scene orchestrator `src/scenes/match/match.gd` to match controller domain events.
  - Enable complete two-player local hot-seat match playable from start to victory and restart.
- **Status**: Planned.

### I01-VAL01: End-to-End Validation and Playtest Delivery
- **Scope**:
  - Run full unified automated validation suite (`tools/validation/validate.ps1 -RequireAll`).
  - Resolve deferred `I00` review observations in `tools/build/build_windows.ps1` (provenance fallbacks, PowerShell grouping, rollback verification).
  - Export and smoke-test standalone Windows executable at `build/windows/Triumvirat.exe` (`v0.1.0`).
  - Verify build provenance manifest (`build/windows/build-info.json`).
  - Deliver candidate `v0.1.0` executable for Product Owner playtest and milestone review.
- **Status**: Planned.
