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
- `cell_count: int`: Total number of cells (precomputed getter, `cells.size()`).
- `majority_threshold: int`: Required cell count for control: `(cell_count / 2) + 1`.
- `reward_gold: int`: Recurring gold production when active (nonnegative integer).
- `reward_military: int`: Recurring military production when active (nonnegative integer).
- `reward_faith: int`: Recurring faith production when active (nonnegative integer).
- `representative_anchor: Vector2i`: Deterministic representative cell guaranteed to belong to the province (Section 4.3). Algorithm: (1) arithmetic mean of constituent cell centers, (2) select province cell closest to that mean, (3) tie-break by lower `y` (row-major), then lower `x`.

### 2.2 `ProvinceMap` (`src/data/province_map.gd`)
A declarative collection resource representing the board's province partition:
- `map_id: StringName`: Identifier (e.g. `&"reference_12x12"`).
- `provinces: Array[ProvinceDefinition]`: Array of province definitions.
- `_cell_to_province: Dictionary`: Fast spatial lookup `Vector2i -> ProvinceDefinition` ($O(1)$).
- `validate_partition(board_dimensions: Vector2i) -> bool`:
  - **Generic Partition Invariants (Section 4.2, 6)**:
    1. Asserts positive board dimensions (`board_dimensions.x > 0 and board_dimensions.y > 0`).
    2. Asserts nonempty province collection.
    3. Asserts unique, nonempty province identifiers.
    4. Asserts each province is valid (`is_valid_definition()`: nonempty, nonnegative rewards, no internal duplicates, 4-way orthogonally connected via BFS).
    5. Asserts every constituent cell is within board bounds.
    6. Asserts no cell is shared across multiple provinces (disjoint partition).
    7. Asserts total cells mapped equals `board_dimensions.x * board_dimensions.y` (exhaustive coverage).
    8. Asserts representative anchor belongs to its province.
- `validate_reference_map() -> bool`: Dedicated reference-map assertions (exactly 12 provinces, 144 cells, 4 small 5-cell, 5 medium 11-cell, 3 large 23-cell, starting fiefs (0, 5) in `west_haven` and (11, 5) in `east_march`).
- `create_reference_map() -> ProvinceMap`: Static factory constructing the canonical 12-province reference map.

