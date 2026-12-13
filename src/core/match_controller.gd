class_name MatchController
extends RefCounted

## Emitted once per accepted command, after all state changes have committed.
signal state_changed

enum State { UNINITIALIZED, PLAYER_TURN, MATCH_OVER }

const _MAX_GOLD: int = 9223372036854775807

var _state: State = State.UNINITIALIZED
var _config: MatchConfig
var _catalog := TileCatalog.new()
var _board: BoardState
var _players: Dictionary[int, PlayerState] = {}
var _active_player_id: int = 0
var _winner_id: int = 0
var _round_number: int = 0
var _turn_id: int = 0
var _notifying: bool = false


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


func get_state() -> State:
	return _state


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


## Returns a detached view of the player so UI updates cannot change the match.
func get_player(player_id: int) -> PlayerState:
	var player: PlayerState = _players.get(player_id)
	if player == null:
		return null
	var snapshot := PlayerState.new(player.id, player.color, player.gold)
	snapshot.placement_allowance = player.placement_allowance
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
	return get_placement_diagnostics(player_id, expected_turn_id, coords, definition_id).is_valid


func try_place_tile(player_id: int, expected_turn_id: int, coords: Vector2i,
		definition_id: StringName) -> bool:
	if not can_place_tile(player_id, expected_turn_id, coords, definition_id):
		return false
	if not _board.place_tile(TileInstance.new(definition_id, player_id, coords)):
		return false
	_players[player_id].placement_allowance -= 1
	_notify_state_changed()
	return true


func end_turn(expected_turn_id: int) -> bool:
	if _notifying or _state != State.PLAYER_TURN or expected_turn_id != _turn_id:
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
	else:
		_state = State.PLAYER_TURN


func _notify_state_changed() -> void:
	_notifying = true
	state_changed.emit()
	_notifying = false
