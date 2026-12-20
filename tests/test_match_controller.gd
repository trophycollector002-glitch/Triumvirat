extends "res://tests/test_case.gd"


func test_default_initialization() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	assert_eq(match_engine.get_board_size(), Vector2i(12, 12))
	assert_eq(match_engine.get_victory_gold_threshold(), 100)
	_assert_default_start(match_engine)
	assert_eq(match_engine.get_turn_id(), 1)
	assert_null(match_engine.get_player(0))
	assert_null(match_engine.get_player(3))
	assert_eq(match_engine.get_player(1).id, 1)
	assert_eq(match_engine.get_player(2).id, 2)
	assert_eq(match_engine.get_player(1).display_name, "Joueur 1")
	assert_eq(match_engine.get_player(2).display_name, "Joueur 2")
	assert_eq(match_engine.get_player(1).color, Color("#2E68B2"))
	assert_eq(match_engine.get_player(2).color, Color("#B22E2E"))
	assert_false(match_engine.initialize_match(MatchConfig.new()))
	assert_eq(match_engine.get_player(1).gold, 0)


func test_dimensions_and_config_snapshot() -> void:
	var match_engine := MatchController.new()
	var config := MatchConfig.new()
	config.board_width = 6
	config.board_height = 5
	config.starting_gold = 3
	config.max_placements_per_turn = 2
	config.victory_gold_threshold = 10
	assert_true(match_engine.initialize_match(config))
	assert_eq(match_engine.get_board_size(), Vector2i(6, 5))
	assert_eq(match_engine.get_tile(Vector2i(0, 2)).owner_id, 1)
	assert_eq(match_engine.get_tile(Vector2i(5, 2)).owner_id, 2)
	assert_eq(match_engine.get_player(1).gold, 3)
	assert_eq(match_engine.get_player(2).gold, 3)
	assert_eq(match_engine.get_player(1).placement_allowance, 2)

	config.board_width = 1
	config.starting_gold = 99
	config.max_placements_per_turn = 1
	config.victory_gold_threshold = 1
	match_engine.get_player(1).gold = 99
	match_engine.get_tile_definition(&"house").base_gold_production = 99
	assert_eq(match_engine.get_player(1).gold, 3)
	assert_eq(match_engine.get_tile_definition(&"house").base_gold_production, 1)
	assert_eq(match_engine.get_victory_gold_threshold(), 10)

	_resolve_actions(match_engine, &"house")
	_resolve_actions(match_engine, &"house")
	assert_true(match_engine.try_place_tile(1, match_engine.get_turn_id(), Vector2i(1, 2), &"house", match_engine.get_reserve_revision(1)))
	assert_true(match_engine.try_place_tile(1, match_engine.get_turn_id(), Vector2i(2, 2), &"house", match_engine.get_reserve_revision(1)))
	assert_eq(match_engine.get_player(1).placement_allowance, 0)
	assert_true(match_engine.restart_match())
	assert_eq(match_engine.get_board_size(), Vector2i(6, 5))
	assert_eq(match_engine.get_player(1).gold, 3)
	assert_eq(match_engine.get_player(2).gold, 3)
	assert_eq(match_engine.get_player(1).placement_allowance, 2)
	assert_eq(match_engine.get_victory_gold_threshold(), 10)


