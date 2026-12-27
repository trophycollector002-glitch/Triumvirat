# I08 — Territorial Confrontation: Technical Specification

> **Architectural Alignment**: Builds upon existing Triumvirat Godot 4 conventions, typed GDScript, headless testability, and strict decoupling between authoritative gameplay logic and visual presentation. Implements decisions D162–D202.

---

## 1. Architectural Overview & Component Boundaries

```
 ┌────────────────────────────────────────────────────────────────────────┐
 │                              Presentation                              │
 │  ┌─────────────────┐   ┌───────────────────┐   ┌────────────────────┐  │
 │  │    BoardView    │   │  MatchScreen UI   │   │TileInspectionPanel │  │
 │  │(Damage/Gauges/  │   │(Targeting Mode/   │   │ (Ability Cards/    │  │
 │  │ Highlights/FX)  │   │  Event Handlers)  │   │ Repair Controls)   │  │
 │  └────────▲────────┘   └─────────▲─────────┘   └─────────▲──────────┘  │
 └───────────┼──────────────────────┼───────────────────────┼─────────────┘
             │ Signals              │ Commands              │ Previews
 ┌───────────┼──────────────────────┼───────────────────────┼─────────────┐
 │           │                      ▼                       │             │
 │  ┌────────┴──────────────────────────────────────────────┴──────────┐  │
 │  │                         MatchController                          │  │
 │  │         (Atomic Validation, Lifecycle, Action Phase API)         │  │
 │  └────────┬──────────────────────┬───────────────────────┬──────────┘  │
 │           │                      │                       │             │
 │           ▼                      ▼                       ▼             │
 │  ┌─────────────────┐   ┌───────────────────┐   ┌────────────────────┐  │
 │  │ConfrontationSvc │   │  ProvinceService  │   │ ProductionService  │  │
 │  │(Gauges, Frontiers│  │(Control & Occupancy│  │(Turn Yields, Bank  │  │
 │  │ Attacks, Repairs)│  │  Recalculation)   │   │ Compounding)       │  │
 │  └────────┬────────┘   └─────────┬─────────┘   └─────────┬──────────┘  │
 │           │                      │                       │             │
 │           ▼                      ▼                       ▼             │
 │  ┌──────────────────────────────────────────────────────────────────┐  │
 │  │                  BoardState / TileInstance Map                   │  │
 │  │            (Authoritative Board Grid & Placed Tiles)             │  │
 │  └──────────────────────────────────────────────────────────────────┘  │
 │                             Domain Model                               │
 └────────────────────────────────────────────────────────────────────────┘
```

The confrontation system introduces a dedicated domain service, `ConfrontationService`, alongside authoritative command APIs on `MatchController`, extending existing `TileDefinition`, `TileInstance`, and `BoardState` structures without disturbing validated economy, drafting, or bank logic.

---

## 2. Data Model Extensions

### 2.1 `TileDefinition` Extensions (`src/data/tile_definition.gd`)
Extend `TileDefinition` resource with exported confrontation, defensive, and recovery metadata:

```gdscript
@export_group("Intrinsic Resistances")
@export var military_resistance: int = 1
@export var religious_resistance: int = 1

@export_group("Offensive Ability")
@export var has_offensive_ability: bool = false
@export var offensive_pillar: int = ResourceType.Type.MILITARY # MILITARY or FAITH
@export var offensive_power: int = 0
@export var offensive_range: int = 0 # Manhattan diamond distance
@export var offensive_cost_military: int = 0
@export var offensive_cost_faith: int = 0
@export var offensive_cooldown_turns: int = 0 # Measured in owner turns

@export_group("Defensive Ability")
@export var has_defensive_ability: bool = false
@export var defensive_military_protection: int = 0
@export var defensive_religious_protection: int = 0
@export var defensive_range: int = 0 # Range 1 = 4 orthogonal neighbors
@export var defensive_self_protect: bool = false

@export_group("Recovery")
@export var natural_recovery_physical_amount: int = 0
@export var natural_recovery_physical_period: int = 0 # Turns between natural heals
@export var natural_recovery_loyalty_amount: int = 0
@export var natural_recovery_loyalty_period: int = 0
@export var paid_repair_cost_gold: int = 3 # Gold per integrity point
@export var paid_loyalty_cost_faith: int = 5 # Faith per loyalty point
```

