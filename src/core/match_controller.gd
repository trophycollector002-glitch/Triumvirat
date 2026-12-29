class_name MatchController
extends RefCounted

## Emitted once per accepted command, after all state changes have committed.
signal state_changed
## Emitted upon successful merchant purchase transaction.
signal merchant_purchase_completed(player_id: int, coords: Vector2i, definition_id: StringName, cost: int)
## Emitted when an authoritative tile placement activates a province to CONTROLLED_PRODUCTIVE state (D151, D157).
signal province_activated(activation_data: Dictionary)
## Emitted when a tile is attacked (I08).
signal tile_attacked(source_coords: Vector2i, target_coords: Vector2i, pillar: int, damage: int, attack_data: Dictionary)
## Emitted when a tile is destroyed (I08).
signal tile_destroyed(coords: Vector2i, previous_owner_id: int, definition_id: StringName, orientation: int)
## Emitted when a tile is converted (I08).
signal tile_converted(coords: Vector2i, previous_owner_id: int, new_owner_id: int, definition_id: StringName)
## Emitted when a tile is repaired or its loyalty is restored (I08).
signal tile_repaired(coords: Vector2i, gauge_type: int, restored_points: int, new_value: int)
## Emitted when a player loses their last tile and is eliminated (D174).
signal player_eliminated(player_id: int)
## Emitted when a player wins by territorial elimination of all opponents (D174).
signal territorial_victory(winner_player_id: int)

enum State { UNINITIALIZED, PLAYER_TURN, MATCH_OVER }
enum TurnPhase { DRAW = 0, ACTIONS = 1, RESOLUTION = 2, ACQUISITION = 0 }

const _MAX_GOLD: int = ProductionService.MAX_TREASURY

var _state: State = State.UNINITIALIZED
var _turn_phase: TurnPhase = TurnPhase.DRAW
var _config: MatchConfig
var _catalog := TileCatalog.new()
var _board: BoardState
var _players: Dictionary[int, PlayerState] = {}
var _active_player_id: int = 0
var _winner_id: int = 0
var _winner_victory_paths: Array[ResourceType.Type] = []
var _is_territorial_victory: bool = false
var _round_number: int = 0
var _turn_id: int = 0
var _match_generation: int = 0
var _board_revision: int = 0
var _next_placement_sequence: int = 1
var _resolution_turn_id: int = 0
var _resolution_result: ProductionService.ProductionResult = null
var _notifying: bool = false
var _current_proposals: Array[StringName] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _province_map: ProvinceMap = null
var _province_states: Dictionary = {} # StringName -> ProvinceState
var _recent_province_activations: Array[Dictionary] = []


func initialize_match(config: MatchConfig) -> bool:
	if _state != State.UNINITIALIZED or config == null or not config.is_valid():
		return false
	_config = config.copy()

	# Province map initialization (Section 2, 6, 11)
	if not config.enable_provinces:
		_province_map = null
	elif config.province_map != null:
		if config.province_map.validate_partition(Vector2i(config.board_width, config.board_height)):
			_province_map = config.province_map.copy()
		else:
			return false
	elif config.board_width == 12 and config.board_height == 12:
		var ref_map: ProvinceMap = ProvinceMap.create_reference_map()
		if not ref_map.validate_reference_map():
			return false
		_province_map = ref_map
	else:
		_province_map = null

	_reset_match()
	return true


func restart_match() -> bool:
	if _notifying or _state == State.UNINITIALIZED:
		return false
	_reset_match()
	return true


func set_rng(rng: RandomNumberGenerator) -> void:
	if rng != null:
		_rng = rng


func get_state() -> State:
	return _state


func get_turn_phase() -> TurnPhase:
	return _turn_phase


func get_active_player_id() -> int:
	return _active_player_id


func get_winner_id() -> int:
	return _winner_id


func get_winner_victory_paths() -> Array[ResourceType.Type]:
	return _winner_victory_paths.duplicate()


func get_round_number() -> int:
	return _round_number


func get_turn_id() -> int:
	return _turn_id


func get_match_generation() -> int:
	return _match_generation


func get_board_revision() -> int:
	return _board_revision


func is_territorial_victory() -> bool:
	return _is_territorial_victory


func get_victory_gold_threshold() -> int:
	return _config.victory_threshold_gold if _config != null else 100


func get_victory_threshold_gold() -> int:
	return _config.victory_threshold_gold if _config != null else 100


func get_victory_threshold_military() -> int:
	return _config.victory_threshold_military if _config != null else 100


func get_victory_threshold_faith() -> int:
	return _config.victory_threshold_faith if _config != null else 100


func get_victory_threshold(type: ResourceType.Type) -> int:
	if _config == null:
		return 100
	return _config.get_victory_threshold(type)


