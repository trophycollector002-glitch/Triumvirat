class_name MatchController
extends RefCounted

## Emitted once per accepted command, after all state changes have committed.
signal state_changed

enum State { UNINITIALIZED, PLAYER_TURN, MATCH_OVER }
enum TurnPhase { ACQUISITION, ACTIONS }

const _MAX_GOLD: int = 9223372036854775807

var _state: State = State.UNINITIALIZED
var _turn_phase: TurnPhase = TurnPhase.ACQUISITION
var _config: MatchConfig
var _catalog := TileCatalog.new()
var _board: BoardState
var _players: Dictionary[int, PlayerState] = {}
var _active_player_id: int = 0
var _winner_id: int = 0
var _round_number: int = 0
var _turn_id: int = 0
var _notifying: bool = false
var _current_proposals: Array[StringName] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func initialize_match(config: MatchConfig) -> bool:
	if _state != State.UNINITIALIZED or config == null or not config.is_valid():
		return false
	_config = config.copy()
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


func get_round_number() -> int:
	return _round_number


func get_turn_id() -> int:
	return _turn_id


func get_victory_gold_threshold() -> int:
	return _config.victory_gold_threshold if _config != null else 0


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


func get_acquisition_proposals() -> Array[StringName]:
	return _current_proposals.duplicate()


## Returns a detached view of the player so UI updates cannot change the match.
func get_player(player_id: int) -> PlayerState:
	var player: PlayerState = _players.get(player_id)
	if player == null:
		return null
	var snapshot := PlayerState.new(player.id, player.color, player.gold)
	snapshot.placement_allowance = player.placement_allowance
	snapshot.reserve = player.get_reserve()
	return snapshot


func get_tile(coords: Vector2i) -> TileInstance:
	return _board.get_tile(coords) if _board != null else null


func get_player_tiles(player_id: int) -> Array[TileInstance]:
	return _board.get_player_tiles(player_id) if _board != null else []


func get_tile_definition(definition_id: StringName) -> TileDefinition:
	var definition: TileDefinition = _catalog.get_definition(definition_id)
	return definition.duplicate() if definition != null else null


func get_all_tile_definitions() -> Array[TileDefinition]:
	var result: Array[TileDefinition] = []
	for definition: TileDefinition in _catalog.get_all_definitions():
		result.append(definition.duplicate())
	return result


func has_tile_definition(definition_id: StringName) -> bool:
	return _catalog.has_definition(definition_id)


func is_definition_placeable_on_board(player_id: int, definition_id: StringName) -> bool:
	if _board == null or not _players.has(player_id):
		return false
	var definition: TileDefinition = _catalog.get_definition(definition_id)
	if definition == null or not definition.is_valid_definition():
		return false
	var test_player := PlayerState.new(player_id, _players[player_id].color, _players[player_id].gold)
	test_player.placement_allowance = 1
	var board_size: Vector2i = _board.get_size()
	for y: int in range(board_size.y):
		for x: int in range(board_size.x):
			var coords := Vector2i(x, y)
			if not _board.is_cell_occupied(coords):
				var diag := PlacementValidator.validate_placement(_board, test_player, coords, definition, _catalog)
				if diag.is_valid:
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


# --- Acquisition Commands ---

func resolve_acquisition_pick(player_id: int, expected_turn_id: int, proposal_index: int) -> bool:
	if _notifying or _state != State.PLAYER_TURN or _turn_phase != TurnPhase.ACQUISITION:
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


func resolve_acquisition_replace(player_id: int, expected_turn_id: int, proposal_index: int,
		discard_slot_index: int) -> bool:
	if _notifying or _state != State.PLAYER_TURN or _turn_phase != TurnPhase.ACQUISITION:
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


func resolve_acquisition_skip(player_id: int, expected_turn_id: int) -> bool:
	if _notifying or _state != State.PLAYER_TURN or _turn_phase != TurnPhase.ACQUISITION:
		return false
	if expected_turn_id != _turn_id or player_id != _active_player_id:
		return false

	_current_proposals.clear()
	_turn_phase = TurnPhase.ACTIONS
	_notify_state_changed()
	return true


