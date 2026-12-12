extends "res://tests/test_case.gd"


func test_valid_placement_in_each_direction() -> void:
	for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		var match_engine := MatchController.new()
		assert_true(match_engine.initialize_match(MatchConfig.new()))
		var turn_id: int = match_engine.get_turn_id()
		var anchor := Vector2i(0, 5)
		var player_id: int = 1
		if offset == Vector2i.LEFT:
			assert_true(match_engine.end_turn(turn_id))
			turn_id = match_engine.get_turn_id()
			anchor = Vector2i(11, 5)
			player_id = 2
		var target: Vector2i = anchor + offset
		assert_true(match_engine.can_place_tile(player_id, turn_id, target, &"house"), str(offset))
		assert_true(match_engine.try_place_tile(player_id, turn_id, target, &"house"), str(offset))
		var tile: TileInstance = match_engine.get_tile(target)
		assert_eq(tile.owner_id, player_id)
		assert_eq(tile.grid_coords, target)
		assert_eq(tile.definition_id, &"house")
		assert_eq(match_engine.get_player_tiles(player_id).size(), 2)


func test_friendly_neighbor_allows_placement_beside_enemy() -> void:
	var match_engine := MatchController.new()
	var config := MatchConfig.new()
	config.board_width = 3
	config.board_height = 1
	assert_true(match_engine.initialize_match(config))
	var target := Vector2i(1, 0)
	var turn_id: int = match_engine.get_turn_id()
	assert_eq(match_engine.get_tile(Vector2i.ZERO).owner_id, 1)
	assert_eq(match_engine.get_tile(Vector2i(2, 0)).owner_id, 2)
	assert_true(match_engine.can_place_tile(1, turn_id, target, &"house"))
	assert_true(match_engine.try_place_tile(1, turn_id, target, &"house"))
	assert_eq(match_engine.get_tile(target).owner_id, 1)


func test_rejected_commands_conserve_match_state() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()
	var targets: Array[Vector2i] = [
		Vector2i(1, 4), Vector2i(10, 5), Vector2i(0, 5), Vector2i(11, 5),
		Vector2i(-1, 5), Vector2i(12, 5), Vector2i(0, -1), Vector2i(0, 12),
	]
	for target: Vector2i in targets:
		_assert_rejected(match_engine, 1, turn_id, target, &"house")
	_assert_rejected(match_engine, 2, turn_id, Vector2i(10, 5), &"house")
	_assert_rejected(match_engine, 1, turn_id, Vector2i(1, 5), &"unknown")
	_assert_rejected(match_engine, 1, turn_id - 1, Vector2i(1, 5), &"house")


func test_placement_is_free_and_keeps_turn_open() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()
	var target := Vector2i(1, 5)
	assert_true(match_engine.can_place_tile(1, turn_id, target, &"house"))
	assert_true(match_engine.try_place_tile(1, turn_id, target, &"house"))
	assert_eq(_match_values(match_engine),
		[MatchController.State.PLAYER_TURN, 1, 1, turn_id, 0, 1, 0, 0, 0])
	assert_eq(match_engine.get_player_tiles(1).size(), 2)
	assert_eq(match_engine.get_player_tiles(2).size(), 1)
	_assert_rejected(match_engine, 1, turn_id, Vector2i(2, 5), &"house")


func _assert_rejected(match_engine: MatchController, player_id: int, turn_id: int,
		coords: Vector2i, tile_id: StringName) -> void:
	var before: Array = _match_values(match_engine)
	var owned_p1: Array[TileInstance] = match_engine.get_player_tiles(1)
	var owned_p2: Array[TileInstance] = match_engine.get_player_tiles(2)
	var label: String = "%s at %s for player %d (turn %d)" % [tile_id, coords, player_id, turn_id]
	assert_false(match_engine.can_place_tile(player_id, turn_id, coords, tile_id), label)
	assert_false(match_engine.try_place_tile(player_id, turn_id, coords, tile_id), label)
	assert_eq(_match_values(match_engine), before, label)
	assert_eq(match_engine.get_player_tiles(1), owned_p1, label)
	assert_eq(match_engine.get_player_tiles(2), owned_p2, label)


func _match_values(match_engine: MatchController) -> Array:
	var player_1: PlayerState = match_engine.get_player(1)
	var player_2: PlayerState = match_engine.get_player(2)
	return [
		match_engine.get_state(), match_engine.get_active_player_id(), match_engine.get_round_number(),
		match_engine.get_turn_id(), match_engine.get_winner_id(), player_1.gold, player_2.gold,
		player_1.placement_allowance, player_2.placement_allowance,
	]