func get_board() -> BoardState:
	return _board


func get_catalog() -> TileCatalog:
	return _catalog


func get_board_size() -> Vector2i:
	return _board.get_size() if _board != null else Vector2i.ZERO


func get_reserve_capacity() -> int:
	return _config.reserve_capacity if _config != null else 6


func is_reserve_full(player_id: int) -> bool:
	var player: PlayerState = _players.get(player_id)
	return player.is_reserve_full(get_reserve_capacity()) if player != null else false


func get_player_reserve(player_id: int) -> Array[StringName]:
	var player: PlayerState = _players.get(player_id)
	return player.get_reserve() if player != null else []


func get_reserve_revision(player_id: int) -> int:
	var player: PlayerState = _players.get(player_id)
	return player.reserve_revision if player != null else -1


func get_acquisition_proposals() -> Array[StringName]:
	return _current_proposals.duplicate()


func get_draw_proposals() -> Array[StringName]:
	return _current_proposals.duplicate()


func get_resolution_result() -> ProductionService.ProductionResult:
	return _resolution_result.copy() if _resolution_result != null else null


## Read-only income forecast for the given player. Causes zero mutations to match state or RNG.
func forecast_turn_production(player_id: int) -> ProductionService.ProductionResult:
	if _board == null or not _players.has(player_id) or _config == null:
		return null
	var player: PlayerState = _players[player_id]
	var result: ProductionService.ProductionResult = ProductionService.calculate_turn_production(
		_board, player.id, player.gold, _config.victory_threshold_gold, _catalog,
		player.military, player.faith, _config.victory_threshold_military, _config.victory_threshold_faith,
		_province_map
	)
	return result.copy()


## Returns whether the production condition for a tile at coords is met.
func is_tile_condition_met(coords: Vector2i) -> bool:
	return ProductionService.is_tile_condition_met(_board, coords, _catalog)


## Returns a detached view of the player so UI updates cannot change the match.
func get_player(player_id: int) -> PlayerState:
	var player: PlayerState = _players.get(player_id)
	if player == null:
		return null
	return player.copy()


func get_tile(coords: Vector2i) -> TileInstance:
	var tile: TileInstance = _board.get_tile(coords) if _board != null else null
	return tile.copy() if tile != null else null


func get_player_tiles(player_id: int) -> Array[TileInstance]:
	var snapshots: Array[TileInstance] = []
	if _board != null:
		for tile: TileInstance in _board.get_player_tiles(player_id):
			snapshots.append(tile.copy())
	return snapshots


func get_tile_definition(definition_id: StringName) -> TileDefinition:
	var definition: TileDefinition = _catalog.get_definition(definition_id)
	return definition.duplicate(true) if definition != null else null


func get_all_tile_definitions() -> Array[TileDefinition]:
	var result: Array[TileDefinition] = []
	for definition: TileDefinition in _catalog.get_all_definitions():
		result.append(definition.duplicate(true))
	return result


func has_tile_definition(definition_id: StringName) -> bool:
	return _catalog.has_definition(definition_id)


func get_province_map() -> ProvinceMap:
	return _province_map.copy() if _province_map != null else null


func get_province_states() -> Dictionary:
	var result: Dictionary = {}
	for pid: Variant in _province_states:
		var st: ProvinceState = _province_states[pid]
		result[pid] = st.copy() if st != null else null
	return result


func get_province_state(province_id: StringName) -> ProvinceState:
	var st: ProvinceState = _province_states.get(province_id, null)
	return st.copy() if st != null else null


func get_recent_province_activations() -> Array[Dictionary]:
	var dup: Array[Dictionary] = []
	for act: Dictionary in _recent_province_activations:
		dup.append(act.duplicate())
	return dup


## Evaluates pure geometric placement compatibility on the board, independent of player treasury or allowances.
func is_definition_placeable_on_board(player_id: int, definition_id: StringName,
		orientation: int = -1) -> bool:
	if _board == null or not _players.has(player_id):
		return false
	var definition: TileDefinition = _catalog.get_definition(definition_id)
	if definition == null or not definition.is_valid_definition():
		return false
	var test_player := PlayerState.new(player_id, _players[player_id].color, _players[player_id].gold)
	test_player.placement_allowance = 1
	var orientations := definition.get_allowed_orientations()
	if orientation >= 0:
		orientations = [orientation]
	var board_size: Vector2i = _board.get_size()
	for y: int in range(board_size.y):
		for x: int in range(board_size.x):
			var coords := Vector2i(x, y)
			if not _board.is_cell_occupied(coords):
				for candidate_orientation: int in orientations:
					if PlacementValidator.validate_placement(
							_board, test_player, coords, definition, _catalog, candidate_orientation).is_valid:
						return true
	return false