func test_invalid_config_and_uninitialized_commands() -> void:
	var match_engine := MatchController.new()
	var invalid_values: Dictionary[String, int] = {
		"board_width": 1, "board_height": 0, "starting_gold": -1,
		"victory_gold_threshold": 0, "max_placements_per_turn": 0,
	}
	for field: String in invalid_values:
		var config := MatchConfig.new()
		config.set(field, invalid_values[field])
		assert_false(match_engine.initialize_match(config), field)
	var oversized := MatchConfig.new()
	oversized.board_width = MatchConfig.MAX_BOARD_DIMENSION + 1
	assert_false(match_engine.initialize_match(oversized))
	assert_false(match_engine.initialize_match(null))
	assert_false(match_engine.restart_match())
	assert_false(match_engine.end_turn(0))
	assert_false(match_engine.can_place_tile(1, 0, Vector2i.ZERO, &"house"))
	assert_false(match_engine.try_place_tile(1, 0, Vector2i.ZERO, &"house", match_engine.get_reserve_revision(1)))
	assert_eq(match_engine.get_state(), MatchController.State.UNINITIALIZED)
	assert_eq(match_engine.get_board_size(), Vector2i.ZERO)
	assert_eq(match_engine.get_turn_id(), 0)
	assert_null(match_engine.get_player(1))
	assert_true(match_engine.initialize_match(MatchConfig.new()))


func test_turns_produce_once_and_reject_stale_commands() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var first_turn: int = match_engine.get_turn_id()

	# Turn 1: P1 starts with 0 gold. Places house at (1, 5) -> P1 has 2 houses.
	_resolve_actions(match_engine, &"house")
	assert_true(match_engine.try_place_tile(1, first_turn, Vector2i(1, 5), &"house", match_engine.get_reserve_revision(1)))
	assert_eq(match_engine.get_player(1).gold, 0)
	assert_true(match_engine.end_turn(first_turn)) # End of turn resolution credits +2 gold!

	var second_turn: int = match_engine.get_turn_id()
	assert_ne(second_turn, first_turn)
	assert_eq(match_engine.get_active_player_id(), 2)
	assert_eq(match_engine.get_round_number(), 1)
	assert_eq(match_engine.get_player(2).gold, 0, "P2 starts turn with 0 gold before resolution")
	assert_eq(match_engine.get_player(1).gold, 2, "P1 has 2 gold after turn 1 resolution")
	assert_false(match_engine.end_turn(first_turn), "Stale end_turn command must be rejected")
	assert_eq(match_engine.get_turn_id(), second_turn)

	# Turn 2: P2 places nothing and ends turn -> resolution credits +1 gold for P2!
	_resolve_actions(match_engine, &"")
	assert_true(match_engine.end_turn(second_turn))

	# Turn 3 (Round 2): P1 active with 2 gold
	assert_eq(match_engine.get_active_player_id(), 1)
	assert_eq(match_engine.get_round_number(), 2)
	assert_eq(match_engine.get_player(1).gold, 2)
	assert_eq(match_engine.get_player(2).gold, 1)
	assert_eq(match_engine.get_player(1).placement_allowance, 1)

	# P1 places nothing and ends turn -> resolution credits +2 gold -> P1 has 4 gold!
	_resolve_actions(match_engine, &"")
	assert_true(match_engine.end_turn(match_engine.get_turn_id()))
	assert_eq(match_engine.get_player(1).gold, 4)
	assert_eq(match_engine.get_player(2).gold, 1)


func test_notifications_expose_committed_state_and_reject_reentrant_commands() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var notifications: Array[Array] = []
	var callback := func() -> void:
		var turn_id: int = match_engine.get_turn_id()
		var player_id: int = match_engine.get_active_player_id()
		var target := Vector2i(10, 5)
		notifications.append([
			match_engine.get_state(), player_id, match_engine.get_player(player_id).gold,
			match_engine.can_place_tile(player_id, turn_id, target, &"house"),
			match_engine.end_turn(turn_id),
			match_engine.try_place_tile(player_id, turn_id, target, &"house", match_engine.get_reserve_revision(player_id)),
			match_engine.restart_match(),
		])
	_resolve_actions(match_engine, &"")
	match_engine.state_changed.connect(callback, CONNECT_ONE_SHOT)
	assert_true(match_engine.end_turn(match_engine.get_turn_id()))
	assert_eq(notifications, [[MatchController.State.PLAYER_TURN, 1, 1, false, false, false, false]])
	assert_null(match_engine.get_tile(Vector2i(10, 5)))
	assert_eq(match_engine.get_player(2).placement_allowance, 1)
	_resolve_actions(match_engine, &"house")
	assert_true(match_engine.can_place_tile(2, match_engine.get_turn_id(), Vector2i(10, 5), &"house"))
	assert_true(match_engine.end_turn(match_engine.get_turn_id()))
	assert_eq(match_engine.get_player(1).gold, 1)


