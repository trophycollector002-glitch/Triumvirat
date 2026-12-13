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

### 3.1 Reusable Gameplay Viewport

Embed `src/scenes/match/board_viewport.tscn` in the gameplay area and call `BoardViewport.bind_match(controller)` after the node is ready. The `SubViewportContainer` clips a 2D `SubViewport` whose pixel dimensions follow the container at stretch shrink 1. Its children are `BoardView` and `CameraController`. The production scene places fixed controls above and to the right as siblings of the viewport, with a 112-logical-pixel HUD and a 380-logical-pixel sidebar.

`BoardView` draws the engine's configured grid in 128 × 128 cells. The ground and definition textures use nearest filtering and integer board-local tile origins. Numbered player markers and inset outlines use ownership metadata. Construction overlays have separate inset outlines and +/× markers. Match changes queue one deferred refresh that reads the latest turn and occupancy. The starting House's instance persists through turns and is replaced on restart, which also resets the camera.

### 3.2 BoardView Integration and Picking

Use `BoardViewport.get_board_view()` to access the placement interface.

| Public interface | Behavior |
| :--- | :--- |
| `can_select_building(id)` and `select_building(id)` | Check availability or begin selection, binding it to the player and current turn ID. |
| `cancel_construction()` and `is_constructing()` | Clear or query the current selection. The containing UI routes its `ui_cancel` action here. |
| `construction_selection_changed` and `placement_result(cell, accepted)` | Observe selection updates and valid-grid placement attempts. |
| `get_board_pixel_size()` and `pick_cell(viewport_position)` | Return logical dimensions or map a gameplay-viewport-local position to a cell. Positions outside the viewport or board return `NO_CELL`. |

Godot dispatches GUI mouse events in container-local coordinates after root-window scaling and layout. With stretch shrink 1 those coordinates are also gameplay viewport pixels. `BoardView` inverts the canvas transform via `make_canvas_position_local()`, rejects points outside the board, then floors the position divided by 128. Preview and click use this same conversion. The viewport dispatches left-click confirmation and right-click cancellation. All preview highlights consult `can_place_tile` and all placements go through `try_place_tile` with the captured turn. The production orchestrator filters the second press of a platform-recognized double-click before the End Turn button receives it.

### 3.3 Camera & Edge Scrolling

`CameraController` uses the top-left of the viewport as its camera origin. The configurable defaults are a 30-pixel edge margin and a 600-pixel/s speed in logical coordinates. A normalized direction times delta advances the camera; the resulting canvas offset is rounded to logical pixels while fractional motion is retained internally. Each movable axis is clamped from zero to board extent minus viewport extent. An axis that fits uses half that difference to center the board and does not contribute to movement. Bounds update when the viewport or board changes.

The viewport scrolls only during an active turn when the window is focused and the container is the hovered control. Initialization and restart show Player 1's area from the left side, vertically centered when possible. Normal turn transitions preserve the current camera position.

### 3.4 Production Match Interface

`src/scenes/main/main.tscn` embeds `src/scenes/match/match.tscn` at startup. The application is configured in `project.godot` to launch in borderless fullscreen (`display/window/size/mode=3` / `Window.MODE_FULLSCREEN`) at 1920 × 1080 logical resolution with `canvas_items` stretch and `keep` aspect ratio, ensuring the Windows taskbar does not obstruct the gameplay viewport or interfere with bottom-edge camera scrolling while preserving OS focus switching. Windowed mode remains available via the `--windowed` command-line switch for development and testing.

`MatchScreen` owns one `MatchController` and binds it to the existing board viewport. `state_changed` and construction-selection signals queue a coalesced deferred refresh. End Turn submits the turn ID displayed by the last refresh. Escape is handled by the containing match scene to cancel construction without quitting.