func has_placeable_tile_in_reserve(player_id: int) -> bool:
	var player: PlayerState = _players.get(player_id)
	if player == null or player.reserve.is_empty():
		return false
	var checked: Dictionary = {}
	for def_id: StringName in player.reserve:
		if checked.has(def_id):
			continue
		checked[def_id] = true
		if is_definition_placeable_on_board(player_id, def_id):
			return true
	return false


# --- Drawing Commands (Free selection, D070) ---

func resolve_draw_pick(player_id: int, expected_turn_id: int, proposal_index: int) -> bool:
	if _notifying or _state != State.PLAYER_TURN:
		return false
	if _turn_phase != TurnPhase.DRAW:
		return false
	if expected_turn_id != _turn_id or player_id != _active_player_id:
		return false
	if proposal_index < 0 or proposal_index >= _current_proposals.size():
		return false
	var player: PlayerState = _players[player_id]
	if player.is_reserve_full(get_reserve_capacity()):
		return false

	var chosen_id: StringName = _current_proposals[proposal_index]
	player.add_to_reserve(chosen_id, get_reserve_capacity())
	_current_proposals.clear()
	_turn_phase = TurnPhase.ACTIONS
	_notify_state_changed()
	return true


func resolve_draw_replace(player_id: int, expected_turn_id: int, proposal_index: int,
		discard_slot_index: int) -> bool:
	if _notifying or _state != State.PLAYER_TURN:
		return false
	if _turn_phase != TurnPhase.DRAW:
		return false
	if expected_turn_id != _turn_id or player_id != _active_player_id:
		return false
	if proposal_index < 0 or proposal_index >= _current_proposals.size():
		return false
	var player: PlayerState = _players[player_id]
	if not player.is_reserve_full(get_reserve_capacity()):
		return false
	if discard_slot_index < 0 or discard_slot_index >= player.reserve.size():
		return false

	var chosen_id: StringName = _current_proposals[proposal_index]
	player.replace_reserve_slot(discard_slot_index, chosen_id)
	_current_proposals.clear()
	_turn_phase = TurnPhase.ACTIONS
	_notify_state_changed()
	return true


func resolve_draw_skip(player_id: int, expected_turn_id: int) -> bool:
	if _notifying or _state != State.PLAYER_TURN:
		return false
	if _turn_phase != TurnPhase.DRAW:
		return false
	if expected_turn_id != _turn_id or player_id != _active_player_id:
		return false

	_current_proposals.clear()
	_turn_phase = TurnPhase.ACTIONS
	_notify_state_changed()
	return true


# Compatibility aliases for I03 APIs
func resolve_acquisition_pick(player_id: int, expected_turn_id: int, proposal_index: int) -> bool:
	return resolve_draw_pick(player_id, expected_turn_id, proposal_index)


func resolve_acquisition_replace(player_id: int, expected_turn_id: int, proposal_index: int,
		discard_slot_index: int) -> bool:
	return resolve_draw_replace(player_id, expected_turn_id, proposal_index, discard_slot_index)


func resolve_acquisition_skip(player_id: int, expected_turn_id: int) -> bool:
	return resolve_draw_skip(player_id, expected_turn_id)


# --- Placement Commands & Diagnostics (Paid construction, D077) ---