func test_exact_threshold_victory_and_terminal_lock() -> void:
	var match_engine := MatchController.new()
	var config := MatchConfig.new()
	config.victory_gold_threshold = 2
	assert_true(match_engine.initialize_match(config))
	_resolve_actions(match_engine, &"house")
	assert_true(match_engine.try_place_tile(1, match_engine.get_turn_id(), Vector2i(1, 5), &"house", match_engine.get_reserve_revision(1)))
	# P1 placed house at (1, 5) -> owns 2 houses. Ends turn -> resolution adds 2 gold -> 2 >= 2 victory!
	assert_true(match_engine.end_turn(match_engine.get_turn_id()))
	_assert_terminal(match_engine, 1, 1, 2, 0, 2, 1)
	var turn_id: int = match_engine.get_turn_id()
	var allowance: int = match_engine.get_player(1).placement_allowance
	assert_false(match_engine.initialize_match(config))
	assert_false(match_engine.can_place_tile(1, turn_id, Vector2i(2, 5), &"house"))
	assert_false(match_engine.try_place_tile(1, turn_id, Vector2i(2, 5), &"house", match_engine.get_reserve_revision(1)))
	assert_false(match_engine.end_turn(turn_id))
	assert_eq(match_engine.get_turn_id(), turn_id)
	assert_eq(match_engine.get_player(1).placement_allowance, allowance)
	assert_null(match_engine.get_tile(Vector2i(2, 5)))
	_assert_terminal(match_engine, 1, 1, 2, 0, 2, 1)


func test_resolution_phase_evaluates_victory() -> void:
	var match_engine := MatchController.new()
	var config := MatchConfig.new()
	config.starting_gold = 1
	config.victory_gold_threshold = 2
	assert_true(match_engine.initialize_match(config))
	_resolve_actions(match_engine, &"")
	var turn_id: int = match_engine.get_turn_id()
	# Resolving P1 turn: 1 starting gold + 1 house = 2 gold >= 2 threshold!
	var res: ProductionService.ProductionResult = match_engine.begin_turn_resolution(turn_id)
	assert_not_null(res)
	assert_true(res.is_victory)
	assert_true(match_engine.complete_turn_resolution(turn_id))
	_assert_terminal(match_engine, 1, 1, 2, 1, 1, 1)


func test_configured_gold_cannot_wrap_negative() -> void:
	var match_engine := MatchController.new()
	var config := MatchConfig.new()
	config.starting_gold = ProductionService.MAX_TREASURY
	config.victory_gold_threshold = ProductionService.MAX_TREASURY
	assert_true(match_engine.initialize_match(config))
	_resolve_actions(match_engine, &"")
	assert_true(match_engine.end_turn(match_engine.get_turn_id()))
	assert_eq(match_engine.get_player(1).gold, ProductionService.MAX_TREASURY)
	assert_true(match_engine.get_player(1).gold >= 0)


func test_complete_match_and_restart_lifecycle() -> void:
	var match_engine := MatchController.new()
	var config := MatchConfig.new()
	config.victory_gold_threshold = 20
	assert_true(match_engine.initialize_match(config))
	_play_complete_match(match_engine, true)
	var old_turn: int = match_engine.get_turn_id()
	assert_true(match_engine.restart_match())
	_assert_default_start(match_engine)
	assert_ne(match_engine.get_turn_id(), old_turn)
	assert_false(match_engine.end_turn(old_turn))
	_play_complete_match(match_engine, false)


