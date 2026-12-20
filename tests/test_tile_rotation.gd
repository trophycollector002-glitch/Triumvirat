extends "res://tests/test_case.gd"


func test_production_orientation_matrix_and_texture_mapping() -> void:
	var catalog := TileCatalog.new()
	var matrix: Dictionary = {
		&"house": ["GGGG"],
		&"straight_road": ["GRGR", "RGRG"],
		&"road_curve": ["GRRG", "GGRR", "RGGR", "RRGG"],
		&"road_end": ["GGGR", "RGGG", "GRGG", "GGRG"],
		&"trading_post": ["GGRG"],
		&"bank": ["GGGG"],
		&"general_market": ["GGRG"],
		&"materials_merchant": ["RGRG"],
		&"merchants_guild": ["GRRR"],
		&"barracks": ["GGGG"],
		&"church": ["GGGG"],
	}
	assert_eq(catalog.get_all_definitions().size(), matrix.size())
	for id: StringName in matrix:
		var definition := catalog.get_definition(id)
		assert_not_null(definition)
		if definition == null:
			continue
		var count: int = matrix[id].size()
		assert_eq(definition.get_allowed_orientations(), range(count), String(id))
		for orientation: int in range(count):
			var expected: String = matrix[id][orientation]
			for direction: int in TileDefinition.DIRECTIONS:
				var edge := TileDefinition.EDGE_ROAD if expected[direction] == "R" else TileDefinition.EDGE_GRASS
				assert_eq(definition.get_edge(direction, orientation), edge, "%s %d/%d" % [id, orientation, direction])
			assert_eq(definition.next_orientation(orientation, 1), posmod(orientation + 1, count))
			assert_eq(definition.next_orientation(orientation, -1), posmod(orientation - 1, count))
			assert_true(load(definition.get_texture_path(orientation)) is Texture2D)
		for invalid: int in [-1, count, 4, 90]:
			assert_false(definition.allows_orientation(invalid))
			assert_eq(definition.get_edge(TileDefinition.Direction.NORTH, invalid), &"")


func test_catalog_rejects_bad_orientation_mappings() -> void:
	var catalog := TileCatalog.new()
	var definition := catalog.get_definition(&"straight_road").duplicate(true) as TileDefinition
	definition.id = &"invalid_rotation"
	for invalid: int in [-1, 0, 4]:
		definition.orientation_textures[invalid] = "res://assets/tiles/road_end_90.png"
		assert_false(definition.is_valid_definition())
		definition.orientation_textures.erase(invalid)
	definition.orientation_textures[2] = definition.get_texture_path(1)
	assert_false(definition.is_valid_definition())
	definition.orientation_textures[2] = definition.texture_path
	assert_false(definition.is_valid_definition())
	definition.orientation_textures[2] = ""
	assert_false(definition.is_valid_definition())
	definition.orientation_textures[2] = "res://assets/tiles/absent.png"
	catalog.register_definition(definition)
	assert_false(catalog.has_definition(definition.id))


func test_draw_compatibility_can_require_rotation_despite_zero_allowance_and_gold() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.board_width = 3
	config.board_height = 2
	assert_true(engine.initialize_match(config))
	# Only (1,1) can connect. Its North must be Road and its West must be Grass.
	engine._board.place_tile(TileInstance.new(&"house", 1, Vector2i(0, 1)))
	engine._board.place_tile(TileInstance.new(&"trading_post", 1, Vector2i(1, 0)))
	var straight := engine._catalog.get_definition(&"straight_road")
	straight.placement_cost = 4
	var player: PlayerState = engine._players[1]
	assert_eq(player.gold, 0)
	player.placement_allowance = 0
	assert_eq(engine.get_turn_phase(), MatchController.TurnPhase.DRAW)
	assert_true(engine.is_definition_placeable_on_board(1, straight.id))
	straight.orientation_textures.clear()
	assert_false(engine.is_definition_placeable_on_board(1, straight.id))


func test_rotated_placement_validates_every_occupied_cardinal_neighbor() -> void:
	var catalog := TileCatalog.new()
	var board := BoardState.new(Vector2i(3, 3))
	var player := PlayerState.new(1, Color.WHITE, 0)
	player.placement_allowance = 1
	board.place_tile(TileInstance.new(&"trading_post", 1, Vector2i(1, 0)))
	board.place_tile(TileInstance.new(&"house", 2, Vector2i(2, 1)))
	board.place_tile(TileInstance.new(&"straight_road", 2, Vector2i(1, 2), 1))
	board.place_tile(TileInstance.new(&"straight_road", 2, Vector2i(0, 1), 1))
	var straight := catalog.get_definition(&"straight_road")
	var target := Vector2i(1, 1)
	assert_true(PlacementValidator.validate_placement(board, player, target, straight, catalog, 1).is_valid)
	var horizontal := PlacementValidator.validate_placement(board, player, target, straight, catalog)
	assert_eq(horizontal.mismatched_directions, TileDefinition.DIRECTIONS)