func get_placement_diagnostics_from_reserve(player_id: int, expected_turn_id: int, coords: Vector2i,
		slot_index: int, expected_revision: int, expected_definition_id: StringName = &"",
		orientation: int = 0) -> PlacementDiagnostics:
	var diag := PlacementDiagnostics.new()
	if _notifying:
		diag.not_reentrant = false
	if _state != State.PLAYER_TURN:
		diag.is_match_active = false
	if _turn_phase != TurnPhase.ACTIONS:
		diag.is_action_phase = false
	if expected_turn_id != _turn_id:
		diag.is_turn_valid = false
	if player_id != _active_player_id:
		diag.is_player_active = false

	var player: PlayerState = _players.get(player_id)
	diag.is_reserve_revision_valid = player != null and expected_revision == player.reserve_revision
	var definition: TileDefinition = null
	if player == null or slot_index < 0 or slot_index >= player.reserve.size():
		diag.is_definition_valid = false
	else:
		var def_id: StringName = player.reserve[slot_index]
		if expected_definition_id != &"" and def_id != expected_definition_id:
			diag.is_definition_valid = false
		else:
			definition = _catalog.get_definition(def_id)
			if definition == null or not definition.is_valid_definition() \
					or definition.placement_cost_gold < 0 or definition.placement_cost_military < 0 or definition.placement_cost_faith < 0:
				diag.is_definition_valid = false

	if player != null and definition != null:
		var cost_gold: int = definition.placement_cost_gold
		var cost_mil: int = definition.placement_cost_military
		var cost_faith: int = definition.placement_cost_faith

		diag.resource_costs[ResourceType.Type.GOLD] = cost_gold
		diag.resource_costs[ResourceType.Type.MILITARY] = cost_mil
		diag.resource_costs[ResourceType.Type.FAITH] = cost_faith

		if player.gold < cost_gold:
			diag.has_sufficient_gold = false
			diag.insufficient_resources.append(ResourceType.Type.GOLD)
			diag.missing_resources[ResourceType.Type.GOLD] = cost_gold - player.gold
		if player.military < cost_mil:
			diag.has_sufficient_military = false
			diag.insufficient_resources.append(ResourceType.Type.MILITARY)
			diag.missing_resources[ResourceType.Type.MILITARY] = cost_mil - player.military
		if player.faith < cost_faith:
			diag.has_sufficient_faith = false
			diag.insufficient_resources.append(ResourceType.Type.FAITH)
			diag.missing_resources[ResourceType.Type.FAITH] = cost_faith - player.faith

		diag.is_affordable = diag.has_sufficient_gold and diag.has_sufficient_military and diag.has_sufficient_faith

	if not diag.not_reentrant or not diag.is_match_active or not diag.is_action_phase \
			or not diag.is_turn_valid or not diag.is_player_active or not diag.is_definition_valid \
			or not diag.is_reserve_revision_valid:
		diag.is_valid = false
		return diag

	var validation_diag := PlacementValidator.validate_placement(_board, player, coords, definition, _catalog, orientation)
	validation_diag.has_sufficient_gold = diag.has_sufficient_gold
	validation_diag.has_sufficient_military = diag.has_sufficient_military
	validation_diag.has_sufficient_faith = diag.has_sufficient_faith
	validation_diag.is_affordable = diag.is_affordable
	validation_diag.insufficient_resources = diag.insufficient_resources.duplicate()
	validation_diag.resource_costs = diag.resource_costs.duplicate()
	validation_diag.missing_resources = diag.missing_resources.duplicate()

	if not validation_diag.is_affordable:
		validation_diag.is_valid = false
	return validation_diag


func can_place_from_reserve(player_id: int, expected_turn_id: int, coords: Vector2i,
		slot_index: int, expected_revision: int, expected_definition_id: StringName = &"",
		orientation: int = 0) -> bool:
	return get_placement_diagnostics_from_reserve(player_id, expected_turn_id, coords,
		slot_index, expected_revision, expected_definition_id, orientation).is_valid