# --- Placement Commands & Diagnostics ---

func get_placement_diagnostics_from_reserve(player_id: int, expected_turn_id: int, coords: Vector2i,
		slot_index: int, expected_definition_id: StringName = &"") -> PlacementDiagnostics:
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
	var definition: TileDefinition = null
	if player == null or slot_index < 0 or slot_index >= player.reserve.size():
		diag.is_definition_valid = false
	else:
		var def_id: StringName = player.reserve[slot_index]
		if expected_definition_id != &"" and def_id != expected_definition_id:
			diag.is_definition_valid = false
		else:
			definition = _catalog.get_definition(def_id)
			if definition == null or not definition.is_valid_definition():
				diag.is_definition_valid = false

	if not diag.not_reentrant or not diag.is_match_active or not diag.is_action_phase \
			or not diag.is_turn_valid or not diag.is_player_active or not diag.is_definition_valid:
		diag.is_valid = false
		return diag

	return PlacementValidator.validate_placement(_board, player, coords, definition, _catalog)


func can_place_from_reserve(player_id: int, expected_turn_id: int, coords: Vector2i,
		slot_index: int, expected_definition_id: StringName = &"") -> bool:
	return get_placement_diagnostics_from_reserve(player_id, expected_turn_id, coords,
		slot_index, expected_definition_id).is_valid


func try_place_from_reserve(player_id: int, expected_turn_id: int, coords: Vector2i,
		slot_index: int, expected_definition_id: StringName = &"") -> bool:
	if not can_place_from_reserve(player_id, expected_turn_id, coords, slot_index, expected_definition_id):
		return false
	var player: PlayerState = _players[player_id]
	var def_id: StringName = player.reserve[slot_index]
	if not _board.place_tile(TileInstance.new(def_id, player_id, coords)):
		return false
	player.remove_from_reserve(slot_index)
	player.placement_allowance -= 1
	_notify_state_changed()
	return true


func get_placement_diagnostics(player_id: int, expected_turn_id: int, coords: Vector2i,
		definition_id: StringName) -> PlacementDiagnostics:
	var diag := PlacementDiagnostics.new()
	if _notifying:
		diag.not_reentrant = false
	if _state != State.PLAYER_TURN:
		diag.is_match_active = false
	if expected_turn_id != _turn_id:
		diag.is_turn_valid = false
	if player_id != _active_player_id:
		diag.is_player_active = false

	var definition: TileDefinition = _catalog.get_definition(definition_id)
	if definition == null or not definition.is_valid_definition():
		diag.is_definition_valid = false

	if not diag.not_reentrant or not diag.is_match_active or not diag.is_turn_valid \
			or not diag.is_player_active or not diag.is_definition_valid:
		diag.is_valid = false
		return diag

	return PlacementValidator.validate_placement(_board, _players[player_id], coords, definition, _catalog)


func can_place_tile(player_id: int, expected_turn_id: int, coords: Vector2i,
		definition_id: StringName) -> bool:
	if _turn_phase != TurnPhase.ACTIONS:
		return false
	var player: PlayerState = _players.get(player_id)
	if player == null:
		return false
	var slot_index: int = player.reserve.find(definition_id)
	if slot_index == -1:
		return false
	return can_place_from_reserve(player_id, expected_turn_id, coords, slot_index, definition_id)


func try_place_tile(player_id: int, expected_turn_id: int, coords: Vector2i,
		definition_id: StringName) -> bool:
	if _turn_phase != TurnPhase.ACTIONS:
		return false
	var player: PlayerState = _players.get(player_id)
	if player == null:
		return false
	var slot_index: int = player.reserve.find(definition_id)
	if slot_index == -1:
		return false
	return try_place_from_reserve(player_id, expected_turn_id, coords, slot_index, definition_id)


