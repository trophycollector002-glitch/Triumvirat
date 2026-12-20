# I06 — Tri-Pillar Victory Paths: Technical Specification

## 1. Resource Model

A typed, minimal approach is required for representing the three resources across the domain. Rather than generic dictionary registries, explicit typed properties are preferred to guarantee type safety, predictable serialization, and performance.

### 1.1 MatchConfig
Extend `MatchConfig` to define independent thresholds:
```gdscript
var starting_gold: int = 0
var starting_military: int = 0
var starting_faith: int = 0

var victory_threshold_gold: int = 100
var victory_threshold_military: int = 100
var victory_threshold_faith: int = 100
```

### 1.2 PlayerState
Extend `PlayerState` to track all three resources:
```gdscript
var gold: int = 0
var military: int = 0
var faith: int = 0
```
This guarantees explicit, statically verified typed access and clean state isolation. `PlayerState.copy()` must faithfully detach all three values.

### 1.3 Shared Resource Identification
A single authoritative typed resource enumeration is defined in `src/core/resource_type.gd` (or within the core domain namespace):
```gdscript
enum ResourceType {
	GOLD,
	MILITARY,
	FAITH
}
```
All production records, diagnostics, queries, and victory paths share this exact typed enum with stable deterministic ordering: Gold, Military, Faith.

## 2. Tile Definitions

Update `TileDefinition` (`src/data/tile_definition.gd`) to support multiple costs and yields:
```gdscript
@export_group("Construction Costs")
@export var placement_cost_gold: int = 0
@export var placement_cost_military: int = 0
@export var placement_cost_faith: int = 0

@export_group("Production")
@export var production_gold: int = 0
@export var production_military: int = 0
@export var production_faith: int = 0
```
`purchase_price` remains a single `int` representing gold.

## 3. Production Service

### 3.1 Production Result
Update `ProductionService.ProductionResult` to report multi-resource gains.
`gain_records` track which resource was produced using the shared `ResourceType` enum. Given the requirements for atomic resolution and deterministic order, a structured object per record is defined:
```gdscript
class GainRecord:
	var tile_cell: Vector2i
	var player_id: int
	var resource_type: ResourceType # ResourceType.GOLD, MILITARY, FAITH
	var amount: int
```
Instead of `credited_gold` and `resulting_gold`, the result tracks absolute resulting states or deltas for all three resources to support accurate forecasts and animations.

### 3.2 Evaluation Sequence
The production order remains strictly tied to `placement_sequence`. Mixed-production tiles resolve their outputs in a stable deterministic order (e.g., Gold, then Military, then Faith).
Bank interest applies exclusively to the `gold` balance.

### 3.3 Victory Result
The `is_victory` flag in `ProductionResult` is replaced or augmented by an array or flags indicating the satisfied paths:
```gdscript
var victory_paths: Array[StringName] = [] # e.g. [&"gold", &"military"]
var winner_id: int = 0
```

## 4. Placement and Transactions

`PlacementDiagnostics` must report multi-resource affordability. If a placement requires 3 gold and 2 military, but the player has 1 gold and 5 military, the diagnostics must indicate that placement is rejected specifically due to insufficient gold.
`try_place_from_reserve` must perform atomic deduction. If any resource balance is insufficient, the entire transaction is rejected without mutating state.

## 5. Presentation Layer

### 5.1 HUD and Resource Pops
- `MatchHud`: Extract the single Gold progress bar into a reusable `ResourceTracker` component and instantiate three per player.
- `ResourcePop`: Generalize `play()` to accept a `resource_id` parameter or a specific `Color`/Icon texture, allowing `-3` (red, swords) and `+2` (purple, cross) to spawn above the same cell without engine duplication.

### 5.2 Victory Modal
- Generalize `VictoryModal` to accept the array of `victory_paths`.
- Dynamically build the victory message and decorative visual assets (e.g., displaying all unlocked pillar icons side-by-side).

## 6. Art Requirements

Two new 128x128 RGBA PNGs are required:
- `barracks.png` (4 Grass edges)
- `church.png` (4 Grass edges)

Icons required (minimal UI elements, ~32x32 to 64x64):
- Gold (coin)
- Military (crossed swords)
- Faith (religious cross/symbol)

All must adhere to the existing pixel art pipeline constraints (validated via `tools/assets/validate_assets.py`).
