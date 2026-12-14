# Iteration I04 — Technical Specification: Economy & Target Turn Lifecycle

## 1. Architectural Overview & Component Structure

Iteration I04 extends the decoupled domain and presentation architecture established in I00–I03, introducing data-driven construction costs, conditional and periodic production models, deterministic resolution sequencing, and animated presentation.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              MatchController                                │
│  - Phase tracking: DRAW -> ACTIONS -> RESOLUTION                            │
│  - Uniform random draw generation (without anti-blocking override, D099)    │
│  - Direct reserve placement with atomic cost deduction & allowance decrement│
│  - Shared Authoritative Production Calculation (Forecasting & Resolution)   │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                  ┌────────────────────┴────────────────────┐
                  ▼                                         ▼
┌───────────────────────────────────┐     ┌───────────────────────────────────┐
│           BoardState              │     │            PlayerState            │
│  - 12x12 Grid of TileInstances    │     │  - Treasury (gold)                │
│  - Symmetrical starting Houses    │     │  - Placement allowance            │
│  - Placement sequence numbering   │     │  - Personal reserve (6 slots)     │
│  - Neighbor connectivity queries  │     │  - Reserve revision token         │
└───────────────────────────────────┘     └───────────────────────────────────┘
                  │                                         │
                  └────────────────────┬────────────────────┘
                                       │ State snapshots & events
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                               MatchScreen                                   │
│  - Viewport coordination & modal input gating                               │
│  - Resolution presentation playback orchestration                           │
│  - Stale command & double-click protection                                  │
└──────────┬───────────────────────────┬───────────────────────────┬──────────┘
           ▼                           ▼                           ▼
┌─────────────────────┐     ┌─────────────────────┐     ┌─────────────────────┐
│    AcquisitionModal │     │      BoardView      │     │  ConstructionPanel  │
│  - Draw terminology │     │  - Desaturation     │     │  - Unaffordable     │
│  - Cost & red alert │     │  - Cycle pips       │     │    consultation     │
│  - Compatibility    │     │  - Floating pops    │     │  - Board inspection │
│  - Free action      │     │  - Board inspection │     │  - End-turn action  │
└─────────────────────┘     └─────────────────────┘     └─────────────────────┘
```

---

## 2. Domain Models & Tile Metadata

### 2.1 TileDefinition Extensions (`src/data/tile_definition.gd`)
Tile definitions are enhanced with minimal data properties for economics, conditional triggers, and periodic schedules:

```gdscript
# Placement Economics (D077)
@export var placement_cost: int = 0  # 0 for basic tiles, 4 for Trading Post, 8 for Bank

# Base / Ordinary Production (D078)
@export var base_gold_production: int = 0  # 1 for House, 3 for Trading Post, 0 for Bank/Roads

# Conditional Connectivity Production (D088, D089, D090)
enum OwnershipMode { ANY = 0, OWN = 1, OPPONENT = 2 }
@export var requires_road_connection: bool = false
@export var road_connection_edge: int = Direction.SOUTH
@export var road_connection_ownership: int = OwnershipMode.ANY

# Periodic Production & Interest (D079, D080)
@export var is_periodic: bool = false
@export var periodic_cycle_turns: int = 0  # 3 for Bank
@export var periodic_interest_rate_percent: int = 0  # 5 for Bank
```

### 2.2 TileInstance Extensions (`src/core/tile_instance.gd`)
Each placed tile tracks its spatial coordinates, ownership, placement turn, chronological placement order, and periodic cycle state:

```gdscript
var grid_coords: Vector2i
var definition_id: StringName
var owner_id: int
var placement_turn: int = 0
var placement_sequence: int = 0  # Monotonically increasing sequence number per match
var periodic_cycle_progress: int = 0  # 0..N turns; 0 upon placement, first owner resolution advances it to 1
```

### 2.3 TurnPhase Enumeration (`src/core/match_controller.gd`)
Replaces binary acquisition/actions tracking with the canonical 3-phase lifecycle:

```gdscript
enum TurnPhase {
    DRAW = 0,        # Free drafting, replacement, or skip
    ACTIONS = 1,     # Placement, inspection, reserve consultation
    RESOLUTION = 2,  # Read-only animated end-of-turn production & victory check
}
```

---

## 3. Authoritative Production Engine

### 3.1 Shared Production Calculation Engine
A single authoritative, deterministic pure function evaluates production for both **read-only forecasting** and **actual end-of-turn resolution**:

```gdscript
class ProductionResolutionResult:
    var initial_treasury: int
    var gain_records: Array[Dictionary] = [] # [{ "coords": Vector2i, "gain": int, "is_interest": bool, "sequence": int }]
    var final_treasury: int
    var total_gain: int
    var updated_cycle_progress: Dictionary = {} # Vector2i -> int
    var is_victory: bool