func end_turn(expected_turn_id: int) -> bool:
	if _notifying or _state != State.PLAYER_TURN or expected_turn_id != _turn_id:
		return false
	if _turn_phase == TurnPhase.ACQUISITION:
		return false
	_players[_active_player_id].placement_allowance = 0
	if _active_player_id == 2:
		_active_player_id = 1
		_round_number += 1
	else:
		_active_player_id = 2
	_start_turn()
	_notify_state_changed()
	return true


func _reset_match() -> void:
	_board = BoardState.new(Vector2i(_config.board_width, _config.board_height))
	_players = {
		1: PlayerState.new(1, Color("#2E68B2"), _config.starting_gold),
		2: PlayerState.new(2, Color("#B22E2E"), _config.starting_gold),
	}
	for player_id: int in _players:
		var coords: Vector2i = _config.get_initial_house_coords(player_id)
		_board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, player_id, coords))
	_active_player_id = 1
	_winner_id = 0
	_round_number = 1
	_start_turn()
	_notify_state_changed()


func _start_turn() -> void:
	_turn_id += 1
	var player: PlayerState = _players[_active_player_id]
	player.placement_allowance = _config.max_placements_per_turn
	var production: int = ProductionService.calculate_turn_production(_board, player.id, _catalog)
	player.gold += mini(production, _MAX_GOLD - player.gold)
	if player.gold >= _config.victory_gold_threshold:
		_winner_id = player.id
		_state = State.MATCH_OVER
		_current_proposals.clear()
	else:
		_state = State.PLAYER_TURN
		_turn_phase = TurnPhase.ACQUISITION
		_generate_proposals()


func _generate_proposals() -> void:
	_current_proposals.clear()
	var all_defs: Array[TileDefinition] = _catalog.get_all_definitions()
	var all_ids: Array[StringName] = []
	for def: TileDefinition in all_defs:
		all_ids.append(def.id)

	if all_ids.is_empty():
		return

	var needed_count: int = mini(_config.proposal_count, all_ids.size())
	var player_has_placeable: bool = has_placeable_tile_in_reserve(_active_player_id)

	if not player_has_placeable:
		var placeable_ids: Array[StringName] = []
		var active_player: PlayerState = _players[_active_player_id]
		for def_id: StringName in all_ids:
			var def: TileDefinition = _catalog.get_definition(def_id)
			if def != null and def.placement_cost <= active_player.gold:
				if is_definition_placeable_on_board(_active_player_id, def_id):
					placeable_ids.append(def_id)

		if not placeable_ids.is_empty():
			var guaranteed_idx: int = _rng.randi_range(0, placeable_ids.size() - 1)
			var guaranteed_def: StringName = placeable_ids[guaranteed_idx]

			var remaining_pool: Array[StringName] = []
			for id: StringName in all_ids:
				if id != guaranteed_def:
					remaining_pool.append(id)

			var remaining_needed: int = needed_count - 1
			var sampled: Array[StringName] = _sample_without_replacement(remaining_pool, remaining_needed)
			var proposals: Array[StringName] = [guaranteed_def]
			proposals.append_array(sampled)
			_shuffle_array(proposals)
			_current_proposals = proposals
			return

	_current_proposals = _sample_without_replacement(all_ids, needed_count)


func _sample_without_replacement(pool: Array[StringName], count: int) -> Array[StringName]:
	var available: Array[StringName] = pool.duplicate()
	var result: Array[StringName] = []
	for i: int in range(mini(count, available.size())):
		var idx: int = _rng.randi_range(0, available.size() - 1)
		result.append(available[idx])
		available.remove_at(idx)
	return result


func _shuffle_array(arr: Array[StringName]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var temp: StringName = arr[i]
		arr[i] = arr[j]
		arr[j] = temp


func _notify_state_changed() -> void:
	_notifying = true
	state_changed.emit()
	_notifying = false