### 2.2 `TileInstance` Extensions (`src/core/tile_instance.gd`)
Extend placed tile state with persistent gauges, cooldowns, and recovery cycles:

```gdscript
# Persistent confrontation gauges (D184)
var physical_integrity: int = 1
var religious_loyalty: int = 1

# Offensive cooldown (D167, D168) - owner turns remaining until available (0 = ready)
var offensive_cooldown_turns: int = 0

# Natural recovery cycle tracking (D192, D194) - owner turns accumulated in current cycle
var natural_recovery_physical_progress: int = 0
var natural_recovery_loyalty_progress: int = 0

# Converted availability lock (D175) - true if converted this turn
var is_active_ability_locked: bool = false
```

### 2.3 `BoardState` Mutations (`src/core/board_state.gd`)
Add tile removal and ownership transfer primitives:

```gdscript
func remove_tile(coords: Vector2i) -> bool:
	if not _tiles.has(coords):
		return false
	_tiles.erase(coords)
	return true

func transfer_tile_ownership(coords: Vector2i, new_owner_id: int) -> bool:
	var tile: TileInstance = _tiles.get(coords)
	if tile == null:
		return false
	tile._owner_id = new_owner_id
	return true
```

---

## 3. Authoritative Confrontation Engine (`ConfrontationService`)

Create a static, pure domain service `src/core/confrontation_service.gd` handling all confrontation mathematics:

### 3.1 Passive Defensive Aura Aggregation (D177, D178, D179)
```gdscript
static func calculate_effective_max_gauges(
	board: BoardState,
	target_coords: Vector2i,
	catalog: TileCatalog
) -> Dictionary:
	var tile: TileInstance = board.get_tile(target_coords)
	if tile == null:
		return {"max_physical": 0, "max_loyalty": 0, "mil_prot": 0, "rel_prot": 0}

	var def: TileDefinition = catalog.get_definition(tile.definition_id)
	var intrinsic_mil: int = def.military_resistance if def != null else 1
	var intrinsic_rel: int = def.religious_resistance if def != null else 1

	var mil_prot: int = 0
	var rel_prot: int = 0

	# Scan orthogonal neighbors for allied defensive structures (Range 1)
	for neighbor_coords: Vector2i in board.get_orthogonal_neighbors(target_coords):
		var neighbor: TileInstance = board.get_tile(neighbor_coords)
		if neighbor == null or neighbor.owner_id != tile.owner_id:
			continue
		var n_def: TileDefinition = catalog.get_definition(neighbor.definition_id)
		if n_def == null or not n_def.has_defensive_ability:
			continue
		mil_prot += n_def.defensive_military_protection
		rel_prot += n_def.defensive_religious_protection

	# Check self-protection if enabled
	if def != null and def.has_defensive_ability and def.defensive_self_protect:
		mil_prot += def.defensive_military_protection
		rel_prot += def.defensive_religious_protection

	return {
		"max_physical": intrinsic_mil + mil_prot,
		"max_loyalty": intrinsic_rel + rel_prot,
		"mil_prot": mil_prot,
		"rel_prot": rel_prot
	}
```

### 3.2 Frontier Targeting Validation (D196)
```gdscript
static func is_valid_target(
	board: BoardState,
	attacker_player_id: int,
	source_coords: Vector2i,
	target_coords: Vector2i,
	ability_range: int
) -> bool:
	# 1. Target cell must be occupied
	var target_tile: TileInstance = board.get_tile(target_coords)
	if target_tile == null:
		return false

	# 2. Target must belong to an opponent
	if target_tile.owner_id == attacker_player_id or target_tile.owner_id == 0:
		return false

	# 3. Target must be within Manhattan diamond range
	var dist: int = absi(source_coords.x - target_coords.x) + absi(source_coords.y - target_coords.y)
	if dist > ability_range or dist <= 0:
		return false

	# 4. Target must be orthogonally adjacent to at least one allied tile (Frontier Rule D196)
	var has_friendly_frontier: bool = false
	for neighbor_coords: Vector2i in board.get_orthogonal_neighbors(target_coords):
		var neighbor: TileInstance = board.get_tile(neighbor_coords)
		if neighbor != null and neighbor.owner_id == attacker_player_id:
			has_friendly_frontier = true
			break

	return has_friendly_frontier
```