func test_production_catalog_trading_post_from_real_draw_to_connected_income() -> void:
	var engine := MatchController.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 428
	engine.set_rng(rng)
	assert_true(engine.initialize_match(MatchConfig.new()))
	assert_eq(engine.get_all_tile_definitions().size(), 11)
	var post := Vector2i(1, 5)
	var road := post + Vector2i.DOWN

	# Earn the Trading Post's cost with the starting House under default rules.
	for round_index: int in range(4):
		_skip_and_end_turn(engine)
		_skip_and_end_turn(engine)
	assert_eq(engine.get_player(1).gold, 4)
	if not _pick_when_offered(engine, &"trading_post"):
		return
	var turn := engine.get_turn_id()
	var revision := engine.get_reserve_revision(1)
	var treasury := engine.get_player(1).gold
	assert_false(engine.try_place_from_reserve(1, turn, post, 0, revision, &"trading_post", 1))
	assert_true(engine.try_place_from_reserve(1, turn, post, 0, revision, &"trading_post"))
	assert_eq(engine.get_player(1).gold, treasury - 4)
	assert_false(engine.is_tile_condition_met(post))
	var disconnected := engine.begin_turn_resolution(turn)
	assert_eq(disconnected.credited_gold, 1, "Only the starting House produces")
	assert_eq(disconnected.gain_records.size(), 1)
	assert_true(engine.complete_turn_resolution(turn))
	_skip_and_end_turn(engine)

	if not _pick_when_offered(engine, &"straight_road"):
		return
	turn = engine.get_turn_id()
	revision = engine.get_reserve_revision(1)
	var before := engine.get_player(1)
	assert_eq(before.reserve, [&"straight_road"])
	var horizontal := engine.get_placement_diagnostics_from_reserve(1, turn, road, 0, revision)
	assert_eq(horizontal.mismatched_directions, [TileDefinition.Direction.NORTH])
	for rejected: int in [-1, 0, 2, 4]:
		assert_false(engine.try_place_from_reserve(1, turn, road, 0, revision, &"straight_road", rejected))
	assert_null(engine.get_tile(road))
	assert_eq(engine.get_player(1).gold, before.gold)
	assert_eq(engine.get_player(1).placement_allowance, before.placement_allowance)
	assert_eq(engine.get_player_reserve(1), before.reserve)
	assert_eq(engine.get_reserve_revision(1), revision)
	assert_true(engine.try_place_from_reserve(1, turn, road, 0, revision, &"straight_road", 1))
	assert_eq(engine.get_player_reserve(1), [])
	var snapshot := engine.get_tile(road)
	assert_eq(snapshot.orientation, 1)
	assert_eq(snapshot.placement_sequence, 4)
	snapshot.orientation = 0
	snapshot.placement_sequence = -1
	var list_snapshot: TileInstance = engine.get_player_tiles(1).back()
	list_snapshot.orientation = 0
	list_snapshot.periodic_cycle_progress = 3
	assert_eq(engine.get_tile(road).orientation, 1)
	assert_eq(engine.get_tile(road).placement_sequence, 4)
	assert_eq(engine.get_tile(road).periodic_cycle_progress, 0)
	assert_true(engine.is_tile_condition_met(post))
	var forecast := engine.forecast_turn_production(1)
	var connected := engine.begin_turn_resolution(turn)
	assert_eq(connected.credited_gold, 4)
	assert_eq(connected.gain_records.size(), 2)
	assert_eq(connected.gain_records.back(), {
		"coords": post, "player_id": 1, "resource_type": ResourceType.Type.GOLD,
		"tile_id": &"trading_post", "sequence": 3,
		"category": "ordinary", "is_interest": false, "gain": 3, "amount": 3,
	})
	assert_eq(connected.gain_records, forecast.gain_records)
	assert_eq(engine.get_player(1).gold, before.gold + 4)


func _pick_when_offered(engine: MatchController, definition_id: StringName) -> bool:
	for attempt: int in range(12):
		var index := engine.get_draw_proposals().find(definition_id)
		if index >= 0:
			var picked := engine.resolve_draw_pick(1, engine.get_turn_id(), index)
			assert_true(picked, String(definition_id))
			return picked
		_skip_and_end_turn(engine)
		_skip_and_end_turn(engine)
	assert_true(false, "Seeded draw must offer %s" % definition_id)
	return false


func _skip_and_end_turn(engine: MatchController) -> void:
	var turn := engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(engine.get_active_player_id(), turn))
	assert_true(engine.end_turn(turn))