func try_activate_offensive_ability(
	player_id: int,
	expected_turn_id: int,
	source_coords: Vector2i,
	target_coords: Vector2i,
	expected_revision: int = -1,
	expected_generation: int = -1
) -> bool:
	if _notifying or _state != State.PLAYER_TURN or _turn_phase != TurnPhase.ACTIONS:
		return false
	if expected_generation != -1 and expected_generation != _match_generation:
		return false
	if expected_turn_id != _turn_id or player_id != _active_player_id:
		return false
	if expected_revision != -1 and expected_revision != _board_revision:
		return false

	var player: PlayerState = _players.get(player_id)
	if player == null:
		return false

	var res: Dictionary = ConfrontationService.calculate_offensive_resolution(
		_board, player_id, source_coords, target_coords, _catalog
	)
	if not res.get("is_valid", false):
		return false

	var pillar: int = res.get("pillar", ResourceType.Type.MILITARY)
	var cost_mil: int = res.get("cost_military", 0)
	var cost_faith: int = res.get("cost_faith", 0)

	if pillar == ResourceType.Type.MILITARY and player.military < cost_mil:
		return false
	elif pillar == ResourceType.Type.FAITH and player.faith < cost_faith:
		return false

	# 1. Authoritative state mutations committed FIRST (Section 5)
	if pillar == ResourceType.Type.MILITARY:
		player.military -= cost_mil
	elif pillar == ResourceType.Type.FAITH:
		player.faith -= cost_faith

	var source_tile: TileInstance = _board.get_tile(source_coords)
	if source_tile != null:
		var def: TileDefinition = _catalog.get_definition(source_tile.definition_id)
		source_tile.offensive_cooldown_turns = def.offensive_cooldown_turns if def != null else 2

	var outcome: String = res.get("outcome", "")
	var is_destroyed: bool = (outcome == "destruction")
	var is_converted: bool = (outcome == "conversion")

	if is_destroyed:
		_board.remove_tile(target_coords)
		_recalculate_territory_and_provinces_after_mutation(target_coords)
		_check_territorial_elimination()
	elif is_converted:
		var prev_owner_id: int = res.get("target_owner_id", 0)
		_board.transfer_tile_ownership(target_coords, player_id)
		var target_tile: TileInstance = _board.get_tile(target_coords)
		if target_tile != null:
			var target_gauges := ConfrontationService.calculate_effective_max_gauges(_board, target_coords, _catalog)
			target_tile.religious_loyalty = target_gauges.max_loyalty
			target_tile.physical_integrity = mini(target_tile.physical_integrity, target_gauges.max_physical)
			var target_def: TileDefinition = _catalog.get_definition(target_tile.definition_id)
			if target_def != null and target_def.has_offensive_ability:
				target_tile.has_initial_attack_delay = true
				target_tile.offensive_cooldown_turns = 1
				target_tile.is_active_ability_locked = true
			if target_def != null and target_def.is_merchant:
				target_tile.purchase_allowance = 0
				target_tile.merchant_offers.clear()
		_recalculate_territory_and_provinces_after_mutation(target_coords)
		_check_territorial_elimination()
	else:
		var target_tile: TileInstance = _board.get_tile(target_coords)
		if target_tile != null:
			if pillar == ResourceType.Type.MILITARY:
				target_tile.physical_integrity = res.get("post_gauge", 0)
			elif pillar == ResourceType.Type.FAITH:
				target_tile.religious_loyalty = res.get("post_gauge", 0)

	_board_revision += 1

	# 2. Presentation notifications published under reentrancy lock (_notifying = true) (Section 5)
	_notifying = true
	tile_attacked.emit(source_coords, target_coords, pillar, res.get("actual_damage", 0), res)
	if is_destroyed:
		tile_destroyed.emit(
			target_coords,
			res.get("target_owner_id", 0),
			res.get("target_definition_id", &""),
			res.get("target_orientation", 0)
		)
	elif is_converted:
		tile_converted.emit(
			target_coords,
			res.get("target_owner_id", 0),
			player_id,
			res.get("target_definition_id", &"")
		)
	state_changed.emit()
	_notifying = false
	return true


func _recalculate_territory_and_provinces_after_mutation(mutated_coords: Vector2i) -> void:
	if _province_map != null:
		var prov_def: ProvinceDefinition = _province_map.get_province_at(mutated_coords)
		if prov_def != null and prov_def.id != &"":
			var new_state: ProvinceState = ProvinceService.evaluate_single_province_state(_board, prov_def)
			_province_states[prov_def.id] = new_state


func _check_territorial_elimination() -> void:
	if _state == State.MATCH_OVER:
		return

	var p1_tiles := _board.get_player_tiles(1)
	var p2_tiles := _board.get_player_tiles(2)

	if p1_tiles.is_empty():
		_winner_id = 2
		_is_territorial_victory = true
		_winner_victory_paths.clear()
		_state = State.MATCH_OVER
		_current_proposals.clear()
		player_eliminated.emit(1)
		territorial_victory.emit(2)
	elif p2_tiles.is_empty():
		_winner_id = 1
		_is_territorial_victory = true
		_winner_victory_paths.clear()
		_state = State.MATCH_OVER
		_current_proposals.clear()
		player_eliminated.emit(2)
		territorial_victory.emit(1)


