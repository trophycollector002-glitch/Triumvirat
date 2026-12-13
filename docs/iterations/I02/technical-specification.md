# Iteration I02 — Technical Specification: Four-Edge Tile Connectivity

## 1. Architectural Principles & Scope Boundaries

In accordance with [D008](../../decisions.md#d008-engine-and-language-baseline), [D009](../../decisions.md#d009-pure-2d-engine-architecture), and [D041](../../decisions.md#d041-tile-abilities):
- **Decoupled Core Domain**: Core topological validation and catalog data models remain pure `RefCounted` GDScript objects completely independent of Godot `Node`, `CanvasItem`, or rendering pipelines.
- **Minimal Declarative Model**: Edge definitions use lightweight typed symbols (`StringName`) and static cardinal direction arrays rather than heavy object wrappers.
- **Authoritative Diagnostics**: The presentation layer (`BoardView`) renders visual feedback strictly by consuming structured diagnostics produced by `PlacementValidator`. No duplicate matching rules exist in the UI.
- **No Speculative Architecture**: No generic rule engines, ability executors, scripting layers, or dynamic rotation systems are introduced in I02.

---

## 2. Minimal Declarative Edge Model

### 2.1 Edge Type Identifiers
Edge types are represented as interned `StringName` constants:
```gdscript
const EDGE_GRASS: StringName = &"grass"
const EDGE_ROAD: StringName = &"road"
```

### 2.2 Cardinal Directions & Opposite Mapping
Cardinal directions are represented as integer indices `0..3` with standard clockwise ordering:

```gdscript
enum Direction {
    NORTH = 0,
    EAST = 1,
    SOUTH = 2,
    WEST = 3,
}

# Static opposite direction lookup: North <-> South, East <-> West
const OPPOSITE_DIRECTIONS: Array[int] = [
    Direction.SOUTH, # Opposite of NORTH (0 -> 2)
    Direction.WEST,  # Opposite of EAST  (1 -> 3)
    Direction.NORTH, # Opposite of SOUTH (2 -> 0)
    Direction.EAST,  # Opposite of WEST  (3 -> 1)
]

# Grid coordinate offsets for orthogonal neighbors (X right, Y down)
const DIRECTION_OFFSETS: Array[Vector2i] = [
    Vector2i(0, -1), # NORTH
    Vector2i(1, 0),  # EAST
    Vector2i(0, 1),  # SOUTH
    Vector2i(-1, 0), # WEST
]
```

### 2.3 Topological Invariance (Fixed Orientation)
As mandated by [D035](../../decisions.md#d035-fixed-orientation), tiles have no rotation parameter or transformation state. Each `TileDefinition` authored in data permanently binds its four cardinal edges.

---

## 3. Domain Model Extensions

### 3.1 Tile Definition (`src/data/tile_definition.gd`)
`TileDefinition` is extended with four exported edge fields and an accessor:
```gdscript
class_name TileDefinition
extends Resource

@export var id: StringName
@export var display_name: String
@export var texture_path: String
@export var base_gold_production: int
@export var placement_cost: int

# Cardinal physical edge definitions (D033, D050)
@export var edge_north: StringName = &"grass"
@export var edge_east: StringName = &"grass"
@export var edge_south: StringName = &"grass"
@export var edge_west: StringName = &"grass"


func get_edge(direction: int) -> StringName:
    match direction:
        0: return edge_north
        1: return edge_east
        2: return edge_south
        3: return edge_west
        _: return &""


func is_valid_definition() -> bool:
    return not id.is_empty() and not texture_path.is_empty() \
        and not edge_north.is_empty() and not edge_east.is_empty() \
        and not edge_south.is_empty() and not edge_west.is_empty()
```

### 3.2 Tile Catalog (`src/data/tile_catalog.gd`)
`TileCatalog` expands from the single House entry to provide all four I02 definitions:
```gdscript
class_name TileCatalog
extends RefCounted

const HOUSE_ID: StringName = &"house"
const STRAIGHT_ROAD_ID: StringName = &"straight_road"
const ROAD_CURVE_ID: StringName = &"road_curve"
const ROAD_END_ID: StringName = &"road_end"

const _HOUSE := preload("res://src/data/tiles/house.tres")
const _STRAIGHT_ROAD := preload("res://src/data/tiles/straight_road.tres")
const _ROAD_CURVE := preload("res://src/data/tiles/road_curve.tres")
const _ROAD_END := preload("res://src/data/tiles/road_end.tres")
```
- Methods:
  - `get_definition(id: StringName) -> TileDefinition`
  - `get_all_definitions() -> Array[TileDefinition]`
  - `has_definition(id: StringName) -> bool`

### 3.3 Structured Placement Diagnostics (`PlacementDiagnostics`)
To enable rich visual feedback without duplicating logic, `PlacementValidator` returns structured diagnostics:
```gdscript
class_name PlacementDiagnostics
extends RefCounted

var is_valid: bool = false
var is_in_bounds: bool = false
var is_empty: bool = false
var has_allowance: bool = false
var has_friendly_neighbor: bool = false
var mismatched_directions: Array[int] = [] # List of Direction indices failing edge match
```

### 3.4 Placement Validator (`src/core/placement_validator.gd`)
The validator evaluates both topological adjacency and edge compatibility:
```gdscript
static func validate_placement(
    board: BoardState,
    player: PlayerState,
    coords: Vector2i,
    definition: TileDefinition,
    catalog: TileCatalog
) -> PlacementDiagnostics
```
Algorithm:
1. Verify `coords` within board bounds.
2. Verify target cell in `board` is empty.
3. Verify `player.placement_allowance > 0`.
4. Inspect all 4 orthogonal neighbors:
   - For direction $d \in \{0, 1, 2, 3\}$:
     - Target neighbor coordinate: $n = coords + \text{DIRECTION\_OFFSETS}[d]$
     - If $n$ is out of bounds or empty: skip (no edge constraint, [D036](../../decisions.md#d036-compatibility-with-all-neighbors)).
     - If $n$ has an occupied `TileInstance`:
       - If `tile.owner_id == player.id`: mark `has_friendly_neighbor = true`.
       - Retrieve neighbor's definition from `catalog`.
       - Opposing direction: $opp = \text{OPPOSITE\_DIRECTIONS}[d]$.
       - If candidate $T.\text{get\_edge}(d) \neq N.\text{get\_edge}(opp)$:
         - Append $d$ to `mismatched_directions`.
5. Compute `is_valid = is_in_bounds and is_empty and has_allowance and has_friendly_neighbor and mismatched_directions.is_empty()`.
6. Return populated `PlacementDiagnostics`.

---

## 4. Presentation & User Interface Integration

### 4.1 Incompatible Edge Feedback in `BoardView` ([D053](../../decisions.md#d053-edge-incompatibility-feedback))
When rendering the placement preview:
- If `diagnostics.is_valid`: render standard green valid placement highlight overlay.
- If `not diagnostics.is_valid`:
  - Render standard invalid cell overlay (subtle red tint).
  - For each direction $d \in \text{diagnostics.mismatched\_directions}$:
    - Draw an accented red boundary line (width: 4px, color: `#e84a4a`) along the specific contacting edge between the candidate cell and the offending neighbor:
      - `NORTH`: Top edge segment $( (0, 0) \to (128, 0) )$
      - `EAST`: Right edge segment $( (128, 0) \to (128, 128) )$
      - `SOUTH`: Bottom edge segment $( (0, 128) \to (128, 128) )$
      - `WEST`: Left edge segment $( (0, 0) \to (0, 128) )$
    - Edges without occupied neighbors or with matching edges remain unhighlighted.

### 4.2 Construction Panel Updates (`ConstructionPanel`)
- The panel presents the four catalog entries in a clean vertical or grid list.
- Each entry displays a 48 × 48 thumbnail portrait, building name, and production info.
- Selecting an item updates the active building definition in `MatchScreen` and triggers board preview refresh.
- « `Construire` » toggles construction mode for the currently selected definition.

---

## 5. Shared Road-Edge Artwork Contract (for I02-P03)

To guarantee visual continuity when roads connect across tile boundaries, the three road assets (`straight_road.png`, `road_curve.png`, `road_end.png`) must strictly conform to the following contract:

1. **Dimensions & Format**: Exactly 128 × 128 pixels, 32-bit PNG RGBA.
2. **Perspective & Grid**: Fixed top-down orthographic (no perspective tilt or vanishing point).
3. **Background Alignment**: Grassland background texture, noise pattern, and color palette must match `assets/tiles/ground.png` exactly.
4. **Road Geometry & Cross-Tile Alignment**:
   - **Road Width**: Exactly **32 pixels** wide across its primary path.
   - **Axis Centering**: Road centerline is positioned at pixel coordinate **64.0**.
   - **Connection Span**: Where a road contacts a tile border, it must span exactly from pixel **48** to pixel **80** (inclusive, 32px span).
   - **Contacting Coordinates**:
     - **North connection**: spans $(x: 48..80, y: 0)$
     - **East connection**: spans $(x: 127, y: 48..80)$
     - **South connection**: spans $(x: 48..80, y: 127)$
     - **West connection**: spans $(x: 0, y: 48..80)$
5. **Surface Material & Palette**:
   - Medieval compacted dirt / gravel thoroughfare with subtle cobbles.
   - Warm earth tones harmonized with the wood/thatch of `house.png` and greens of `ground.png`.
   - Distinct but natural gravel edging fading into the grassland over 2–4 pixels.
6. **Topology per Asset**:
   - `straight_road.png`: Continuous horizontal road connecting West $(0, 48..80)$ to East $(127, 48..80)$.
   - `road_curve.png`: 90-degree quadrant curve connecting East $(127, 48..80)$ smoothly to South $(48..80, 127)$.
   - `road_end.png`: Road enters from West $(0, 48..80)$ and terminates at the center $(64, 64)$ with a natural gravel turning circle surrounded by grassland on North, East, and South.
