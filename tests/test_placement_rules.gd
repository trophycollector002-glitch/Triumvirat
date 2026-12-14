extends "res://tests/test_case.gd"


func test_missing_or_invalid_connectivity_inputs_cannot_allow_placement() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	var catalog := TileCatalog.new()
	var player := PlayerState.new(1, Color.BLUE, 0)
	player.placement_allowance = 1
	assert_true(board.place_tile(TileInstance.new(&"house", 1, Vector2i.ZERO)))
	var target := Vector2i(1, 0)
	var house: TileDefinition = catalog.get_definition(&"house")
	assert_true(PlacementValidator.validate_placement(board, player, target, house, catalog).is_valid)
	assert_false(PlacementValidator.validate_placement(board, player, target, null, catalog).is_valid)
	assert_false(PlacementValidator.validate_placement(board, player, target, house, null).is_valid)
	assert_false(PlacementValidator.validate_placement(board, player, target, TileDefinition.new(), catalog).is_valid)
	assert_null(board.get_tile(target))
	assert_eq(player.placement_allowance, 1)


func test_valid_placement_in_each_direction() -> void:
	for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		var match_engine := MatchController.new()
		assert_true(match_engine.initialize_match(MatchConfig.new()))
		var turn_id: int = match_engine.get_turn_id()
		var anchor := Vector2i(0, 5)
		var player_id: int = 1
		_prepare_actions(match_engine, &"house")
		if offset == Vector2i.LEFT:
			assert_true(match_engine.end_turn(turn_id))
			turn_id = match_engine.get_turn_id()
			anchor = Vector2i(11, 5)
			player_id = 2
			_prepare_actions(match_engine, &"house")
		var target: Vector2i = anchor + offset
		assert_true(match_engine.can_place_tile(player_id, turn_id, target, &"house"), str(offset))
		assert_true(match_engine.try_place_tile(player_id, turn_id, target, &"house", match_engine.get_reserve_revision(player_id)), str(offset))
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
	_prepare_actions(match_engine, &"house")
	assert_eq(match_engine.get_tile(Vector2i.ZERO).owner_id, 1)
	assert_eq(match_engine.get_tile(Vector2i(2, 0)).owner_id, 2)
	assert_true(match_engine.can_place_tile(1, turn_id, target, &"house"))
	assert_true(match_engine.try_place_tile(1, turn_id, target, &"house", match_engine.get_reserve_revision(1)))
	assert_eq(match_engine.get_tile(target).owner_id, 1)


func test_rejected_commands_conserve_match_state() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()
	_prepare_actions(match_engine, &"house")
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
	_prepare_actions(match_engine, &"house")
	var target := Vector2i(1, 5)
	assert_true(match_engine.can_place_tile(1, turn_id, target, &"house"))
	assert_true(match_engine.try_place_tile(1, turn_id, target, &"house", match_engine.get_reserve_revision(1)))
	assert_eq(_match_values(match_engine),
		[MatchController.State.PLAYER_TURN, MatchController.TurnPhase.ACTIONS, 1, 1, turn_id, 0, 0, 0, 0, 0])
	assert_eq(match_engine.get_player_tiles(1).size(), 2)
	assert_eq(match_engine.get_player_tiles(2).size(), 1)
	_assert_rejected(match_engine, 1, turn_id, Vector2i(2, 5), &"house")


func test_edge_topology_constants_and_helpers() -> void:
	assert_eq(TileDefinition.Direction.NORTH, 0)
	assert_eq(TileDefinition.Direction.EAST, 1)
	assert_eq(TileDefinition.Direction.SOUTH, 2)
	assert_eq(TileDefinition.Direction.WEST, 3)

	assert_eq(TileDefinition.get_direction_offset(TileDefinition.Direction.NORTH), Vector2i(0, -1))
	assert_eq(TileDefinition.get_direction_offset(TileDefinition.Direction.EAST), Vector2i(1, 0))
	assert_eq(TileDefinition.get_direction_offset(TileDefinition.Direction.SOUTH), Vector2i(0, 1))
	assert_eq(TileDefinition.get_direction_offset(TileDefinition.Direction.WEST), Vector2i(-1, 0))
	assert_eq(TileDefinition.get_direction_offset(99), Vector2i.ZERO)

	assert_eq(TileDefinition.get_opposite_direction(TileDefinition.Direction.NORTH), TileDefinition.Direction.SOUTH)
	assert_eq(TileDefinition.get_opposite_direction(TileDefinition.Direction.EAST), TileDefinition.Direction.WEST)
	assert_eq(TileDefinition.get_opposite_direction(TileDefinition.Direction.SOUTH), TileDefinition.Direction.NORTH)
	assert_eq(TileDefinition.get_opposite_direction(TileDefinition.Direction.WEST), TileDefinition.Direction.EAST)
	assert_eq(TileDefinition.get_opposite_direction(-1), -1)