func try_place_from_reserve(player_id: int, expected_turn_id: int, coords: Vector2i,
		slot_index: int, expected_revision: int, expected_definition_id: StringName = &"",
		orientation: int = 0) -> bool:
	if not can_place_from_reserve(player_id, expected_turn_id, coords, slot_index,
			expected_revision, expected_definition_id, orientation):
		return false
	var player: PlayerState = _players[player_id]
	var def_id: StringName = player.reserve[slot_index]
	var def: TileDefinition = _catalog.get_definition(def_id)
	if def == null:
		return false
	if player.gold < def.placement_cost_gold or player.military < def.placement_cost_military or player.faith < def.placement_cost_faith:
		return false

	var new_tile := TileInstance.new(def_id, player_id, coords, orientation)
	new_tile.placement_sequence = _next_placement_sequence
	new_tile.periodic_cycle_progress = 0

	var gauges := ConfrontationService.calculate_effective_max_gauges(_board, coords, _catalog)
	new_tile.physical_integrity = def.military_resistance + gauges.mil_prot
	new_tile.religious_loyalty = def.religious_resistance + gauges.rel_prot

	if not _board.place_tile(new_tile):
		return false
	_next_placement_sequence += 1

	if def.has_offensive_ability:
		new_tile.offensive_cooldown_turns = 1
		new_tile.has_initial_attack_delay = true

	_board_revision += 1

	if def.is_merchant:
		new_tile.purchase_allowance = 1
		new_tile.merchant_offers = _sample_merchant_offers(def)

	# Atomic multi-resource deduction (D140)
	player.gold -= def.placement_cost_gold
	player.military -= def.placement_cost_military
	player.faith -= def.placement_cost_faith
	player.remove_from_reserve(slot_index)
	player.placement_allowance -= 1

	# Province control and activation transition evaluation (D150, D151, D157)
	var newly_activated_records: Array[Dictionary] = []
	if _province_map != null:
		var new_states: Dictionary = ProvinceService.evaluate_province_states(_board, _province_map)
		var activated_pids: Array[StringName] = ProvinceService.detect_activation_transitions(_province_states, new_states)
		for pid: StringName in activated_pids:
			var prov: ProvinceDefinition = _province_map.get_province_by_id(pid)
			var pstate: ProvinceState = new_states[pid]
			var prev_st: ProvinceState = _province_states.get(pid, null)
			var prev_lifecycle: int = prev_st.lifecycle_state if prev_st != null else ProvinceState.LifecycleState.NEUTRAL
			var act_record: Dictionary = {
				"province_id": pid,
				"controller_id": pstate.controller_id,
				"triggering_cell": coords,
				"previous_lifecycle_state": prev_lifecycle,
				"resulting_lifecycle_state": pstate.lifecycle_state,
				"reward_gold": prov.reward_gold if prov != null else 0,
				"reward_military": prov.reward_military if prov != null else 0,
				"reward_faith": prov.reward_faith if prov != null else 0,
				"turn_id": _turn_id,
				"match_generation": _match_generation,
			}
			_recent_province_activations.append(act_record.duplicate(true))
			newly_activated_records.append(act_record.duplicate(true))
		# Commit authoritative state before notifying subscribers (Section 1)
		_province_states = new_states

	# Notification under reentrancy lock (_notifying = true)
	_notifying = true
	for act_record: Dictionary in newly_activated_records:
		province_activated.emit(act_record.duplicate(true))
	state_changed.emit()
	_notifying = false
	return true


func get_placement_diagnostics(player_id: int, expected_turn_id: int, coords: Vector2i,
		definition_id: StringName, orientation: int = 0) -> PlacementDiagnostics:
	var player: PlayerState = _players.get(player_id)
	var slot: int = player.reserve.find(definition_id) if player != null else -1
	return get_placement_diagnostics_from_reserve(player_id, expected_turn_id, coords, slot,
		get_reserve_revision(player_id), definition_id, orientation)


func can_place_tile(player_id: int, expected_turn_id: int, coords: Vector2i,
		definition_id: StringName, orientation: int = 0) -> bool:
	return get_placement_diagnostics(player_id, expected_turn_id, coords, definition_id, orientation).is_valid


## Transitional selection by definition. The caller must capture the revision at selection time.
func try_place_tile(player_id: int, expected_turn_id: int, coords: Vector2i,
		definition_id: StringName, expected_revision: int, orientation: int = 0) -> bool:
	var player: PlayerState = _players.get(player_id)
	var slot: int = player.reserve.find(definition_id) if player != null else -1
	return try_place_from_reserve(player_id, expected_turn_id, coords, slot, expected_revision, definition_id, orientation)


# --- End-of-Turn Resolution & Victory (D046, D047, D084, D093) ---

func begin_turn_resolution(expected_turn_id: int) -> ProductionService.ProductionResult:
	if _notifying or _state != State.PLAYER_TURN or _turn_phase != TurnPhase.ACTIONS:
		return null
	if expected_turn_id != _turn_id:
		return null

	_turn_phase = TurnPhase.RESOLUTION
	_resolution_turn_id = _turn_id

	var player: PlayerState = _players[_active_player_id]
	player.placement_allowance = 0

	var result: ProductionService.ProductionResult = ProductionService.calculate_turn_production(
		_board, player.id, player.gold, _config.victory_threshold_gold, _catalog,
		player.military, player.faith, _config.victory_threshold_military, _config.victory_threshold_faith,
		_province_map
	)
	player.gold = result.resulting_gold
	player.military = result.resulting_military
	player.faith = result.resulting_faith
	for coords: Vector2i in result.updated_cycle_progress:
		var tile: TileInstance = _board.get_tile(coords)
		if tile != null:
			tile.periodic_cycle_progress = result.updated_cycle_progress[coords]

	if result.is_victory:
		_winner_id = player.id
		_winner_victory_paths = result.victory_paths.duplicate()

	_resolution_result = result
	_notify_state_changed()
	return result.copy()