### 3.3 Read-Only Deterministic Preview (D199)
```gdscript
static func preview_offensive_action(
	board: BoardState,
	attacker_player_id: int,
	source_coords: Vector2i,
	target_coords: Vector2i,
	catalog: TileCatalog
) -> Dictionary:
	# Returns structured preview: valid, reason, cost, current_gauge, max_gauge,
	# post_gauge, points_lost, outcome ("damage" | "destruction" | "weakening" | "conversion")
```

---

## 4. MatchController Command Contracts

Extend `MatchController` (`src/core/match_controller.gd`) with atomic action phase commands:

### 4.1 Offensive Action Command
```gdscript
func try_activate_offensive_ability(
	player_id: int,
	expected_turn_id: int,
	source_coords: Vector2i,
	target_coords: Vector2i,
	expected_revision: int = -1,
	expected_generation: int = -1
) -> bool
```
- **Validation**:
  - `_notifying` is false; match state is `PLAYER_TURN`; turn phase is `ACTIONS`.
  - `expected_generation == -1` or matches `_match_generation` (stable match instance token, not incremented per attack).
  - `expected_turn_id == _turn_id`; active player matches `player_id`.
  - `expected_revision == -1` or matches `_board_revision` (guards against stale board state).
  - Source tile exists, belongs to `player_id`, has an offensive ability, is not locked (`!is_active_ability_locked`), and cooldown is 0 (`offensive_cooldown_turns == 0`).
  - Player possesses sufficient resources (Military Power or Faith).
  - Target satisfies all four frontier conditions (`is_valid_target`).
- **Execution**:
  - Deduct activation cost from player's resources.
  - Set source tile cooldown: `offensive_cooldown_turns = def.offensive_cooldown_turns`.
  - If Military: subtract Power from `target.physical_integrity`.
    - If `target.physical_integrity <= 0`: execute destruction (`board.remove_tile`), update defensive auras, recalculate province state, check elimination.
  - If Religious (I08-P03): subtract Power from `target.religious_loyalty`.
    - If `target.religious_loyalty <= 0`: execute conversion (`board.transfer_tile_ownership`), lock active abilities (`is_active_ability_locked = true`), restore loyalty to new effective max, clamp physical integrity, recalculate defensive auras and province state, check elimination.
  - Increment board revision (`_board_revision += 1`).
  - Emit authoritative confrontation signals under `_notifying = true` lock (`tile_attacked`, `tile_destroyed`, etc.).
  - Return `true`.

### 4.2 Paid Recovery Command
```gdscript
func try_paid_recovery(
	player_id: int,
	expected_turn_id: int,
	coords: Vector2i,
	gauge_type: int, # 0 = Physical (Gold), 1 = Religious (Faith)
	points_to_restore: int,
	expected_revision: int
) -> bool
```
- **Validation**:
  - Validates turn, player ownership, active phase, missing points ($1 \le \text{points} \le \text{missing}$), and sufficient Gold/Faith.
- **Execution**:
  - Deducts $\text{points} \times \text{cost\_per\_point}$.
  - Increases gauge by `points_to_restore`.
  - Emits `tile_repaired`.
  - Returns `true`.

---

## 5. Turn Lifecycle & Recovery Processing