### 2.3 `ProvinceState` (`src/core/province_state.gd`)
A detached snapshot object representing the evaluated state of a province at a given moment:
- `province_id: StringName`
- `total_cells: int`
- `p1_cells: int`: Count of cells occupied by Player 1.
- `p2_cells: int`: Count of cells occupied by Player 2.
- `empty_cells: int`: `total_cells - (p1_cells + p2_cells)`.
- `majority_threshold: int`: `(total_cells / 2) + 1`.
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
static func evaluate_single_province_state(board: BoardState, prov: ProvinceDefinition) -> ProvinceState
static func evaluate_province_states(board: BoardState, map: ProvinceMap) -> Dictionary
static func detect_activation_transitions(previous_states: Dictionary, current_states: Dictionary) -> Array[StringName]
```

### 3.2 Production Resolution Pipeline Integration (D152)
In `ProductionService.calculate_turn_production(..., province_map: ProvinceMap = null)`:
1. **Building Production**: Ordinary building production records are evaluated and accumulated into `running_gold`, `running_military`, `running_faith`.
2. **Provincial Production (Step 2)**:
   - For each province in `province_map.provinces` (deterministic iteration order by definition index):
     - Evaluate `pstate = ProvinceService.evaluate_single_province_state(board, prov)`.
     - If `pstate.is_productive and pstate.controller_id == player_id`:
       - One compatible gain record is generated per nonzero reward component (Section 4.4):
         `category: "province"`, `is_interest: false`, `province_id: prov.id`, `coords: prov.representative_anchor`, `resource_type`, `gain`, `amount`.
       - Add `prov.reward_gold` to `running_gold`.
       - Add `prov.reward_military` to `running_military`.
       - Add `prov.reward_faith` to `running_faith`.
3. **Due Bank Interest (Step 3)**: Computed on `running_gold` (which now incorporates provincial gold, ensuring compound interest math D082, D152).
4. **Victory Check (Step 4)**: Evaluated against the combined resulting balances.

## 4. Presentation & Visualization Modes
### 4.1 Continuous Ownership Boundary & Campaign Province Rendering (D153)
- **Continuous External Boundaries (Section 4)**: Rather than drawing per-cell bounding boxes, `BoardView` computes outer edge segments around orthogonally connected groups of tiles belonging to the same player:
  - For each placed tile, cardinal neighbors (North, South, East, West) are checked.
  - If a neighbor is empty, belongs to an opposing player, or lies on the board perimeter, an external boundary segment is generated.
  - If a neighbor is owned by the same player, **zero internal borders are drawn**.
  - **Corner Mathematics**: Segments extend by `BOUNDARY_INSET` at outer convex corners and inner concave corners (when diagonal contact meets two cardinal friendly tiles), guaranteeing seamless 90° corner joins with zero visual gaps.
- **Shared Opposing Borders (Section 5)**: When opposing player tiles are orthogonally adjacent, each player's boundary is rendered with an inward offset inside their own respective cell (`BOUNDARY_INSET = 3.0` px from the cell seam). Both Blue (#2E68B2) and Red (#B22E2E) borders remain side-by-side, visible and distinct, independent of draw call order.
- **Permanent Badge Removal (Section 6)**: Numbered square badges (`1`, `2`) are completely removed from placed tiles. Placed-tile inspection in the sidebar remains authoritative.
- **Campaign Province Boundaries (Section 7)**: Internal grid edges separating different provinces are rendered with discreet dashed segments (8px dash, 8px gap, width 2.0px), colored in antique slate (#8A7B66) or controller tint.
- **Province Controller Tinting (Section 8)**: Subtle alpha overlays are drawn across all cells of controlled provinces:
  - Ground layer: `alpha = 0.14` (`CONTROLLED_INACTIVE`), `alpha = 0.20` (`CONTROLLED_PRODUCTIVE`).
  - Occupied tile layer: `alpha = 0.08` (`CONTROLLED_INACTIVE`), `alpha = 0.12` (`CONTROLLED_PRODUCTIVE`).
  - Preserves pixel-art readability, terrain textures, building identification, and conditional-production desaturation.
- **Visual Hierarchy & Invariants (Section 9, 10)**:
  1. Active interaction & placement feedback (construction ghost, mismatch, inspection).
  2. Continuous tile ownership boundaries (solid colored with dark `#151921` backing).
  3. Provincial boundaries (dashed seam lines) & controller tint wash.
  4. Ordinary board grid lines (1.0px faint ink).
  - **Immutable Province Contract**: Validated province definitions are immutable during a match. Presentation code never mutates `ProvinceMap` or `ProvinceDefinition` resources, and reads purely from authoritative `MatchController` snapshots.

### 4.2 Dual Visualization Modes (D154)
An enum `VisualizationMode { CAMPAIGN, PROVINCE }` stored in `BoardView` and coordinated by `MatchScreen`. Both modes use the same `BoardViewport`, camera, picking transform, and authoritative controller.
- **Campaign View**:
  - Tile illustration sprites remain fully opaque and visible.
  - Continuous ownership borders drawn in Player 1/2 colors.
  - High-contrast dual-stroke province borders: dark continuous 4.5px backing stroke (`_INK = #151921`) plus light warm-neutral 2.5px dashed foreground stroke (`#dfcca9`), providing sharp readability on grass, buildings, and tints (D153 amendment).
  - Subtle background color tinting over province territory based on controller (`Color(p_color, 0.14)` inactive, `Color(p_color, 0.20)` productive).