func test_edge_compatibility_homogeneous_and_heterogeneous() -> void:
	var catalog := TileCatalog.new()
	var house_def: TileDefinition = catalog.get_definition(&"house")
	var straight_def: TileDefinition = catalog.get_definition(&"straight_road")
	var curve_def: TileDefinition = catalog.get_definition(&"road_curve")
	var end_def: TileDefinition = catalog.get_definition(&"road_end")

	var board := BoardState.new(Vector2i(3, 3))
	var player := PlayerState.new(1, Color.BLUE, 10)
	player.placement_allowance = 1

	# Place House in center at (1, 1). Center House has all edges as Grass.
	assert_true(board.place_tile(TileInstance.new(&"house", 1, Vector2i(1, 1))))

	# North candidate at (1, 0): contacting edge is candidate's SOUTH, contacting neighbor's NORTH (Grass).
	# House at (1, 0): South is Grass == neighbor North (Grass) -> Valid
	var diag := PlacementValidator.validate_placement(board, player, Vector2i(1, 0), house_def, catalog)
	assert_true(diag.is_valid)
	assert_eq(diag.mismatched_directions.size(), 0)

	# Straight Road at (1, 0): South is Grass == neighbor North (Grass) -> Valid
	diag = PlacementValidator.validate_placement(board, player, Vector2i(1, 0), straight_def, catalog)
	assert_true(diag.is_valid)

	# Road Curve at (1, 0): South is Road != neighbor North (Grass) -> Invalid on SOUTH
	diag = PlacementValidator.validate_placement(board, player, Vector2i(1, 0), curve_def, catalog)
	assert_false(diag.is_valid)
	assert_eq(diag.mismatched_directions, [TileDefinition.Direction.SOUTH])

	# East candidate at (2, 1): contacting edge is candidate's WEST, contacting neighbor's EAST (Grass).
	# Straight Road at (2, 1): West is Road != neighbor East (Grass) -> Invalid on WEST
	diag = PlacementValidator.validate_placement(board, player, Vector2i(2, 1), straight_def, catalog)
	assert_false(diag.is_valid)
	assert_eq(diag.mismatched_directions, [TileDefinition.Direction.WEST])

	# Road Curve at (2, 1): West is Grass == neighbor East (Grass) -> Valid
	diag = PlacementValidator.validate_placement(board, player, Vector2i(2, 1), curve_def, catalog)
	assert_true(diag.is_valid)

	# Road End at (2, 1): West is Road != neighbor East (Grass) -> Invalid on WEST
	diag = PlacementValidator.validate_placement(board, player, Vector2i(2, 1), end_def, catalog)
	assert_false(diag.is_valid)
	assert_eq(diag.mismatched_directions, [TileDefinition.Direction.WEST])


