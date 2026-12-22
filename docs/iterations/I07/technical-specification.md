# I07 — Provinces & Regional Rewards: Technical Specification

## 1. Architecture Overview
Iteration I07 extends the decoupled architecture of Triumvirat by introducing:
- A declarative province definition and map partition layer (`ProvinceDefinition`, `ProvinceMap`).
- Pure domain evaluation of province control and activation (`ProvinceService`).
- Integration into the deterministic turn resolution and forecasting pipelines (`ProductionService`, `MatchController`).
- A presentation layer supporting dual visualization modes (`Campaign` vs `Province`), continuous territorial boundary rendering, segmented occupation bars, and province feedback (`BoardView`, `MatchHud`, `MatchScreen`).

```
┌────────────────────────────────────────────────────────┐
│                      Domain Layer                      │
│                                                        │
│   ProvinceDefinition ──► ProvinceMap ──► ProvinceState │
│          ▲                     ▲                       │
│          │                     │                       │
│   ProvinceService ◄──── BoardState ◄── MatchController │
│          │                                             │
│          ▼                                             │
│   ProductionService (Step 2: Provincial Yields)        │
└──────────────────────────┬─────────────────────────────┘
                           │
┌──────────────────────────▼─────────────────────────────┐
│                   Presentation Layer                   │
│                                                        │
│   BoardView (Continuous Boundaries & Province Shader)  │
│   SegmentedOccupationBar (Province View UI)            │
│   MatchHud (Mode Toggle 'V' & Forecast Display)        │
│   ProvinceActivationEffect (Luminous Wave Juice)       │
└────────────────────────────────────────────────────────┘
```

## 2. Domain Data Models
### 2.1 `ProvinceDefinition` (`src/data/province_definition.gd`)
A declarative `Resource` defining a single province:
- `id: StringName`: Unique immutable identifier (e.g. `&"west_haven"`).
- `name_key: StringName`: Translation key (e.g. `&"PROVINCE_WEST_HAVEN"`).
- `cells: Array[Vector2i]`: Complete list of grid coordinates belonging to this province.
- `cell_count: int`: Total number of cells (precomputed, `cells.size()`).
- `majority_threshold: int`: Required cell count for control: `(cell_count / 2) + 1`.
- `reward_gold: int`: Recurring gold production when active.
- `reward_military: int`: Recurring military production when active.
- `reward_faith: int`: Recurring faith production when active.
- `centroid: Vector2`: Geographic center in grid coordinates for HUD badges and pops.

### 2.2 `ProvinceMap` (`src/data/province_map.gd`)
A declarative collection resource representing the board's province partition:
- `map_id: StringName`: Identifier (e.g. `&"reference_12x12"`).
- `provinces: Array[ProvinceDefinition]`: Array of 12 definitions.
- `_cell_to_province: Dictionary`: Fast spatial lookup `Vector2i -> ProvinceDefinition`.
- `validate_partition(board_size: Vector2i) -> bool`:
  1. Asserts `provinces.size() == 12`.
  2. Asserts every cell in `Rect2i(0, 0, board_size.x, board_size.y)` is mapped to exactly one province.
  3. Asserts no overlapping cells between provinces.
  4. Asserts every province forms a single orthogonally connected component via BFS flood-fill.
  5. Total cell count equals `board_size.x * board_size.y` (144 for 12 × 12).

### 2.3 `ProvinceState` (`src/core/province_state.gd`)
A detached snapshot object representing the evaluated state of a province at a given moment:
- `province_id: StringName`
- `p1_cells: int`: Count of cells occupied by Player 1.
- `p2_cells: int`: Count of cells occupied by Player 2.
- `empty_cells: int`: `cell_count - (p1_cells + p2_cells)`.
- `controller_id: int`: `1`, `2`, or `0` (Neutral).
- `is_productive: bool`: `true` if `controller_id > 0` and `empty_cells == 0`.
- `lifecycle_state: LifecycleState`:
  - `NEUTRAL = 0`
  - `CONTROLLED_INACTIVE = 1`
  - `CONTROLLED_PRODUCTIVE = 2`
- `copy() -> ProvinceState`: Deep copy ensuring defensive immutability.

## 3. Evaluation & Resolution Services
### 3.1 `ProvinceService` (`src/core/province_service.gd`)
Pure static domain logic:
```gdscript
static func evaluate_province_states(board: BoardState, map: ProvinceMap) -> Dictionary[StringName, ProvinceState]:
    var states: Dictionary = {}
    for prov in map.provinces:
        var p1_count: int = 0
        var p2_count: int = 0
        for cell in prov.cells:
            var tile := board.get_tile(cell)
            if tile != null:
                if tile.owner_id == 1: p1_count += 1
                elif tile.owner_id == 2: p2_count += 1

        var state := ProvinceState.new()
        state.province_id = prov.id
        state.p1_cells = p1_count
        state.p2_cells = p2_count
        state.empty_cells = prov.cell_count - (p1_count + p2_count)

        if p1_count >= prov.majority_threshold:
            state.controller_id = 1
        elif p2_count >= prov.majority_threshold:
            state.controller_id = 2
        else:
            state.controller_id = 0

        state.is_productive = (state.controller_id > 0 and state.empty_cells == 0)
        if state.is_productive:
            state.lifecycle_state = ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE
        elif state.controller_id > 0:
            state.lifecycle_state = ProvinceState.LifecycleState.CONTROLLED_INACTIVE
        else:
            state.lifecycle_state = ProvinceState.LifecycleState.NEUTRAL

        states[prov.id] = state
    return states
```

