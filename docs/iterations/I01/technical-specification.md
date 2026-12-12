# Iteration I01 — Technical Specification: First Playable Prototype

## 1. Architectural Principles

In accordance with [D008](../../decisions.md#d008-engine-and-language) (Godot 4.x & Typed GDScript), [D009](../../decisions.md#d009-pure-2d-rendering) (Pure 2D), and [D015](../../decisions.md#d015-gameplay-first-principle) (Gameplay First), the technical architecture for `I01` enforces a clean decoupling between **gameplay domain logic** and **presentation / rendering**:

1. **Decoupled Domain Engine**: Gameplay rules, board topology, adjacency calculations, turn management, resource accumulation, and victory evaluation are implemented as pure, headless-compatible GDScript classes (extending `RefCounted`). They maintain zero dependencies on `Node`, `CanvasItem`, or rendering APIs.
2. **Deterministic Testability**: Domain logic is fully covered by automated headless unit tests (`tests/test_runner.gd`), guaranteeing deterministic execution in CLI and CI without requiring a display server or window manager.
3. **Reactive Presentation**: Visual components (board rendering, camera, HUD, construction panels) observe or query authoritative gameplay state rather than maintaining independent or conflicting gameplay variables.
4. **Lightweight Data-Driven Content**: Tile properties (name, art reference, production, cost) are expressed as declarative data structures (`Resource` or simple definitions) rather than hardcoded logic branches.

---

## 2. Component Architecture

```
+---------------------------------------------------------------------------------+
|                               PRESENTATION LAYER                                |
|  (Node2D, Control, Camera2D, CanvasLayer)                                       |
|                                                                                 |
|   +-------------------+  +-------------------+  +----------------------------+  |
|   |     MatchHUD      |  |     BoardView     |  |     ConstructionPanel      |  |
|   | (Gold, Turn, Win) |  | (Grid, Placement) |  |   (Select House, End Turn) |  |
|   +---------▲---------+  +---------▲---------+  +-------------▲--------------+  |
|             │                      │                          │                 |
+-------------┼──────────────────────┼──────────────────────────┼-----------------+
              │                      │                          │
              │                      │ (Commands & Queries)     │
+-------------┼──────────────────────┼──────────────────────────┼-----------------+
|             ▼                      ▼                          ▼                 |
|                                                                                 |
|                               MATCH CONTROLLER                                  |
|         (Coordinates turns, executes placements, checks victory, restarts)      |
|                                    │                                            |
|                 +------------------+-------------------+                        |
|                 ▼                                      ▼                        |
|        +-----------------+                           +-------------------+      |
|        |   BoardState    |                           |    PlayerState    |      |
|        | (12x12 Grid,    |                           | (Gold, Allowance, |      |
|        |  TileInstances) |                           |  Turn status)     |      |
|        +--------▲--------+                           +-------------------+      |
|                 │                                                               |
|                 ▼                                                               |
|        +-----------------+                           +-------------------+      |
|        | Placement rules |                           | ProductionService |      |
|        | (Orthogonal     |                           | (Calculate gold   |      |
|        |  Adjacency)     |                           |  at turn start)   |      |
|        +-----------------+                           +-------------------+      |
|                                                                                 |
|                        GAMEPLAY DOMAIN ENGINE (RefCounted)                      |
+---------------------------------------------------------------------------------+
```

### 2.1 Match Configuration (`MatchConfig`)
Provides configurable settings with I01 defaults:
- `board_width: int = 12` and `board_height: int = 12`
- `victory_gold_threshold: int = 20`
- `max_placements_per_turn: int = 1`
- `starting_gold: int = 0`

Width must be at least 2, height at least 1, and both must fit in `Vector2i`. Starting gold must be nonnegative and the threshold and placement limit must be positive. `MatchController` captures a copy before initialization and reuses it on restart. Starting positions follow the dimension-based center row convention in the functional specification.

### 2.2 Tile Definition (`TileDefinition`)
Declarative data model extending `Resource` (stored in `src/data/tiles/`):
- `id: StringName`: Unique identifier (e.g. `&"house"`).
- `display_name: String`: Localized name (e.g. `"Maison"`).
- `texture_path: String`: Resource path to illustration (`"res://assets/tiles/house.png"`).
- `base_gold_production: int`: Gold yield per turn (`1`).
- `placement_cost: int`: Gold cost to construct (`0`).

`TileCatalog.get_definition(id)` resolves the sole catalog entry, `house`, from `src/data/tiles/house.tres`. Unknown identifiers return `null`. The illustration path is a string for later use by presentation.

### 2.3 Tile Instance (`TileInstance`)
Represents a physical building placed on the board:
- `definition_id: StringName`: References the shared `TileDefinition`.
- `owner_id: int`: `1` (Player 1) or `2` (Player 2).
- `grid_coords: Vector2i`: Integer board cell `(x, y)`.

> **Constraint**: `TileDefinition` is static and shared; ownership and spatial coordinates belong strictly to `TileInstance`.

### 2.4 Board State (`BoardState`)
Encapsulates 2D grid topology and spatial queries:
- Stores occupied cells in a coordinate dictionary `Dictionary[Vector2i, TileInstance]`.
- Methods:
  - `get_size() -> Vector2i`
  - `is_within_bounds(coords: Vector2i) -> bool`
  - `is_cell_occupied(coords: Vector2i) -> bool`
  - `get_tile(coords: Vector2i) -> TileInstance`
  - `place_tile(tile: TileInstance) -> bool`
  - `get_orthogonal_neighbors(coords: Vector2i) -> Array[Vector2i]`: Returns `[(x+1, y), (x-1, y), (x, y+1), (x, y-1)]` filtered to cells inside the board. An out-of-bounds origin returns an empty list.
  - `get_player_tiles(player_id: int) -> Array[TileInstance]`

### 2.5 Placement Validator (`PlacementValidator`)
Pure domain rule validator:
- `can_place(board: BoardState, player: PlayerState, coords: Vector2i) -> bool`
- Invariant checks:
  1. `board.is_within_bounds(coords)` is `true`.
  2. `board.is_cell_occupied(coords)` is `false`.
  3. `player.placement_allowance > 0`.
  4. At least one neighbor in `board.get_orthogonal_neighbors(coords)` contains a tile where `tile.owner_id == player.id`.

### 2.6 Player State (`PlayerState`)
Tracks per-player match state:
- `id: int` (`1` or `2`)
- `display_name: String` (`"Joueur 1"` / `"Joueur 2"`)
- `color: Color` (`Blue` / `Red`)
- `gold: int` (initialized to `0`)
- `placement_allowance: int` (initialized to `1` at start of turn)

### 2.7 Production Service (`ProductionService`)
Pure calculation service:
- `calculate_turn_production(board: BoardState, player_id: int, catalog: TileCatalog) -> int`:
  Queries all tiles owned by `player_id` and sums their catalog production. The controller supplies a board whose tiles all resolve in the catalog.
- Kept separate from UI rendering and controller state to facilitate future building synergies ([Section 4](#4-future-extensibility-seams)).

### 2.8 Match Controller (`MatchController`)
The `RefCounted` controller owns occupancy, player balances, turn identity, rounds and the winner. Its states are `UNINITIALIZED`, `PLAYER_TURN` and `MATCH_OVER`. Production and the victory check complete synchronously at the start of the turn.

| Public interface | Behavior |
| :--- | :--- |
| `initialize_match(config) -> bool` | Validates and starts a fresh controller once. |
| `can_place_tile(player_id, expected_turn_id, coords, definition_id) -> bool` | Checks eligibility for the placement command and future previews. |
| `try_place_tile(player_id, expected_turn_id, coords, definition_id) -> bool` | Places one House and consumes one allowance on success. |
| `end_turn(expected_turn_id) -> bool` | Passes the turn, runs production once and checks victory. |
| `restart_match() -> bool` | Resets a started controller using the captured settings and assigns a fresh turn ID. |
| `get_state()`, `get_active_player_id()`, `get_round_number()`, `get_turn_id()`, `get_winner_id()` | Lifecycle queries. Player ID `0` denotes absence. The terminal state retains the last active player. |
| `get_board_size()`, `get_tile(coords)`, `get_player_tiles(id)` | Board observations with coordinates and ownership. Empty cells return `null`. |
| `get_player(id)`, `get_tile_definition(id)`, `get_victory_gold_threshold()` | Player and tile definition snapshots, plus the configured victory target. |

Capture the current turn ID when forming a command. Each accepted turn transition, including restart, advances it to invalidate commands formed earlier. The `state_changed` signal fires once after each successful command, with the full committed state available to query. Synchronous signal callbacks cannot issue commands. Evaluate placement eligibility after notification returns, for example from deferred UI refresh or normal pointer input.

---

## 3. Presentation & User Interface Architecture

### 3.1 Board Rendering (`BoardView`)
Extends `Node2D`:
- Renders empty ground cells using `assets/tiles/ground.png` at integer pixel positions:
  $$\text{Pixel Position} = \text{Vector2}(\text{coords.x} \times 128, \text{coords.y} \times 128)$$
- Reconciles tile sprites against committed board state on `state_changed`.
- Overlays an independent ownership indicator (colored border, flag, or banner) above the tile sprite without modifying the source asset.
- Converts mouse screen coordinates to board grid coordinates via `Vector2i(floor(pos.x / 128), floor(pos.y / 128))`.

### 3.2 Placement Preview & Feedback
- When the player selects the House:
  - Highlights all valid placement cells on the board (e.g. subtle green translucent overlay).
  - Displays a semi-transparent cursor preview (50% alpha) snapped to the hovered grid cell.
  - Updates cursor tint/border (Green for valid, Red for invalid).
- Left-click triggers `try_place_tile(player_id, expected_turn_id, hovered_coords, &"house")`.
- Right-click / Escape cancels preview mode.

### 3.3 Camera & Edge Scrolling (`CameraController`)
Extends `Camera2D`:
- Monitored in `_process(delta)`:
  - If mouse cursor position is within $30\text{px}$ of the viewport boundary, applies directional velocity ($600\text{px/s}$).
  - Strictly clamps camera position to keep the entire board content bounded within view limits:
    $$\text{pos.x} \in [\text{min\_x}, \text{max\_x}], \quad \text{pos.y} \in [\text{min\_y}, \text{max\_y}]$$
  - If an axis has smaller board dimensions than the available viewport, scrolling on that axis is centered and disabled.

### 3.4 Main Interface (`MatchHud` & `ConstructionPanel`)
Extends `Control` (anchored under fixed `CanvasLayer`):
- `MatchHud`: Displays round counter, Player 1 gold progress (`X / 20`), Player 2 gold progress (`Y / 20`), and active player highlight banner.
- `ConstructionPanel`: Displays building portrait, name (`Maison`), production stat (`+1 Or / tour`), `Construire` toggle button, and `Terminer le tour` button.
- `VictoryModal`: Full HD pop-up overlay appearing when `state_changed` publishes `MATCH_OVER`, featuring victory message, winner color theme, and `Recommencer` action button.

---

## 4. Future Extensibility Seams

To accommodate future requirements identified by the Product Owner without introducing speculative architecture today:

1. **Separation of Definition vs. Instance**: By separating static `TileDefinition` from spatial `TileInstance`, future building varieties (Churches, Castles) can be added through `.tres` definitions and explicit catalog entries.
2. **Dedicated Production Calculation**: Isolating resource generation in `ProductionService` ensures future adjacency bonuses (e.g. *Market doubles adjacent Houses*) can be inserted into the calculation without altering the board or tile instance classes.
3. **Pure Coordinate Neighbor Queries**: Neighborhood checks are performed mathematically on `Vector2i` coordinates, allowing future 4-edge compatibility checks (`I02`) to inspect neighbor properties without changing rendering code.
4. **Independent Construction Selection**: The UI tracks `selected_building_id: StringName`, allowing the construction panel to support multiple building cards in future iterations without rewriting the placement pipeline.

---

## 5. Repository File Organization

The match scenes and PNG assets shown below belong to later I01 tasks.

```
.
├── assets/
│   └── tiles/
│       ├── ground.png            # 128x128 PNG RGBA (Empty terrain)
│       └── house.png             # 128x128 PNG RGBA (House building)
├── src/
│   ├── core/
│   │   ├── board_state.gd        # 2D grid storage & adjacency queries
│   │   ├── match_config.gd       # Match settings & constants
│   │   ├── match_controller.gd   # Match state machine & coordination
│   │   ├── placement_validator.gd# Placement eligibility logic
│   │   ├── player_state.gd       # Player balance & allowance
│   │   ├── production_service.gd # Gold production calculator
│   │   └── tile_instance.gd      # Placed tile data instance
│   ├── data/
│   │   ├── tile_catalog.gd       # House definition lookup
│   │   ├── tile_definition.gd    # TileDefinition resource script
│   │   └── tiles/
│   │       └── house.tres        # House resource instance
│   └── scenes/
│       ├── main/
│       │   ├── main.tscn         # Root entry point
│       │   └── main.gd           # Existing startup script
│       └── match/
│           ├── board_view.gd     # 2D tile rendering & cell picking
│           ├── camera_controller.gd # Edge scrolling & bounds clamping
│           ├── construction_panel.gd # Building selection & turn control
│           ├── match.gd          # Scene orchestrator
│           ├── match.tscn        # Match scene with Viewport & HUD
│           ├── match_hud.gd      # Top status HUD
│           └── victory_modal.gd  # Victory overlay & restart
└── tests/
    ├── test_case.gd              # Base test case class
    ├── test_runner.gd            # Headless SceneTree runner
    ├── test_project_settings.gd  # Project configuration tests
    ├── test_main_scene.gd        # Main scene smoke test
    ├── test_board_state.gd       # Board topology & neighbor tests
    ├── test_placement_rules.gd   # Adjacency & validity unit tests
    ├── test_production.gd        # Production calculation tests
    └── test_match_controller.gd  # Full match lifecycle unit tests
```

---

## 6. Deferred Technical Review Observations from I00

The following three maintenance observations identified during the `I00` technical review must be addressed when `tools/build/build_windows.ps1` is next updated (no later than `I01-VAL01`):

1. **Build Provenance Fallbacks**: Refine the fallback logic in `tools/build/build_windows.ps1` to ensure non-I00 iterations cleanly derive defaults when external metadata files are empty or uncommitted.
2. **PowerShell Backup Recovery Expression Grouping**: Ensure parentheses and expression grouping around rollback conditions in `tools/build/build_windows.ps1` strictly prevent accidental null-comparison evaluations.
3. **Rollback Restoration Verification**: Enhance the catch block during build promotion to explicitly verify via `Test-Path` that both the previous `.exe` and `build-info.json` have been restored to disk prior to exiting with failure.

> **Instruction**: These observations will be implemented in `I01-VAL01` when the build pipeline is engaged; no build script modifications are performed during `I01-P01`.