func test_complete_match_player_two_wins_on_independent_controller() -> void:
	var match_engine := MatchController.new()
	var config := MatchConfig.new()
	config.victory_gold_threshold = 20
	assert_true(match_engine.initialize_match(config))
	_play_complete_match(match_engine, false)


func _play_complete_match(match_engine: MatchController, both_build: bool) -> void:
	var p1_gold_start: Array[int] = [0, 2, 5, 9, 14]
	var p2_gold_start: Array[int] = [0, 2, 5, 9, 14]
	for round_index: int in range(5):
		assert_eq(match_engine.get_active_player_id(), 1)
		assert_eq(match_engine.get_round_number(), round_index + 1)
		var expected_gold: int = p1_gold_start[round_index] if both_build else round_index
		assert_eq(match_engine.get_player(1).gold, expected_gold)
		_resolve_actions(match_engine, &"house" if both_build else &"")
		if both_build:
			assert_true(match_engine.try_place_tile(1, match_engine.get_turn_id(),
				Vector2i(round_index + 1, 5), &"house", match_engine.get_reserve_revision(1)))
		assert_true(match_engine.end_turn(match_engine.get_turn_id()))

		if both_build and round_index == 4:
			# P1 reached 14 + 6 = 20 gold >= 20 threshold! Match is over at end of Round 5 Turn 1
			break

		assert_eq(match_engine.get_active_player_id(), 2)
		assert_eq(match_engine.get_round_number(), round_index + 1)
		assert_eq(match_engine.get_player(2).gold, p2_gold_start[round_index])
		_resolve_actions(match_engine, &"house")
		assert_true(match_engine.try_place_tile(2, match_engine.get_turn_id(),
			Vector2i(10 - round_index, 5), &"house", match_engine.get_reserve_revision(2)))
		assert_true(match_engine.end_turn(match_engine.get_turn_id()))

	if both_build:
		_assert_terminal(match_engine, 1, 5, 20, 14, 6, 5)
	else:
		_assert_terminal(match_engine, 2, 5, 5, 20, 1, 6)


func _resolve_actions(match_engine: MatchController, tile_id: StringName = &"house") -> void:
	var player_id: int = match_engine.get_active_player_id()
	var turn_id: int = match_engine.get_turn_id()
	if match_engine.get_turn_phase() == MatchController.TurnPhase.DRAW:
		assert_true(match_engine.resolve_draw_skip(player_id, turn_id))
	if tile_id != &"":
		assert_true(match_engine._players[player_id].add_to_reserve(tile_id, match_engine.get_reserve_capacity()))