func test_placement_diagnostics_multi_neighbor_and_mismatches() -> void:
	var catalog := TileCatalog.new()
	var board := BoardState.new(Vector2i(5, 5))
	var player := PlayerState.new(1, Color.BLUE, 10)
	player.placement_allowance = 1

	# Setup target at (2, 2).
	# Place Straight Road at (2, 1) (North neighbor): its South edge is Grass.
	# Place Straight Road at (1, 2) (West neighbor): its East edge is Road.
	assert_true(board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(2, 1))))
	assert_true(board.place_tile(TileInstance.new(&"straight_road", 2, Vector2i(1, 2)))) # Opponent tile!

	# Candidate at (2, 2) is Road Curve:
	# North is Grass (matches North neighbor South Grass).
	# West is Grass (mismatches West neighbor East Road).
	var curve_def: TileDefinition = catalog.get_definition(&"road_curve")
	var diag := PlacementValidator.validate_placement(board, player, Vector2i(2, 2), curve_def, catalog)
	assert_false(diag.is_valid, "Single mismatch must reject placement even if other edges match")
	assert_eq(diag.mismatched_directions, [TileDefinition.Direction.WEST],
		"Opponent neighbor mismatch must be detected and reported")

	# Candidate at (2, 2) is House:
	# North is Grass (matches North neighbor South Grass).
	# West is Grass (mismatches West neighbor East Road).
	var house_def: TileDefinition = catalog.get_definition(&"house")
	diag = PlacementValidator.validate_placement(board, player, Vector2i(2, 2), house_def, catalog)
	assert_false(diag.is_valid)
	assert_eq(diag.mismatched_directions, [TileDefinition.Direction.WEST])

	# Candidate at (2, 2) is Straight Road:
	# North is Grass (matches North neighbor South Grass).
	# West is Road (matches West neighbor East Road!).
	# East is Road (empty neighbor -> no constraint).
	# South is Grass (empty neighbor -> no constraint).
	var straight_def: TileDefinition = catalog.get_definition(&"straight_road")
	diag = PlacementValidator.validate_placement(board, player, Vector2i(2, 2), straight_def, catalog)
	assert_true(diag.is_valid, "Matches all occupied neighbors and has friendly North neighbor")
	assert_eq(diag.mismatched_directions.size(), 0)

	# Now place House at (2, 3) (South neighbor, South edge is Grass -> its North is Grass).
	assert_true(board.place_tile(TileInstance.new(&"house", 1, Vector2i(2, 3))))
	# And place Road Curve at (3, 2) (East neighbor): its West edge is Grass.
	assert_true(board.place_tile(TileInstance.new(&"road_curve", 1, Vector2i(3, 2))))

	# Now cell (2, 2) is surrounded on ALL 4 sides:
	# North (2, 1) South edge = Grass
	# East (3, 2) West edge = Grass
	# South (2, 3) North edge = Grass
	# West (1, 2) East edge = Road
	# Candidate Straight Road at (2, 2):
	# North: Grass == Grass (match)
	# East: Road != Grass (MISMATCH EAST!)
	# South: Grass == Grass (match)
	# West: Road == Road (match)
	diag = PlacementValidator.validate_placement(board, player, Vector2i(2, 2), straight_def, catalog)
	assert_false(diag.is_valid)
	assert_eq(diag.mismatched_directions, [TileDefinition.Direction.EAST])

	# Candidate with two mismatches: Road Curve at (2, 2)
	# North: Grass == Grass (match)
	# East: Road != Grass (MISMATCH EAST!)
	# South: Road != Grass (MISMATCH SOUTH!)
	# West: Grass != Road (MISMATCH WEST!)
	# Total 3 mismatches!
	diag = PlacementValidator.validate_placement(board, player, Vector2i(2, 2), curve_def, catalog)
	assert_false(diag.is_valid)
	assert_eq(diag.mismatched_directions.size(), 3, "Must collect all 3 mismatched directions")
	assert_true(TileDefinition.Direction.EAST in diag.mismatched_directions)
	assert_true(TileDefinition.Direction.SOUTH in diag.mismatched_directions)
	assert_true(TileDefinition.Direction.WEST in diag.mismatched_directions)