```

### 3.2 Evaluation Sequence ([D093](../../decisions.md#d093-chronological-resolution-by-category))

```gdscript
func calculate_turn_production(player_id: int, current_treasury: int, is_forecast: bool) -> ProductionResolutionResult:
    var result := ProductionResolutionResult.new()
    result.initial_treasury = current_treasury
    var running_treasury: int = current_treasury
    var total_gain: int = 0

    # Collect and sort player tile instances chronologically by placement_sequence
    var player_tiles: Array[TileInstance] = _board.get_player_tiles(player_id)
    player_tiles.sort_custom(func(a: TileInstance, b: TileInstance) -> bool:
        return a.placement_sequence < b.placement_sequence
    )

    # Step 1: Ordinary Fixed and Conditional Production (D080, D093)
    for tile in player_tiles:
        var def: TileDefinition = _catalog.get_definition(tile.definition_id)
        if def.base_gold_production > 0:
            var produces: bool = true
            if def.requires_road_connection:
                produces = _is_road_connected(tile, def.road_connection_edge, def.road_connection_ownership)

            if produces:
                var gain: int = def.base_gold_production
                running_treasury += gain
                total_gain += gain
                result.gain_records.append({
                    "coords": tile.grid_coords,
                    "gain": gain,
                    "is_interest": false,
                    "sequence": tile.placement_sequence
                })

    # Step 2: Periodic Interest Production (Oldest to Newest, Compounding) (D079, D080, D081, D082)
    for tile in player_tiles:
        var def: TileDefinition = _catalog.get_definition(tile.definition_id)
        if def.is_periodic:
            var progress: int = tile.periodic_cycle_progress + 1 # First owner resolution advances 0 -> 1

            if progress >= def.periodic_cycle_turns:
                # Due turn: calculate integer half-up interest on running treasury (D082)
                var interest_gain: int = int((running_treasury * def.periodic_interest_rate_percent + 50) / 100)
                running_treasury += interest_gain
                total_gain += interest_gain
                result.gain_records.append({
                    "coords": tile.grid_coords,
                    "gain": interest_gain,
                    "is_interest": true,
                    "sequence": tile.placement_sequence
                })
                result.updated_cycle_progress[tile.grid_coords] = 0 # Both actual and forecast project reset to 0
            else:
                result.updated_cycle_progress[tile.grid_coords] = progress

    result.final_treasury = running_treasury
    result.total_gain = total_gain
    result.is_victory = running_treasury >= _victory_gold_threshold
    return result
```

### 3.3 Road Connection Validation ([D089](../../decisions.md#d089-definition-specific-production-conditions), [D090](../../decisions.md#d090-configurable-neighbor-ownership))
```gdscript
func _is_road_connected(tile: TileInstance, edge_dir: int, ownership: int) -> bool:
    edge_dir = posmod(edge_dir + tile.orientation, 4)
    var neighbor_coords: Vector2i = tile.grid_coords + TileDefinition.get_direction_offset(edge_dir)
    if not _board.has_tile(neighbor_coords):
        return false
    var neighbor: TileInstance = _board.get_tile(neighbor_coords)

    # Ownership filtering
    if ownership == TileDefinition.OwnershipMode.OWN and neighbor.owner_id != tile.owner_id:
        return false
    if ownership == TileDefinition.OwnershipMode.OPPONENT and neighbor.owner_id == tile.owner_id:
        return false

    # Contacting edge matching
    var neighbor_def: TileDefinition = _catalog.get_definition(neighbor.definition_id)
    var opposite_edge_dir: int = TileDefinition.get_opposite_direction(edge_dir)
    return neighbor_def.get_edge(opposite_edge_dir, neighbor.orientation) == TileDefinition.EDGE_ROAD