- **Province View (Geographic Continuity, D154 amendment)**:
  - Rather than replacing the underlying board with opaque fills, `BoardView` renders terrain at reduced visual intensity (~25%) and placed building illustrations at reduced opacity (~22%) as recognizable geographic landmarks beneath visually dominant province controller fills.
  - Neutral provinces use a dark warm-slate wash. Controlled provinces use dominant blue or red fills (`alpha = 0.58` inactive, `0.72` productive).
  - Tactical overlays (individual ownership outlines, merchant/bank indicators, construction previews) remain hidden.
  - A smooth 220ms view transition tween (`_view_transition_progress`) interpolates presentation layers between Campaign and Province modes, preserving exact camera position, zoom, and framing. Rapid repeated view toggles settle cleanly without tween accumulation.
  - The HUD selector and non-repeating `V` are synchronized. Switching is permitted in the actions phase with modals closed, cancels construction previews, and leaves the camera transform and match state intact. The wheel can zoom out to a full-board overview. Campaign inherits the framing and retains its standard controls and zoom range for new navigation.
  - Board clicks pick a province on both empty and occupied cells. The reserve remains usable for consultation while construction is disabled. Switching back retains a selected province's inspection and contour; ordinary tile inspection or reserve selection replaces it.

### 4.3 Contextual Province Hover Card & Segmented Occupation Indicator (D156)
- **Contextual Hover Highlighting (D156 amendment)**: Hovering over any cell of a province highlights all cells in that province with a subtle warm-neutral glow (`Color(1.0, 0.95, 0.85, 0.22)`), emphasizes its external perimeter contour (`#f5e6c8`, width 3.5px), and slightly attenuates non-hovered provinces.
- **Fixed Screen-Space Hover Overlay (I07-P04-F02)**: Replaces board-relative anchor positioning with a fixed screen-space overlay attached to `BoardViewport` (in UI space). Horizontally centered across visible board viewport width (`position.x = round((width - card_width) * 0.5)`), placed 20px below the HUD (`position.y = 20.0`), independent of camera scrolling and zoom.
- **Visual Design & Styling (I07-P04-F02)**: Refined medieval strategy information card: 460px width, dark warm-brown panel (`#1e1a16`), muted bronze border (`#8a755d`, 1px), decorative top accent line (`#b89c74`, 3px), 18px internal padding, 14px subtle shadow. Transparent to mouse input (`mouse_filter = MOUSE_FILTER_IGNORE`), never blocking camera movement or clicks.
- **Three-Section Information Hierarchy (I07-P04-F02)**:
  1. **Province Identity**: Small uppercase controller/neutral label (`13px`), prominent localized province name (`26px`, `#f4ecd8`), subtle 1px divider (`#4a3e33`).
  2. **Resource Production**: Uppercase production heading (`13px`, `#c4b49d`), prominent signed amounts (`28px`) and resource icons (`31px`) displayed horizontally for single- and mixed-resource provinces, with active (`#b7ed83`) or potential (`#dfcca9`) status text maintaining high reward readability without over-desaturation.
  3. **Occupation Progress**: Uppercase occupation heading (`13px`), occupied/total cell count (`14px`), 11px segmented occupation bar with 50% majority marker, concise remaining activation condition (`13px`).
- **Hover Transition Lifecycle**: Short 120ms opacity fade-in / fade-out transition. Movement between cells of the same province maintains steady presentation without replaying tweens. Card is hidden when no province is hovered, when modals open, on view switch to Campaign, or on turn start / restart.
- **Persistent Sidebar Inspection**: Clicking an occupied or empty cell inspects the province in the sidebar independently from the transient hover state.
- **Segmented Occupation Bar** (`src/scenes/match/segmented_occupation_bar.gd`):
  - Custom `_draw()` call rendering 3 horizontal segments:
    - Blue (`#4a82c2`) for P1 tiles.
    - Red (`#c24a4a`) for P2 tiles.
    - Neutral gray for empty cells, between the segments anchored to the players' opposite ends of the bar.
  - A fixed vertical marker at 50% is a visual reference. The inspector reports the authoritative required absolute-majority count separately.
  - The occupation labels show occupied cells over total cells. The sidebar also shows the split between each player and empty cells.