In `MatchController._advance_to_next_turn` (start of active player's turn, D193, D194):

1. **Cooldown Decoupling**:
   - Iterate over active player's tiles:
     - If `offensive_cooldown_turns > 0`, decrement by 1.
     - If `is_active_ability_locked`, set to `false`.
2. **Natural Recovery Processing (D189, D192, D193)**:
   - For each active player tile:
     - If definition has `natural_recovery_physical_period > 0`:
       - Increment `natural_recovery_physical_progress`.
       - If progress $\ge$ period: reset progress to 0, add `natural_recovery_physical_amount` to `physical_integrity` (clamped to effective max).
     - If definition has `natural_recovery_loyalty_period > 0`:
       - Increment `natural_recovery_loyalty_progress`.
       - If progress $\ge$ period: reset progress to 0, add `natural_recovery_loyalty_amount` to `religious_loyalty` (clamped to effective max).
3. **Draft & Action Initialization**:
   - Existing standard proposal generation and action phase begin.

---

## 6. Territorial Elimination & Sudden-Death Victory

Add an authoritative check executed immediately following any destruction or conversion:

```gdscript
func _check_territorial_elimination() -> void:
	for p_id in range(1, _player_count + 1):
		if not _is_player_eliminated(p_id):
			var tiles: Array[TileInstance] = _board.get_player_tiles(p_id)
			if tiles.is_empty():
				_eliminate_player(p_id)

	var active_players: Array[int] = _get_surviving_player_ids()
	if active_players.size() == 1:
		_trigger_territorial_victory(active_players[0])
```

- If a player owns zero tiles, they are permanently eliminated (`player_eliminated(p_id)` signal).
- If one player remains, transition immediately to `State.MATCH_OVER`, set winner, and emit `match_finished` with victory category `TERRITORIAL`.

---

## 7. Interface & Board Presentation Contracts

### 7.1 Contextual Tile Information (I08-P02-F02)

`TileInformation` reuses `ResourceAmountsBar` in the four presentation contexts. The Information and Details portions share a height budget and toggle inside the same container. The identity header and footer sit outside the tab contents. Sidebar reserve geometry uses the read-only compatibility query used by draft and merchant offers, with an orientation argument for the selected construction preview. Both the board and cards use the same outline colors.

Placed inspection uses the tile snapshot, definition, geometric province, road connectivity, and the tile owner's resource balance. The instance records whether the existing remaining cooldown is the initial construction delay for display purposes. Confrontation eligibility is still governed by the existing commands and cooldown values.

Loyalty, protection, and repair presentation belong to their corresponding gameplay increments.

### 7.2 Board Targeting Mode (`BoardView`, `MatchScreen`)
- State machine: `NORMAL` $\leftrightarrow$ `OFFENSIVE_TARGETING`.
- Highlights:
  - Manhattan diamond area shaded with subtle player-colored range tint.
  - Valid frontier targets marked with animated reticles (red sword for military, violet star/cross for religious).
- Hovering a valid target renders the read-only deterministic preview card.
- Left-click calls `try_activate_offensive_ability`; Escape / right-click exits targeting cleanly.

### 7.3 Hybrid Building-State Overlays (D200)
- `BoardView._draw()`:
  - Intact buildings draw clean illustration.
  - Tiles with damage draw discrete crack/glow overlays.
  - Tiles strictly below effective maximum draw compact horizontal gauge bars (red for physical, violet for loyalty) in the bottom 4 pixels of the cell.
  - Tiles benefiting from passive defense display a compact shield badge in the upper corner.

---

## 8. Signal Contracts

Expose authoritative signals from `MatchController`:
- `tile_attacked(source_coords: Vector2i, target_coords: Vector2i, pillar: int, damage: int)`
- `tile_destroyed(coords: Vector2i, previous_owner_id: int, definition_id: StringName)`
- `tile_converted(coords: Vector2i, previous_owner_id: int, new_owner_id: int, definition_id: StringName)`
- `tile_repaired(coords: Vector2i, gauge_type: int, restored_points: int, new_value: int)`
- `player_eliminated(player_id: int)`
- `territorial_victory(winner_player_id: int)`

---

## 9. Regression & Test Strategy

Dedicated test suites targeting incremental functionality:
1. `tests/test_confrontation_engine.gd`: Mathematical resistance, effective max clamping, frontier calculations, damage persistence, destruction, and conversion.
2. `tests/test_defensive_systems.gd`: Additive protection stacking, Range 1 neighbor aura, self-protection exclusions, clamping without indirect death.
3. `tests/test_recovery_and_cycles.gd`: Paid repair costs, natural recovery timing, cycle persistence across conversion.
4. `tests/test_territorial_elimination.gd`: Total tile loss, elimination, sudden-death territorial victory.
5. `tests/test_confrontation_integration.gd`: Multi-turn gameplay with public commands, province deactivation on destruction, province control flip on conversion, bank interest preservation.