```

---

### 3.4 Placement Orientation and Snapshots ([D102–D107](../../decisions.md#d102-selective-pre-placement-rotation))

`TileDefinition.texture_path` represents orientation 0. Additional clockwise quarter-turns map to distinct prebuilt textures in `orientation_textures`. Effective cardinal directions look up the canonical edge at `posmod(direction - orientation, 4)`. Placement APIs default to orientation 0 and validate the requested orientation and each occupied neighbor's stored orientation. The existing atomic placement transaction records orientation alongside the sequence and initial cycle progress. Draw compatibility searches the legal orientations using geometry only.

`BoardView` tracks orientation in its temporary reserve selection and caches textures per definition and orientation. `MatchController.get_tile()` and `get_player_tiles()` return detached instance copies. The board resets camera on a changed match generation, which increments on initialization or restart.

## 4. Presentation & Interaction Architecture

### 4.1 Resolution Phase Orchestration (`src/scenes/match/match.gd`)
1. Player clicks « `Terminer le tour` ».
2. `MatchScreen` triggers `_match.begin_turn_resolution()`.
3. Domain executes `calculate_turn_production(active_player, treasury, false)`:
   - Updates player gold and periodic counters atomically.
   - Transitions `turn_phase` to `RESOLUTION`.
   - Returns `ProductionResolutionResult`.
4. `MatchScreen` receives result:
   - Disables « `Terminer le tour` ».
   - Disables reserve interaction and board placement commands.
   - Keeps camera movement and tile inspection enabled ([D094](../../decisions.md#d094-read-only-interaction-during-resolution)).
   - Invokes `_board.play_resolution_sequence(result.gain_records)`:
     - For each gain record: triggers floating text pop `+X` rising 32px over 0.5s and fading out.
     - Progressively tweens HUD treasury from `initial_treasury` to `final_treasury`.
5. Upon animation sequence completion:
   - Both victory and normal turn advancement are finalized through the authoritative `complete_turn_resolution(turn_id)` domain contract:
     - If `result.is_victory`: `complete_turn_resolution()` sets state to `MATCH_OVER`, preserves winner, and presentation opens `VictoryModal`.
     - If not victory: `complete_turn_resolution()` advances to the next player, resets placement allowance, and enters the next player's `DRAW` phase.

### 4.2 Resource Pops & Fade Out (`src/scenes/match/board_view.gd`)
- Reusable floating label spawned in canvas layer space above `tile.grid_coords`:
  - Positive gains (production): Green text `#c4de9f` (e.g. `+1`, `+3`, `+5`).
  - Negative costs (spending): Red/amber text `#ffb59c` (e.g. `-4`, `-8`).
  - Tween: Moves upward $\Delta y = -36\text{px}$, moduler fade $\alpha \to 0$ over $0.55\text{s}$, freed on completion.

### 4.3 Board Visualization States
- **Desaturation**: Placed Trading Posts without a valid road connection render desaturated via actual shader desaturation (grayscale luminance conversion, not merely darkening RGB values), while player ownership markers remain vibrant `#4d88ff` / `#ff4d4d`.
- **Periodic Square Indicators**:
  - Banks render three 8 × 8 square pips on tile bottom-right:
  - Outline: `#2b241e`, Filled: `#b7ed83` (completed cycle step) or `#3b322a` (empty step).

### 4.4 Draw Card Solvency & Affordability ([D065](../../decisions.md#d065-draw-card-compatibility-indicator), [D098](../../decisions.md#d098-draw-card-affordability-feedback))
- Geometric draw compatibility remains strictly independent of solvency or player treasury.
- Unaffordable cards display cost in red text only; no additional insufficient-funds notice or modal is added to draw cards.

### 4.5 HUD Extensions (`src/scenes/match/match_hud.gd`)
- Treasury label formats predicted revenue: `42 / 100 (+9)`.
- Progress bar:
  - Primary fill: Current gold (solid `#d9cbaa`).
  - Predicted ghost extension: Forecast gold (semi-transparent green `#c4de9f` with pattern/accent).

### 4.5 Sidebar Inspection Integration (`src/scenes/match/construction_panel.gd`)
- When not in active placement mode, left-clicking an occupied board cell invokes `inspect_board_tile(coords)`.
- The panel card below the reserve grid switches from empty-selection state to board inspection state:
  - Displays tile name, portrait, and owner.
  - Displays operational status: `Actif` / `Inactif (non raccordé)`.
  - Displays periodic cycle status: `Cycle : 2 / 3 tours`.
- Selecting any reserve slot immediately cancels board inspection and returns to reserve mode.