- `MatchHud` reads the round, active player, ownership colors and balances from the controller. Gold labels show the actual amounts while the bars cap at the configured target.
- `ConstructionPanel` displays the catalog entry's portrait, name, production and cost, and emits requests for selection and end turn. It reflects the board's construction selection and engine allowance. A secondary action area below `Terminer le tour` contains `Quitter le jeu`, which emits `quit_requested` to cleanly exit via the engine lifecycle without affecting turn or board state.
- `VictoryModal` captures pointer input with a full-screen overlay, gives focus to `Recommencer`, and displays the winner's color, actual gold and final round. It provides both `Recommencer` (restarting the match) and `Quitter le jeu` (emitting `quit_requested` for clean exit). The orchestrator delegates restart to the controller and handles quit requests via `get_tree().quit()` (with an injectable `quit_handler` for headless test isolation).
- `match_theme.tres` supplies shared colors, typography and button states. The development review scenes and the I00 technical demo are separate from the production entry point.

---

## 4. Future Extensibility Seams

To accommodate future requirements identified by the Product Owner without introducing speculative architecture today:

1. **Separation of Definition vs. Instance**: By separating static `TileDefinition` from spatial `TileInstance`, future building varieties (Churches, Castles) can be added through `.tres` definitions and explicit catalog entries.
2. **Dedicated Production Calculation**: Isolating resource generation in `ProductionService` ensures future adjacency bonuses (e.g. *Market doubles adjacent Houses*) can be inserted into the calculation without altering the board or tile instance classes.
3. **Pure Coordinate Neighbor Queries**: Neighborhood checks are performed mathematically on `Vector2i` coordinates, allowing future 4-edge compatibility checks (`I02`) to inspect neighbor properties without changing rendering code.
4. **Independent Construction Selection**: The UI tracks `selected_building_id: StringName`, allowing the construction panel to support multiple building cards in future iterations without rewriting the placement pipeline.

---

## 5. Repository File Organization

The production entry point is `src/scenes/main/main.tscn`. The scenes under `src/scenes/review/` are development tools.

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
│       │   └── main.tscn         # Root entry point
│       ├── review/
│       │   ├── board_review.gd   # Temporary interactive controls
│       │   ├── board_review.tscn # Standalone board review
│       │   └── technical_demo.tscn # Archived I00 technical demonstration
│       └── match/
│           ├── board_viewport.gd # Viewport hosting and mouse dispatch
│           ├── board_viewport.tscn # Reusable clipped gameplay area
│           ├── board_view.gd     # 2D tile rendering & cell picking
│           ├── camera_controller.gd # Edge scrolling & bounds clamping
│           ├── construction_panel.gd # Building selection & turn control
│           ├── match.gd          # Scene orchestrator
│           ├── match.tscn        # Match scene with Viewport & HUD
│           ├── match_hud.gd      # Top status HUD
│           ├── match_theme.tres  # Shared presentation styles
│           └── victory_modal.gd  # Victory overlay & restart
└── tests/
    ├── test_case.gd              # Base test case class
    ├── test_runner.gd            # Headless SceneTree runner
    ├── test_project_settings.gd  # Project configuration tests
    ├── test_main_scene.gd        # Main scene smoke test
    ├── test_match_screen.gd      # Production UI integration
    ├── test_board_presentation.gd # Camera, selection and viewport integration
    ├── test_board_state.gd       # Board topology & neighbor tests
    ├── test_placement_rules.gd   # Adjacency & validity unit tests
    ├── test_production.gd        # Production calculation tests
    └── test_match_controller.gd  # Full match lifecycle unit tests
```

---

## 6. Windows Build Review Corrections

I01-P05 addressed the deferred I00 observations in the canonical build pipeline. Version, iteration, task and Git provenance are validated before promotion. Backup and rollback use grouped path tests and verify restored files and their manifest against the original hashes. The `Windows Desktop` preset excludes raw art and review scenes while retaining runtime resources, including the House texture loaded by its definition. See the [build guide](../../technical/build-and-export.md).