func complete_turn_resolution(expected_turn_id: int) -> bool:
	if _notifying or _state != State.PLAYER_TURN or _turn_phase != TurnPhase.RESOLUTION:
		return false
	if expected_turn_id != _turn_id or expected_turn_id != _resolution_turn_id:
		return false
	if _resolution_result == null:
		return false

	var was_victory: bool = _resolution_result.is_victory
	_resolution_turn_id = 0
	_resolution_result = null

	if was_victory:
		_state = State.MATCH_OVER
		_current_proposals.clear()
		_notify_state_changed()
		return true

	# Advance to next player
	if _active_player_id == 2:
		_active_player_id = 1
		_round_number += 1
	else:
		_active_player_id = 2

	_start_turn()
	_notify_state_changed()
	return true


## Synchronous presentation adapter executing begin and complete resolution sequentially.
func end_turn(expected_turn_id: int) -> bool:
	var res := begin_turn_resolution(expected_turn_id)
	if res == null:
		return false
	return complete_turn_resolution(expected_turn_id)


func _reset_match() -> void:
	_match_generation += 1
	_next_placement_sequence = 1
	_resolution_turn_id = 0
	_resolution_result = null
	_board = BoardState.new(Vector2i(_config.board_width, _config.board_height))
	_players = {
		1: PlayerState.new(1, Color("#2E68B2"), _config.starting_gold, _config.starting_military, _config.starting_faith),
		2: PlayerState.new(2, Color("#B22E2E"), _config.starting_gold, _config.starting_military, _config.starting_faith),
	}
	for player_id: int in _players:
		var coords: Vector2i = _config.get_initial_house_coords(player_id)
		var starting_house := TileInstance.new(TileCatalog.HOUSE_ID, player_id, coords)
		starting_house.placement_sequence = _next_placement_sequence
		_next_placement_sequence += 1

		var def := _catalog.get_definition(TileCatalog.HOUSE_ID)
		var gauges := ConfrontationService.calculate_effective_max_gauges(_board, coords, _catalog)
		starting_house.physical_integrity = def.military_resistance + gauges.mil_prot
		starting_house.religious_loyalty = def.religious_resistance + gauges.rel_prot

		_board.place_tile(starting_house)

	_recent_province_activations.clear()
	if _province_map != null:
		_province_states = ProvinceService.evaluate_province_states(_board, _province_map)
	else:
		_province_states.clear()

	_active_player_id = 1
	_winner_id = 0
	_winner_victory_paths.clear()
	_is_territorial_victory = false
	_board_revision = 0
	_round_number = 1
	_start_turn()
	_notify_state_changed()


func _start_turn() -> void:
	_turn_id += 1
	var player: PlayerState = _players[_active_player_id]
	player.placement_allowance = _config.max_placements_per_turn
	_state = State.PLAYER_TURN
	_turn_phase = TurnPhase.DRAW

	# Decrement offensive cooldowns strictly for the active player's placed tiles (D167, D168, D194)
	for tile: TileInstance in _board.get_player_tiles(_active_player_id):
		if tile.offensive_cooldown_turns > 0:
			tile.offensive_cooldown_turns -= 1
		tile.has_initial_attack_delay = false
		tile.is_active_ability_locked = false

	_generate_proposals()
	_renew_active_player_merchants()


## Uniform random sampling without replacement from all accessible definitions (D099).
func _generate_proposals() -> void:
	_current_proposals.clear()
	var all_defs: Array[TileDefinition] = _catalog.get_all_definitions()
	var all_ids: Array[StringName] = []
	for def: TileDefinition in all_defs:
		all_ids.append(def.id)

	if all_ids.is_empty():
		return

	var needed_count: int = mini(_config.proposal_count, all_ids.size())
	_current_proposals = _sample_without_replacement(all_ids, needed_count)


func _sample_without_replacement(pool: Array[StringName], count: int) -> Array[StringName]:
	var available: Array[StringName] = pool.duplicate()
	var result: Array[StringName] = []
	for i: int in range(mini(count, available.size())):
		var idx: int = _rng.randi_range(0, available.size() - 1)
		result.append(available[idx])
		available.remove_at(idx)
	return result


# --- Merchant Abilities & Transactions (D109–D128) ---

func get_merchant_offers(coords: Vector2i) -> Array[StringName]:
	var tile: TileInstance = _board.get_tile(coords)
	if tile == null:
		return []
	var def: TileDefinition = _catalog.get_definition(tile.definition_id)
	if def == null or not def.is_merchant:
		return []
	return tile.merchant_offers.duplicate()


func get_merchant_purchase_allowance(coords: Vector2i) -> int:
	var tile: TileInstance = _board.get_tile(coords)
	if tile == null:
		return 0
	var def: TileDefinition = _catalog.get_definition(tile.definition_id)
	if def == null or not def.is_merchant:
		return 0
	return tile.purchase_allowance