func test_match_controller_diagnostics_and_catalog_enumeration() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()

	# Catalog enumeration
	var all_defs: Array[TileDefinition] = match_engine.get_all_tile_definitions()
	assert_eq(all_defs.size(), 11)
	assert_eq(all_defs[0].id, &"house")
	assert_eq(all_defs[1].id, &"straight_road")
	assert_eq(all_defs[2].id, &"road_curve")
	assert_eq(all_defs[3].id, &"road_end")
	assert_eq(all_defs[4].id, &"trading_post")
	assert_eq(all_defs[5].id, &"bank")
	assert_eq(all_defs[6].id, &"general_market")
	assert_eq(all_defs[7].id, &"materials_merchant")
	assert_eq(all_defs[8].id, &"merchants_guild")
	assert_eq(all_defs[9].id, &"barracks")
	assert_eq(all_defs[10].id, &"church")

	assert_true(match_engine.has_tile_definition(&"house"))
	assert_true(match_engine.has_tile_definition(&"straight_road"))
	assert_true(match_engine.has_tile_definition(&"road_curve"))
	assert_true(match_engine.has_tile_definition(&"barracks"))
	assert_true(match_engine.has_tile_definition(&"church"))
	assert_true(match_engine.has_tile_definition(&"road_end"))
	assert_true(match_engine.has_tile_definition(&"trading_post"))
	assert_true(match_engine.has_tile_definition(&"bank"))
	assert_true(match_engine.has_tile_definition(&"general_market"))
	assert_true(match_engine.has_tile_definition(&"materials_merchant"))
	assert_true(match_engine.has_tile_definition(&"merchants_guild"))
	assert_false(match_engine.has_tile_definition(&"unknown"))

	# Diagnostics queries
	_resolve_actions(match_engine)
	var diag: PlacementDiagnostics = match_engine.get_placement_diagnostics(1, turn_id, Vector2i(1, 5), &"house")
	assert_true(diag.is_valid)
	assert_true(diag.is_match_active)
	assert_true(diag.is_turn_valid)
	assert_true(diag.is_player_active)
	assert_true(diag.is_definition_valid)
	assert_true(diag.has_sufficient_gold)
	assert_true(diag.not_reentrant)

	# Inactive player
	diag = match_engine.get_placement_diagnostics(2, turn_id, Vector2i(10, 5), &"house")
	assert_false(diag.is_valid)
	assert_false(diag.is_player_active)

	# Stale turn
	diag = match_engine.get_placement_diagnostics(1, turn_id - 1, Vector2i(1, 5), &"house")
	assert_false(diag.is_valid)
	assert_false(diag.is_turn_valid)

	# Unknown definition
	diag = match_engine.get_placement_diagnostics(1, turn_id, Vector2i(1, 5), &"unknown")
	assert_false(diag.is_valid)
	assert_false(diag.is_definition_valid)

	# Diagnostics query must be read-only and return independent result
	diag.is_valid = true
	assert_false(match_engine.can_place_tile(1, turn_id, Vector2i(1, 5), &"unknown"))


func _assert_terminal(match_engine: MatchController, winner_id: int, round_number: int,
		gold_p1: int, gold_p2: int, tiles_p1: int, tiles_p2: int) -> void:
	assert_eq(match_engine.get_state(), MatchController.State.MATCH_OVER)
	assert_eq(match_engine.get_winner_id(), winner_id)
	assert_eq(match_engine.get_round_number(), round_number)
	assert_eq(match_engine.get_player(1).gold, gold_p1)
	assert_eq(match_engine.get_player(2).gold, gold_p2)
	assert_eq(match_engine.get_player_tiles(1).size(), tiles_p1)
	assert_eq(match_engine.get_player_tiles(2).size(), tiles_p2)


func _assert_default_start(match_engine: MatchController) -> void:
	assert_eq(match_engine.get_state(), MatchController.State.PLAYER_TURN)
	assert_eq(match_engine.get_winner_id(), 0)
	assert_eq(match_engine.get_round_number(), 1)
	assert_eq(match_engine.get_active_player_id(), 1)
	assert_eq(match_engine.get_player(1).gold, 0)
	assert_eq(match_engine.get_player(2).gold, 0)
	assert_eq(match_engine.get_player(1).placement_allowance, 1)
	assert_eq(match_engine.get_player(2).placement_allowance, 0)
	_assert_house_row(match_engine, 1, 1)


func _assert_house_row(match_engine: MatchController, tiles_p1: int, tiles_p2: int) -> void:
	var size: Vector2i = match_engine.get_board_size()
	var occupied: int = 0
	for y: int in range(size.y):
		for x: int in range(size.x):
			var tile: TileInstance = match_engine.get_tile(Vector2i(x, y))
			if tile != null:
				occupied += 1
				assert_eq(y, 5)
				assert_eq(tile.definition_id, &"house")
	assert_eq(occupied, tiles_p1 + tiles_p2)
	for x: int in range(tiles_p1):
		assert_eq(match_engine.get_tile(Vector2i(x, 5)).owner_id, 1)
	for x: int in range(size.x - tiles_p2, size.x):
		assert_eq(match_engine.get_tile(Vector2i(x, 5)).owner_id, 2)