func test_diagnostics_preconditions_and_boundary_checks() -> void:
	var catalog := TileCatalog.new()
	var house_def: TileDefinition = catalog.get_definition(&"house")
	var board := BoardState.new(Vector2i(3, 3))
	var player := PlayerState.new(1, Color.BLUE, 10)
	player.placement_allowance = 1

	# Out of bounds
	var diag := PlacementValidator.validate_placement(board, player, Vector2i(-1, 0), house_def, catalog)
	assert_false(diag.is_valid)
	assert_false(diag.is_in_bounds)

	# Cell occupied
	assert_true(board.place_tile(TileInstance.new(&"house", 1, Vector2i(1, 1))))
	diag = PlacementValidator.validate_placement(board, player, Vector2i(1, 1), house_def, catalog)
	assert_false(diag.is_valid)
	assert_false(diag.is_empty)

	# Zero allowance
	player.placement_allowance = 0
	diag = PlacementValidator.validate_placement(board, player, Vector2i(1, 0), house_def, catalog)
	assert_false(diag.is_valid)
	assert_false(diag.has_allowance)
	player.placement_allowance = 1

	# Island placement (no friendly neighbor)
	var enemy_board := BoardState.new(Vector2i(3, 3))
	assert_true(enemy_board.place_tile(TileInstance.new(&"house", 2, Vector2i(1, 1)))) # Only enemy neighbor
	diag = PlacementValidator.validate_placement(enemy_board, player, Vector2i(1, 0), house_def, catalog)
	assert_false(diag.is_valid)
	assert_false(diag.has_friendly_neighbor, "Island beside enemy without friendly neighbor must be rejected")
	assert_eq(diag.mismatched_directions.size(), 0, "Edges matched, but friendly adjacency failed")

	# Diagnostics copy is independent
	var copy: PlacementDiagnostics = diag.copy()
	copy.is_valid = true
	assert_false(diag.is_valid)


func test_representative_legal_road_sequence_and_rejected_straight_road() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()

	# Player 1 initial House at (0, 5) with all edges Grass.
	assert_eq(match_engine.get_tile(Vector2i(0, 5)).owner_id, 1)

	# 1. Attempt to place Straight Road at (1, 5) East of (0, 5).
	# West edge of Straight Road is Road; East edge of House is Grass.
	# Must be REJECTED with WEST reported in mismatched directions.
	_prepare_actions(match_engine, &"straight_road")
	var diag: PlacementDiagnostics = match_engine.get_placement_diagnostics(1, turn_id, Vector2i(1, 5), &"straight_road")
	assert_false(diag.is_valid, "Straight Road East of House must be rejected")
	assert_eq(diag.mismatched_directions, [TileDefinition.Direction.WEST],
		"WEST contacting edge must be reported as mismatched")
	_assert_rejected(match_engine, 1, turn_id, Vector2i(1, 5), &"straight_road")

	# 2. Place Road Curve at (1, 5): West edge is Grass == House East (Grass). Valid!
	_prepare_actions(match_engine, &"road_curve")
	assert_true(match_engine.can_place_tile(1, turn_id, Vector2i(1, 5), &"road_curve"))
	assert_true(match_engine.try_place_tile(1, turn_id, Vector2i(1, 5), &"road_curve", match_engine.get_reserve_revision(1)))
	assert_eq(match_engine.get_tile(Vector2i(1, 5)).definition_id, &"road_curve")
	assert_eq(match_engine.get_tile(Vector2i(1, 5)).owner_id, 1)

	# Pass turn to Player 2, then back to Player 1
	assert_true(match_engine.end_turn(turn_id))
	turn_id = match_engine.get_turn_id()
	assert_eq(match_engine.get_active_player_id(), 2)
	_prepare_actions(match_engine, &"house")
	assert_true(match_engine.end_turn(turn_id))
	turn_id = match_engine.get_turn_id()
	assert_eq(match_engine.get_active_player_id(), 1)

	# 3. Place Straight Road at (2, 5): West edge is Road == Road Curve East (Road). Valid!
	_prepare_actions(match_engine, &"straight_road")
	assert_true(match_engine.can_place_tile(1, turn_id, Vector2i(2, 5), &"straight_road"))
	assert_true(match_engine.try_place_tile(1, turn_id, Vector2i(2, 5), &"straight_road", match_engine.get_reserve_revision(1)))
	assert_eq(match_engine.get_tile(Vector2i(2, 5)).definition_id, &"straight_road")
	assert_eq(match_engine.get_tile(Vector2i(2, 5)).owner_id, 1)

	# Pass turn to Player 2, then back to Player 1
	assert_true(match_engine.end_turn(turn_id))
	turn_id = match_engine.get_turn_id()
	_prepare_actions(match_engine, &"house")
	assert_true(match_engine.end_turn(turn_id))
	turn_id = match_engine.get_turn_id()

	# 4. Place Road End at (3, 5): West edge is Road == Straight Road East (Road). Valid!
	_prepare_actions(match_engine, &"road_end")
	assert_true(match_engine.can_place_tile(1, turn_id, Vector2i(3, 5), &"road_end"))
	assert_true(match_engine.try_place_tile(1, turn_id, Vector2i(3, 5), &"road_end", match_engine.get_reserve_revision(1)))
	assert_eq(match_engine.get_tile(Vector2i(3, 5)).definition_id, &"road_end")
	assert_eq(match_engine.get_tile(Vector2i(3, 5)).owner_id, 1)

	# Pass turn to Player 2, then back to Player 1
	assert_true(match_engine.end_turn(turn_id))
	turn_id = match_engine.get_turn_id()
	_prepare_actions(match_engine, &"house")
	assert_true(match_engine.end_turn(turn_id))
	turn_id = match_engine.get_turn_id()

	# 5. Place House at (4, 5): West edge is Grass == Road End East (Grass). Valid!
	_prepare_actions(match_engine, &"house")
	assert_true(match_engine.can_place_tile(1, turn_id, Vector2i(4, 5), &"house"))
	assert_true(match_engine.try_place_tile(1, turn_id, Vector2i(4, 5), &"house", match_engine.get_reserve_revision(1)))
	assert_eq(match_engine.get_tile(Vector2i(4, 5)).definition_id, &"house")
	assert_eq(match_engine.get_tile(Vector2i(4, 5)).owner_id, 1)

	# Player 1 now owns 5 connected tiles: House, Road Curve, Straight Road, Road End, House!
	assert_eq(match_engine.get_player_tiles(1).size(), 5)