func is_merchant_connected(coords: Vector2i) -> bool:
	var tile: TileInstance = _board.get_tile(coords)
	if tile == null:
		return false
	var def: TileDefinition = _catalog.get_definition(tile.definition_id)
	if def == null or not def.is_merchant:
		return false
	return ProductionService.is_tile_condition_met(_board, coords, _catalog)


func is_merchant_eligible(coords: Vector2i) -> bool:
	var tile: TileInstance = _board.get_tile(coords)
	if tile == null or tile.owner_id != _active_player_id:
		return false
	var def: TileDefinition = _catalog.get_definition(tile.definition_id)
	if def == null or not def.is_merchant:
		return false
	if tile.purchase_allowance <= 0:
		return false
	return is_merchant_connected(coords)


func can_purchase_from_merchant(coords: Vector2i, definition_id: StringName) -> bool:
	if _notifying or _state != State.PLAYER_TURN or _turn_phase != TurnPhase.ACTIONS:
		return false
	if not is_merchant_eligible(coords):
		return false
	var tile: TileInstance = _board.get_tile(coords)
	if not (definition_id in tile.merchant_offers):
		return false
	var target_def: TileDefinition = _catalog.get_definition(definition_id)
	if target_def == null or not target_def.is_valid_definition() or target_def.purchase_price < 0:
		return false
	var player: PlayerState = _players.get(_active_player_id)
	if player == null or player.gold < target_def.purchase_price:
		return false
	return true


func try_purchase_from_merchant(
	coords: Vector2i,
	definition_id: StringName,
	expected_generation: int,
	expected_turn_id: int,
	expected_revision: int,
	replace_index: int = -1,
	player_id: int = -1
) -> bool:
	if _notifying or _state != State.PLAYER_TURN or _turn_phase != TurnPhase.ACTIONS:
		return false
	if expected_generation != _match_generation or expected_turn_id != _turn_id:
		return false
	if player_id != -1 and player_id != _active_player_id:
		return false

	var player: PlayerState = _players.get(_active_player_id)
	if player == null or player.reserve_revision != expected_revision:
		return false

	var tile: TileInstance = _board.get_tile(coords)
	if tile == null or tile.owner_id != _active_player_id:
		return false

	var merchant_def: TileDefinition = _catalog.get_definition(tile.definition_id)
	if merchant_def == null or not merchant_def.is_valid_definition() or not merchant_def.is_merchant:
		return false

	if tile.purchase_allowance <= 0:
		return false

	if not is_merchant_connected(coords):
		return false

	if not (definition_id in tile.merchant_offers):
		return false

	var target_def: TileDefinition = _catalog.get_definition(definition_id)
	if target_def == null or not target_def.is_valid_definition() or target_def.purchase_price < 0:
		return false

	if player.gold < target_def.purchase_price:
		return false

	var cap: int = get_reserve_capacity()
	var is_full: bool = player.is_reserve_full(cap)
	if is_full:
		if replace_index < 0 or replace_index >= player.reserve.size():
			return false
	else:
		if replace_index != -1:
			return false

	# Atomic state changes (D112)
	player.gold -= target_def.purchase_price
	tile.purchase_allowance = 0

	if is_full:
		player.replace_reserve_slot(replace_index, definition_id)
	else:
		player.add_to_reserve(definition_id, cap)

	_notifying = true
	merchant_purchase_completed.emit(_active_player_id, coords, definition_id, target_def.purchase_price)
	state_changed.emit()
	_notifying = false
	return true


func _renew_active_player_merchants() -> void:
	var player_tiles: Array[TileInstance] = _board.get_player_tiles(_active_player_id)
	player_tiles.sort_custom(func(a: TileInstance, b: TileInstance) -> bool:
		return a.placement_sequence < b.placement_sequence
	)
	for tile: TileInstance in player_tiles:
		var def: TileDefinition = _catalog.get_definition(tile.definition_id)
		if def != null and def.is_merchant:
			tile.purchase_allowance = 1
			tile.merchant_offers = _sample_merchant_offers(def)


func _sample_merchant_offers(merchant_def: TileDefinition) -> Array[StringName]:
	if merchant_def == null or not merchant_def.is_merchant:
		return []
	var pool: Array[StringName] = []
	for cat_id: StringName in merchant_def.merchant_catalog_ids:
		if _catalog.has_definition(cat_id) and not pool.has(cat_id):
			pool.append(cat_id)
	if pool.is_empty():
		return []
	var needed_count: int = mini(3, pool.size())
	return _sample_without_replacement(pool, needed_count)


func _notify_state_changed() -> void:
	_notifying = true
	state_changed.emit()
	_notifying = false