### 3.2 Production Resolution Pipeline Integration (D152)
In `ProductionService.calculate_turn_production(...)`:
1. **Building Production**: Ordinary building production records are evaluated and accumulated into `running_gold`, `running_military`, `running_faith`.
2. **Provincial Production**:
   - For each province in `map.provinces` (deterministic iteration order by province index):
     - If `state.is_productive and state.controller_id == active_player_id`:
       - Append `gain_record` with `category: "province"`, `province_id: prov.id`, `coords: prov.centroid`.
       - Add `prov.reward_gold` to `running_gold`.
       - Add `prov.reward_military` to `running_military`.
       - Add `prov.reward_faith` to `running_faith`.
3. **Due Bank Interest**: Computed on `running_gold` (which now incorporates provincial gold!).
4. **Victory Check**: Evaluated against the combined resulting balances.

## 4. Presentation & Visualization Modes
### 4.1 Continuous Ownership Boundary Rendering (D153)
- In `BoardView`, rather than drawing a 1px border around every single tile:
  - For each occupied cell `(x, y)` owned by player $P$:
    - Check cardinal neighbors `(x, y-1)`, `(x+1, y)`, `(x, y+1)`, `(x-1, y)`.
    - If the neighbor is unoccupied or owned by a different player, draw the player-colored border line segment on that outer edge.
    - If the neighbor is owned by the same player $P$, **draw no internal border**.
- Completely eliminates player-number squares (`%OwnerLabel` / `%PlayerSquare`).

### 4.2 Dual Visualization Modes (D154)
An enum `VisualizationMode { CAMPAIGN, PROVINCE }` managed by `MatchScreen`:
- **Campaign View**:
  - Tile illustration sprites remain fully opaque and visible.
  - Continuous ownership borders drawn in Player 1/2 colors.
  - Subtle province borders drawn in muted gold/slate tint (`#6b5b45`, width 2px).
  - Subtle background color tinting over province territory based on controller (`Color(0.2, 0.4, 0.8, 0.12)` for P1, `Color(0.8, 0.2, 0.2, 0.12)` for P2).
- **Province View**:
  - Tile illustrations hidden (modulate alpha set to 0.0 or hidden).
  - Province territories filled with solid tinted banners (`Color(0.18, 0.35, 0.65, 0.45)` for P1, `Color(0.65, 0.18, 0.18, 0.45)` for P2, neutral gray for unaligned).
  - Province boundary contours drawn with thick prominent borders (width 3px).
  - Segmented occupation bars and reward icon badges displayed at province centroids.
  - Construction mode and tile selection are disabled.

### 4.3 Segmented Occupation Indicator (D156)
A lightweight custom control (`src/scenes/match/segmented_occupation_bar.gd`):
- Custom `_draw()` call rendering 3 horizontal segments:
  - Blue (`#4a82c2`) for P1 tiles.
  - Red (`#c24a4a`) for P2 tiles.
  - Dark gray (`#2e2822`) for empty cells.
- A vertical marker line at the majority position (`majority_threshold / cell_count`).
- A floating label showing exact numbers.

### 4.4 Visual Feedback Lifecycle (D157, D158)
- **Activation Wave (D157)**:
  - Triggered in `MatchScreen._on_board_placement_result` when `ProvinceService.detect_activation_transitions` flags a newly productive province.
  - Creates a non-blocking particle and canvas illumination tween over constituent cells (~1.5s).
- **Recurring Production (D158)**:
  - Dispatched during step 2 of the adaptive production cascade.
  - Spawns multi-resource floating pops (`+Gold`, `+Mil`, `+Faith`) at the province centroid.
  - Integrated into the existing `_schedule_production_presentation` timeline (D143 <= 2.5s budget).

## 5. Lifecycle & Match Integrity
- **Turn-Start Auto-Reset (D159)**: `MatchScreen._on_turn_started` resets `visualization_mode = VisualizationMode.CAMPAIGN`.
- **Restart Purity**: Calling `restart_match()` clears all province controller records, resets occupation bars, and terminates any active activation tweens.
- **Detached API**: `MatchController.get_province_states()` returns cloned copies to prevent UI mutations from leaking into authoritative game state.