func _prepare_actions(match_engine: MatchController, tile_id: StringName = &"house") -> void:
	var player_id: int = match_engine.get_active_player_id()
	var turn_id: int = match_engine.get_turn_id()
	if match_engine.get_turn_phase() == MatchController.TurnPhase.ACQUISITION:
		assert_true(match_engine.resolve_acquisition_skip(player_id, turn_id))
	assert_true(match_engine._players[player_id].add_to_reserve(tile_id, match_engine.get_reserve_capacity()))


func _assert_rejected(match_engine: MatchController, player_id: int, turn_id: int,
		coords: Vector2i, tile_id: StringName) -> void:
	var before: Array = _match_values(match_engine)
	var owned_p1 := _tile_values(match_engine.get_player_tiles(1))
	var owned_p2 := _tile_values(match_engine.get_player_tiles(2))
	var label: String = "%s at %s for player %d (turn %d)" % [tile_id, coords, player_id, turn_id]
	assert_false(match_engine.can_place_tile(player_id, turn_id, coords, tile_id), label)
	assert_false(match_engine.try_place_tile(player_id, turn_id, coords, tile_id, match_engine.get_reserve_revision(player_id)), label)
	assert_eq(_match_values(match_engine), before, label)
	assert_eq(_tile_values(match_engine.get_player_tiles(1)), owned_p1, label)
	assert_eq(_tile_values(match_engine.get_player_tiles(2)), owned_p2, label)


func _tile_values(tiles: Array[TileInstance]) -> Array:
	var values: Array = []
	for tile: TileInstance in tiles:
		values.append([tile.definition_id, tile.owner_id, tile.grid_coords, tile.orientation,
			tile.placement_sequence, tile.periodic_cycle_progress])
	return values


func _match_values(match_engine: MatchController) -> Array:
	var player_1: PlayerState = match_engine.get_player(1)
	var player_2: PlayerState = match_engine.get_player(2)
	return [
		match_engine.get_state(), match_engine.get_turn_phase(), match_engine.get_active_player_id(), match_engine.get_round_number(),
		match_engine.get_turn_id(), match_engine.get_winner_id(), player_1.gold, player_2.gold,
		player_1.placement_allowance, player_2.placement_allowance,
	]