### 4.4 Visual Feedback Lifecycle (D157, D158)
- **Exceptional Province Activation Animation (D157, Section 5, 7, 8)**:
  - Driven by the authoritative `MatchController.province_activated` signal emitted upon genuine inactive-to-`CONTROLLED_PRODUCTIVE` transitions.
  - Handled by `ProvinceActivationEffect` (`src/scenes/match/province_activation_effect.gd`) instantiated within `BoardView` in board canvas space.
  - A single 1.60-second timeline drives terrain motion and the mouse-transparent reward banner. Camera navigation and end turn remain available throughout.
  - **Impulse (0–150 ms)**: A warm ivory accent marks the triggering tile and a gold stroke traces the exact province contour.
  - **Lift (150–650 ms)**: Orthogonal BFS distance from `triggering_cell` spreads tile lift starts over 220 ms. Each tile rises 18 logical pixels over 280 ms. BoardView draws bare terrain and a soft shadow at the original position, then reuses the ordinary oriented and conditionally desaturated texture in board row order, including opponent tiles. The tile face follows the active view's blend, with temporary landmark emphasis during lift, a restrained highlight, and up to 5 pixels of visible lower edge.
  - **Settlement (650–1050 ms)**: Accelerated descent starts with up to 120 ms of distance stagger, followed by a short damped settle. The shared landing accent follows the exact outer contour. Stationary drawing resumes at zero displacement.
  - **Rewards (940–1600 ms)**: The existing localized banner overlaps the landing tail and shows the controller, resource icons, and signed per-turn amounts at the representative anchor. Completion and cancellation remove the banner and restore ordinary drawing.
  - **Semantics**: Activation represents newly unlocked recurring capacity, not an immediate payout; HUD resource balances do not increment during activation. If the player ends the turn while activation is in flight, `finish_or_cancel_province_activations()` cancels it immediately without delaying turn resolution.
- **Recurring Provincial Production Feedback (D158, Section 9, 10, 11)**:
  - Integrated into the existing adaptive production cascade (`_schedule_production_presentation`) distinguishing three distinct waves: `ordinary` -> `province` -> `interest`.
  - For each contributing province in `province_records`, triggers one 380ms territorial pulse (`_board.trigger_province_pulse`) with soft controller illumination (`Color(p_col, 0.28)`) and gold boundary accent (`Color("#f3c363")`, width 4.5px).
  - Multi-resource provincial gains stack vertically with 20px spacing at `representative_anchor` via `ResourcePop` without visual overlap.
  - Monotonic HUD counter updates: Gold advances through ordinary -> provincial -> bank interest stages; Military and Faith advance through ordinary -> provincial stages.
  - Adaptive spacing guarantees total end-turn presentation duration remains strictly bounded within the <= 2.50s budget (`MAX_RESOLUTION_DURATION = 2.45`s).

## 5. Lifecycle & Match Integrity
- **Activation Transition Signal**: `MatchController.province_activated(activation_data: Dictionary)` emitted only upon authoritative tile placements causing an inactive-to-`CONTROLLED_PRODUCTIVE` transition. Contains `province_id`, `controller_id`, `triggering_cell`, previous/resulting states, rewards, `turn_id`, `match_generation`. Committed authoritative state precedes notification; subscribers run under reentrancy lock (`_notifying = true`).
- **Turn-Start Auto-Reset (D159)**: `MatchScreen._refresh` compares the displayed turn ID and match generation with the controller. A new turn or generation resets Campaign and clears the province selection. Other notifications refresh presentation in place.
- **Restart Purity**: Calling `restart_match()` clears recent activation records, resets province states, terminates any active activation tweens, and calls `_board.clear_all_province_feedback()`.
- **Detached API**: `MatchController.get_province_states()`, `get_province_state()`, and `get_province_map()` return cloned copies to prevent UI mutations from leaking into authoritative game state.

## 6. Deferred Presentation Requirements (Section 4.5)
The following specific requirements were identified during review and are formally catalogued for future tasks:
- **`I07-P03` (Territorial Presentation)**: Coincident province and ownership boundaries must remain visually distinguishable, including shared boundary edges between opposing players. One player's border must never overwrite or visually erase the adjacent player's border.
- **`I07-P04` (Strategic Province View)**:
  - Clicking a province while in Province View must open its inspection details without triggering construction or ordinary tile inspection.
  - Use the approved `V` shortcut and preserve camera position and zoom when switching visualization modes.
  - Visually distinguish potential provincial rewards from currently active recurring production.
- **`I07-P05` (Provincial Feedback & Integration)**:
  - Use the valid `representative_anchor` for provincial gain records and recurring production pop feedback.
  - Preserve the complete province-shaped activation effect covering all constituent tiles (including opponent tiles in the province).
