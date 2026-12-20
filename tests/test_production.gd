extends "res://tests/test_case.gd"


func test_six_tile_catalog_definitions_and_edges() -> void:
	var catalog := TileCatalog.new()
	var definitions: Array[TileDefinition] = catalog.get_all_definitions()
	assert_eq(definitions.size(), 11, "Catalog must contain exactly 11 registered definitions (D132)")
	assert_eq(definitions[0].id, &"house")
	assert_eq(definitions[1].id, &"straight_road")
	assert_eq(definitions[2].id, &"road_curve")
	assert_eq(definitions[3].id, &"road_end")
	assert_eq(definitions[4].id, &"trading_post")
	assert_eq(definitions[5].id, &"bank")
	assert_eq(definitions[6].id, &"general_market")
	assert_eq(definitions[7].id, &"materials_merchant")
	assert_eq(definitions[8].id, &"merchants_guild")
	assert_eq(definitions[9].id, &"barracks")
	assert_eq(definitions[10].id, &"church")

	var house: TileDefinition = catalog.get_definition(&"house")
	assert_not_null(house)
	assert_eq(house.id, &"house")
	assert_eq(house.display_name, "Maison")
	assert_eq(house.texture_path, "res://assets/tiles/house.png")
	assert_eq(house.base_gold_production, 1)
	assert_eq(house.placement_cost, 0)
	assert_eq(house.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(house.edge_east, TileDefinition.EDGE_GRASS)
	assert_eq(house.edge_south, TileDefinition.EDGE_GRASS)
	assert_eq(house.edge_west, TileDefinition.EDGE_GRASS)
	assert_false(house.requires_road_connection)
	assert_false(house.is_periodic)
	assert_true(house.is_valid_definition())

	var straight: TileDefinition = catalog.get_definition(&"straight_road")
	assert_not_null(straight)
	assert_eq(straight.id, &"straight_road")
	assert_eq(straight.display_name, "Route droite")
	assert_eq(straight.texture_path, "res://assets/tiles/straight_road.png")
	assert_eq(straight.base_gold_production, 0)
	assert_eq(straight.placement_cost, 0)
	assert_eq(straight.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(straight.edge_east, TileDefinition.EDGE_ROAD)
	assert_eq(straight.edge_south, TileDefinition.EDGE_GRASS)
	assert_eq(straight.edge_west, TileDefinition.EDGE_ROAD)
	assert_false(straight.requires_road_connection)
	assert_false(straight.is_periodic)
	assert_true(straight.is_valid_definition())

	var curve: TileDefinition = catalog.get_definition(&"road_curve")
	assert_not_null(curve)
	assert_eq(curve.id, &"road_curve")
	assert_eq(curve.display_name, "Virage")
	assert_eq(curve.texture_path, "res://assets/tiles/road_curve.png")
	assert_eq(curve.base_gold_production, 0)
	assert_eq(curve.placement_cost, 0)
	assert_eq(curve.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(curve.edge_east, TileDefinition.EDGE_ROAD)
	assert_eq(curve.edge_south, TileDefinition.EDGE_ROAD)
	assert_eq(curve.edge_west, TileDefinition.EDGE_GRASS)
	assert_false(curve.requires_road_connection)
	assert_false(curve.is_periodic)
	assert_true(curve.is_valid_definition())

	var end_tile: TileDefinition = catalog.get_definition(&"road_end")
	assert_not_null(end_tile)
	assert_eq(end_tile.id, &"road_end")
	assert_eq(end_tile.display_name, "Bout de route")
	assert_eq(end_tile.texture_path, "res://assets/tiles/road_end.png")
	assert_eq(end_tile.base_gold_production, 0)
	assert_eq(end_tile.placement_cost, 0)
	assert_eq(end_tile.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(end_tile.edge_east, TileDefinition.EDGE_GRASS)
	assert_eq(end_tile.edge_south, TileDefinition.EDGE_GRASS)
	assert_eq(end_tile.edge_west, TileDefinition.EDGE_ROAD)
	assert_false(end_tile.requires_road_connection)
	assert_false(end_tile.is_periodic)
	assert_true(end_tile.is_valid_definition())

	var trading_post: TileDefinition = catalog.get_definition(&"trading_post")
	assert_not_null(trading_post)
	assert_eq(trading_post.id, &"trading_post")
	assert_eq(trading_post.display_name, "Comptoir commercial")
	assert_eq(trading_post.placement_cost, 4)
	assert_eq(trading_post.base_gold_production, 3)
	assert_eq(trading_post.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(trading_post.edge_east, TileDefinition.EDGE_GRASS)
	assert_eq(trading_post.edge_south, TileDefinition.EDGE_ROAD)
	assert_eq(trading_post.edge_west, TileDefinition.EDGE_GRASS)
	assert_true(trading_post.requires_road_connection)
	assert_eq(trading_post.road_connection_edge, TileDefinition.Direction.SOUTH)
	assert_eq(trading_post.road_connection_ownership, TileDefinition.OwnershipMode.ANY)
	assert_false(trading_post.is_periodic)
	assert_true(trading_post.has_description())
	assert_true(trading_post.is_valid_definition())

	var bank: TileDefinition = catalog.get_definition(&"bank")
	assert_not_null(bank)
	assert_eq(bank.id, &"bank")
	assert_eq(bank.display_name, "Banque")
	assert_eq(bank.placement_cost, 8)
	assert_eq(bank.base_gold_production, 0)
	assert_eq(bank.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(bank.edge_east, TileDefinition.EDGE_GRASS)
	assert_eq(bank.edge_south, TileDefinition.EDGE_GRASS)
	assert_eq(bank.edge_west, TileDefinition.EDGE_GRASS)
	assert_false(bank.requires_road_connection)
	assert_true(bank.is_periodic)
	assert_eq(bank.periodic_cycle_turns, 3)
	assert_eq(bank.periodic_interest_rate_percent, 5)
	assert_true(bank.has_description())
	assert_true(bank.is_valid_definition())

	assert_null(catalog.get_definition(&""))
	assert_null(catalog.get_definition(&"unknown"))
	assert_false(catalog.has_definition(&"unknown"))
	assert_true(catalog.has_definition(&"house"))
	assert_true(catalog.has_definition(&"straight_road"))
	assert_true(catalog.has_definition(&"road_curve"))
	assert_true(catalog.has_definition(&"road_end"))
	assert_true(catalog.has_definition(&"trading_post"))
	assert_true(catalog.has_definition(&"bank"))
	assert_true(catalog.has_definition(&"general_market"))
	assert_true(catalog.has_definition(&"materials_merchant"))
	assert_true(catalog.has_definition(&"merchants_guild"))

	var market: TileDefinition = catalog.get_definition(&"general_market")
	assert_not_null(market)
	assert_eq(market.texture_path, "res://assets/tiles/general_market.png")
	assert_true(market.is_valid_definition())

	var materials: TileDefinition = catalog.get_definition(&"materials_merchant")
	assert_not_null(materials)
	assert_eq(materials.texture_path, "res://assets/tiles/materials_merchant.png")
	assert_true(materials.is_valid_definition())

	var guild: TileDefinition = catalog.get_definition(&"merchants_guild")
	assert_not_null(guild)
	assert_eq(guild.texture_path, "res://assets/tiles/merchants_guild.png")
	assert_true(guild.is_valid_definition())


func test_tile_definition_validation_and_accessors() -> void:
	var def := TileDefinition.new()
	assert_false(def.is_valid_definition(), "Empty definition must be invalid")
	def.id = &"custom"
	def.display_name = "Custom"
	def.texture_path = "res://custom.png"
	def.edge_north = TileDefinition.EDGE_GRASS
	def.edge_east = TileDefinition.EDGE_ROAD
	def.edge_south = TileDefinition.EDGE_GRASS
	def.edge_west = TileDefinition.EDGE_ROAD
	assert_true(def.is_valid_definition())

	# Negative placement cost rejected
	def.placement_cost = -1
	assert_false(def.is_valid_definition(), "Negative placement cost must be rejected")
	def.placement_cost = 0

	# Negative base production rejected
	def.base_gold_production = -1
	assert_false(def.is_valid_definition(), "Negative base production must be rejected")
	def.base_gold_production = 0

	# Periodic validation
	def.is_periodic = true
	def.periodic_cycle_turns = 0
	def.periodic_interest_rate_percent = 5
	assert_false(def.is_valid_definition(), "Periodic tile with 0 cycle turns must be rejected")
	def.periodic_cycle_turns = 3
	def.periodic_interest_rate_percent = 0
	assert_false(def.is_valid_definition(), "Periodic tile with 0 interest rate must be rejected")
	def.periodic_interest_rate_percent = 5
	assert_true(def.is_valid_definition())
	def.is_periodic = false

	# Road connection condition validation
	def.requires_road_connection = true
	def.road_connection_edge = TileDefinition.Direction.NORTH # North is GRASS on custom
	assert_false(def.is_valid_definition(), "Requiring road connection on a grass edge must be rejected")
	def.road_connection_edge = TileDefinition.Direction.EAST # East is ROAD
	assert_true(def.is_valid_definition())
	def.requires_road_connection = false

	assert_eq(def.get_edge(TileDefinition.Direction.NORTH), TileDefinition.EDGE_GRASS)
	assert_eq(def.get_edge(TileDefinition.Direction.EAST), TileDefinition.EDGE_ROAD)
	assert_eq(def.get_edge(TileDefinition.Direction.SOUTH), TileDefinition.EDGE_GRASS)
	assert_eq(def.get_edge(TileDefinition.Direction.WEST), TileDefinition.EDGE_ROAD)
	assert_eq(def.get_edge(-1), &"", "Invalid direction must return empty StringName")
	assert_eq(def.get_edge(99), &"", "Invalid direction must return empty StringName")

	def.edge_north = &"unsupported_edge"
	assert_false(def.is_valid_definition(), "Unsupported edge identifier must be rejected")
	assert_false(TileDefinition.is_valid_edge(&"unsupported_edge"))
	assert_true(TileDefinition.is_valid_edge(TileDefinition.EDGE_GRASS))
	assert_true(TileDefinition.is_valid_edge(TileDefinition.EDGE_ROAD))


func test_catalog_isolation_and_presentation_snapshot_protection() -> void:
	var catalog_1 := TileCatalog.new()
	var catalog_2 := TileCatalog.new()

	catalog_1.get_definition(&"house").base_gold_production = 99
	assert_eq(catalog_1.get_definition(&"house").base_gold_production, 99)
	assert_eq(catalog_2.get_definition(&"house").base_gold_production, 1, "Catalog instances must be isolated")

	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var snapshot: TileDefinition = match_engine.get_tile_definition(&"house")
	assert_not_null(snapshot)
	snapshot.base_gold_production = 77
	assert_eq(match_engine.get_tile_definition(&"house").base_gold_production, 1,
		"Mutating detached presentation snapshot must not alter authoritative catalog")

	var all_snapshots: Array[TileDefinition] = match_engine.get_all_tile_definitions()
	assert_eq(all_snapshots.size(), 11)
	all_snapshots[0].display_name = "Corrupted"
	assert_eq(match_engine.get_tile_definition(&"house").display_name, "Maison")


func test_trading_post_conditional_production() -> void:
	var board := BoardState.new(Vector2i(5, 5))
	var catalog := TileCatalog.new()
	var target := Vector2i(2, 2)
	var post_tile := TileInstance.new(&"trading_post", 1, target)
	post_tile.placement_sequence = 10
	assert_true(board.place_tile(post_tile))

	# 1. South neighbor is empty cell: Disconnected -> 0 production, condition false
	assert_false(ProductionService.is_tile_condition_met(board, target, catalog))
	var res: ProductionService.ProductionResult = ProductionService.calculate_turn_production(board, 1, 0, 100, catalog)
	assert_eq(res.credited_gold, 0)
	assert_eq(res.gain_records.size(), 0)

	# 2. South neighbor contains Grass tile (House at (2, 3)): Disconnected -> 0 production
	var house_south := TileInstance.new(&"house", 1, Vector2i(2, 3))
	assert_true(board.place_tile(house_south))
	assert_false(ProductionService.is_tile_condition_met(board, target, catalog))
	res = ProductionService.calculate_turn_production(board, 1, 0, 100, catalog)
	assert_eq(res.credited_gold, 1, "Only House produces +1; Trading Post produces 0")

	# Replace south neighbor with a Straight Road (East/West road, North/South grass):
	# Contacting edge is Grass -> Still disconnected!
	board._tiles.erase(Vector2i(2, 3))
	var road_ew := TileInstance.new(&"straight_road", 1, Vector2i(2, 3))
	assert_true(board.place_tile(road_ew))
	assert_false(ProductionService.is_tile_condition_met(board, target, catalog))

	# 3. A production Straight Road rotated to expose its North edge.
	board._tiles.erase(Vector2i(2, 3))

	# Friendly road connecting to South of Trading Post
	var friendly_road := TileInstance.new(&"straight_road", 1, Vector2i(2, 3), 1)
	friendly_road.placement_sequence = 11
	assert_true(board.place_tile(friendly_road))
	assert_true(ProductionService.is_tile_condition_met(board, target, catalog), "South road connection satisfied")
	res = ProductionService.calculate_turn_production(board, 1, 0, 100, catalog)
	assert_eq(res.credited_gold, 3, "Connected Trading Post produces +3 gold")
	assert_eq(res.gain_records.size(), 1)
	assert_eq(res.gain_records[0]["gain"], 3)
	assert_eq(res.gain_records[0]["tile_id"], &"trading_post")

	# 4. Opponent road connecting to South of Trading Post (ownership is ANY, D090)
	board._tiles.erase(Vector2i(2, 3))
	var opponent_road := TileInstance.new(&"straight_road", 2, Vector2i(2, 3), 1)
	opponent_road.placement_sequence = 12
	assert_true(board.place_tile(opponent_road))
	assert_true(ProductionService.is_tile_condition_met(board, target, catalog), "Opponent road connects under ANY ownership")
	res = ProductionService.calculate_turn_production(board, 1, 0, 100, catalog)
	assert_eq(res.credited_gold, 3)

	# 5. OwnershipMode filtering validation (OWN and OPPONENT)
	var own_post := catalog.get_definition(&"trading_post").duplicate() as TileDefinition
	own_post.id = &"own_only_post"
	own_post.road_connection_ownership = TileDefinition.OwnershipMode.OWN
	catalog.register_definition(own_post)
	board._tiles.erase(target)
	var own_post_tile := TileInstance.new(&"own_only_post", 1, target)
	assert_true(board.place_tile(own_post_tile))
	assert_false(ProductionService.is_tile_condition_met(board, target, catalog), "Opponent road fails OWN ownership mode")

	# 6. Ordinary tiles are never marked conditionally inactive
	assert_true(ProductionService.is_tile_condition_met(board, Vector2i(2, 3), catalog), "Roads are never conditionally inactive")
	var bank_tile := TileInstance.new(&"bank", 1, Vector2i(0, 0))
	assert_true(board.place_tile(bank_tile))
	assert_true(ProductionService.is_tile_condition_met(board, Vector2i(0, 0), catalog), "Banks are never conditionally inactive")


func test_bank_periodic_production_and_independent_cycles() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var p1: PlayerState = match_engine._players[1]
	p1.gold = 100 # Set 100 gold so 5% produces 5 gold on due turn

	# Add Bank to reserve and place it at (1, 5)
	p1.reserve = [&"bank"]
	var turn_id: int = match_engine.get_turn_id()
	assert_true(match_engine.resolve_draw_skip(1, turn_id))
	assert_true(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, match_engine.get_reserve_revision(1), &"bank"))
	var bank_tile: TileInstance = match_engine.get_tile(Vector2i(1, 5))
	assert_not_null(bank_tile)
	assert_eq(bank_tile.periodic_cycle_progress, 0, "Bank initializes cycle progress at 0 upon construction")

	# Owner resolution 1 (Turn 1): advances progress 0 -> 1, 0 interest
	var res: ProductionService.ProductionResult = match_engine.begin_turn_resolution(turn_id)
	var bank_coords := bank_tile.grid_coords
	bank_tile.periodic_cycle_progress = 99
	bank_tile.placement_sequence = 99
	assert_eq(match_engine.get_tile(bank_coords).placement_sequence, 3)
	assert_eq(match_engine.get_tile(bank_coords).periodic_cycle_progress, 1, "First owner resolution advances progress to 1")
	assert_eq(res.credited_gold, 1, "Only starting House produces +1; Bank produces 0 interest")
	assert_true(match_engine.complete_turn_resolution(turn_id))

	# Player 2 turn: Bank cycle must NOT advance during opponent turn
	turn_id = match_engine.get_turn_id()
	assert_eq(match_engine.get_active_player_id(), 2)
	assert_true(match_engine.resolve_draw_skip(2, turn_id))
	assert_true(match_engine.end_turn(turn_id))
	assert_eq(match_engine.get_tile(bank_coords).periodic_cycle_progress, 1, "Opponent resolution must not advance Bank cycle")

	# Owner resolution 2 (Turn 3 / Round 2): advances progress 1 -> 2, 0 interest
	turn_id = match_engine.get_turn_id()
	assert_eq(match_engine.get_active_player_id(), 1)
	assert_true(match_engine.resolve_draw_skip(1, turn_id))
	res = match_engine.begin_turn_resolution(turn_id)
	assert_eq(match_engine.get_tile(bank_coords).periodic_cycle_progress, 2, "Second owner resolution advances progress to 2")
	assert_eq(res.credited_gold, 1, "House produces 1; Bank produces 0 interest on turn 2")
	assert_true(match_engine.complete_turn_resolution(turn_id))

	# Opponent turn
	turn_id = match_engine.get_turn_id()
	assert_true(match_engine.resolve_draw_skip(2, turn_id))
	assert_true(match_engine.end_turn(turn_id))

	# Owner resolution 3 (Turn 5 / Round 3): DUE TURN!
	# Running treasury: P1 had 100 - 8 (bank cost) + 1 (T1) + 1 (T2) = 94 gold.
	# House produces +1 -> treasury = 95.
	# Bank 5% interest on 95: (95 * 5 + 50) / 100 = 525 / 100 = 5 gold!
	# Total credited: 1 + 5 = 6 gold. Treasury becomes 95 + 5 = 100.
	turn_id = match_engine.get_turn_id()
	assert_true(match_engine.resolve_draw_skip(1, turn_id))
	res = match_engine.begin_turn_resolution(turn_id)
	assert_eq(match_engine.get_tile(bank_coords).periodic_cycle_progress, 0, "Due Bank resets cycle progress to 0")
	assert_eq(res.credited_gold, 6)
	assert_eq(res.gain_records.size(), 2)
	assert_eq(res.gain_records[0]["category"], "ordinary")
	assert_eq(res.gain_records[0]["gain"], 1)
	assert_eq(res.gain_records[1]["category"], "interest")
	assert_eq(res.gain_records[1]["gain"], 5)
	assert_true(res.is_victory, "100 gold reached victory threshold")


func test_compound_interest_math_and_resolution_ordering() -> void:
	var board := BoardState.new(Vector2i(10, 10))
	var catalog := TileCatalog.new()

	# Test half-up rounding boundaries at 5% (D082):
	# (gold * 5 + 50) / 100
	var test_rounds: Dictionary = {
		9: 0,
		10: 1,
		29: 1,
		30: 2,
	}
	var bank_tile := TileInstance.new(&"bank", 1, Vector2i(0, 0))
	bank_tile.placement_sequence = 1
	bank_tile.periodic_cycle_progress = 2 # Will become 3 (due turn)
	assert_true(board.place_tile(bank_tile))

	for gold: int in test_rounds:
		var res: ProductionService.ProductionResult = ProductionService.calculate_turn_production(
			board, 1, gold, 1000, catalog
		)
		var expected_interest: int = test_rounds[gold]
		assert_eq(res.credited_gold, expected_interest, "At %d gold, 5%% interest must equal %d" % [gold, expected_interest])

	# Compounding test case 1:
	# Treasury after ordinary production: 35. Three due Banks at 5%.
	# Bank 1: 35 -> +2 -> 37
	# Bank 2: 37 -> +2 -> 39
	# Bank 3: 39 -> +2 -> 41
	board._tiles.erase(Vector2i(0, 0))
	var bank1 := TileInstance.new(&"bank", 1, Vector2i(1, 0))
	var bank2 := TileInstance.new(&"bank", 1, Vector2i(2, 0))
	var bank3 := TileInstance.new(&"bank", 1, Vector2i(3, 0))
	bank1.placement_sequence = 1
	bank2.placement_sequence = 2
	bank3.placement_sequence = 3
	bank1.periodic_cycle_progress = 2
	bank2.periodic_cycle_progress = 2
	bank3.periodic_cycle_progress = 2
	assert_true(board.place_tile(bank1))
	assert_true(board.place_tile(bank2))
	assert_true(board.place_tile(bank3))

	var res_35: ProductionService.ProductionResult = ProductionService.calculate_turn_production(
		board, 1, 35, 1000, catalog
	)
	assert_eq(res_35.credited_gold, 6, "35 gold + 2 + 2 + 2 = +6 gold total interest")
	assert_eq(res_35.resulting_gold, 41)
	assert_eq(res_35.gain_records.size(), 3)
	assert_eq(res_35.gain_records[0]["gain"], 2)
	assert_eq(res_35.gain_records[1]["gain"], 2)
	assert_eq(res_35.gain_records[2]["gain"], 2)

	# Compounding test case 2:
	# Treasury after ordinary production: 100. Three due Banks at 5%.
	# Bank 1: 100 -> +5 -> 105
	# Bank 2: 105 -> +5 -> 110
	# Bank 3: 110 -> +6 -> 116! (Compounding demonstrated: 110 * 5 + 50 = 600 / 100 = 6)
	var res_100: ProductionService.ProductionResult = ProductionService.calculate_turn_production(
		board, 1, 100, 1000, catalog
	)
	assert_eq(res_100.credited_gold, 16, "100 gold + 5 + 5 + 6 = +16 gold total interest")
	assert_eq(res_100.resulting_gold, 116)
	assert_eq(res_100.gain_records[0]["gain"], 5)
	assert_eq(res_100.gain_records[1]["gain"], 5)
	assert_eq(res_100.gain_records[2]["gain"], 6)

	# Due Bank with 0 interest still resets cycle
	var res_0: ProductionService.ProductionResult = ProductionService.calculate_turn_production(
		board, 1, 0, 1000, catalog
	)
	assert_eq(res_0.credited_gold, 0)
	assert_eq(res_0.gain_records.size(), 0, "No gain records for 0 gain")
	assert_eq(res_0.updated_cycle_progress[Vector2i(1, 0)], 0, "Cycle resets even with 0 interest")


func test_forecast_integrity_and_snapshot_protection() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()

	# Give player a Bank and a House
	match_engine._players[1].reserve = [&"house", &"bank"]
	assert_true(match_engine.resolve_draw_skip(1, turn_id))

	# Forecast before placement: 1 starting House produces 1 gold
	var forecast_1: ProductionService.ProductionResult = match_engine.forecast_turn_production(1)
	assert_not_null(forecast_1)
	assert_eq(forecast_1.starting_gold, 0)
	assert_eq(forecast_1.credited_gold, 1)
	assert_eq(forecast_1.resulting_gold, 1)
	assert_false(forecast_1.is_victory)

	# Calling forecast again causes ZERO mutation and returns identical result
	var forecast_2: ProductionService.ProductionResult = match_engine.forecast_turn_production(1)
	assert_eq(forecast_2.credited_gold, forecast_1.credited_gold)
	assert_eq(match_engine.get_player(1).gold, 0, "Forecast must not alter player gold")
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS, "Forecast must not alter turn phase")

	# Mutating forecast result does NOT alter domain state
	forecast_1.credited_gold = 9999
	forecast_1.resulting_gold = 9999
	forecast_1.is_victory = true
	var forecast_3: ProductionService.ProductionResult = match_engine.forecast_turn_production(1)
	assert_eq(forecast_3.credited_gold, 1, "Mutating returned forecast copy must not affect future forecasts")

	# Place House: forecast updates dynamically
	assert_true(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, match_engine.get_reserve_revision(1), &"house"))
	var forecast_after_placement: ProductionService.ProductionResult = match_engine.forecast_turn_production(1)
	assert_eq(forecast_after_placement.credited_gold, 2, "Forecast dynamically reflects newly placed House (D047)")

	# Resolution produces EXACTLY what was forecasted
	var actual_res: ProductionService.ProductionResult = match_engine.begin_turn_resolution(turn_id)
	assert_eq(actual_res.credited_gold, forecast_after_placement.credited_gold)
	assert_eq(actual_res.resulting_gold, forecast_after_placement.resulting_gold)
	assert_eq(match_engine.get_player(1).gold, 2)


func test_tile_textures_exist_and_have_exact_dimensions() -> void:
	assert_true(ResourceLoader.exists("res://assets/tiles/ground.png"), "Ground texture must exist")
	assert_true(ResourceLoader.exists("res://assets/tiles/house.png"), "House texture must exist")
	var ground_tex: Texture2D = load("res://assets/tiles/ground.png")
	var house_tex: Texture2D = load("res://assets/tiles/house.png")
	assert_not_null(ground_tex, "Ground texture must load")
	assert_not_null(house_tex, "House texture must load")
	assert_eq(ground_tex.get_width(), 128, "Ground texture width must be 128")
	assert_eq(ground_tex.get_height(), 128, "Ground texture height must be 128")
	assert_eq(house_tex.get_width(), 128, "House texture width must be 128")
	assert_eq(house_tex.get_height(), 128, "House texture height must be 128")


func test_road_textures_load_and_match_cardinal_contacts() -> void:
	var catalog := TileCatalog.new()
	var ground_texture: Texture2D = load("res://assets/tiles/ground.png")
	var ground: Image = ground_texture.get_image()
	var master_texture: Texture2D = load(catalog.get_definition(&"straight_road").texture_path)
	assert_not_null(master_texture, "Straight Road texture must load")
	if master_texture == null:
		return
	var master: Image = master_texture.get_image()
	var road_span: Array[int] = []
	for offset: int in range(48, 80):
		road_span.append(offset)

	for id: StringName in [&"straight_road", &"road_curve", &"road_end", &"trading_post", &"bank", &"general_market", &"materials_merchant", &"merchants_guild", &"barracks", &"church"]:
		var definition: TileDefinition = catalog.get_definition(id)
		assert_eq(definition.texture_path, "res://assets/tiles/%s.png" % id)
		var texture := load(definition.texture_path) as Texture2D
		assert_not_null(texture, str(id))
		if texture == null:
			continue
		var image: Image = texture.get_image()
		assert_eq(image.get_size(), Vector2i(128, 128), str(id))
		assert_eq(image.detect_alpha(), Image.ALPHA_NONE, str(id))
		for side: int in range(4):
			var changed_pixels: Array[int] = []
			var common_material: bool = true
			for offset: int in range(128):
				var border_points: Array[Vector2i] = [
					Vector2i(offset, 0), Vector2i(127, offset),
					Vector2i(offset, 127), Vector2i(0, offset),
				]
				var point: Vector2i = border_points[side]
				var pixel: Color = image.get_pixelv(point)
				if pixel != ground.get_pixelv(point):
					changed_pixels.append(offset)
				if offset >= 48 and offset < 80 and pixel != master.get_pixel(0, offset):
					common_material = false
			var has_road: bool = definition.get_edge(side) == TileDefinition.EDGE_ROAD
			var label: String = "%s, edge %d" % [id, side]
			assert_eq(changed_pixels, road_span if has_road else [], label)
			if has_road:
				assert_true(common_material, "Straight Road seam material for %s" % label)


func test_resource_icon_textures_load_with_transparency() -> void:
	for id: String in ["gold", "military", "faith"]:
		var texture := load("res://assets/icons/resources/%s.png" % id) as Texture2D
		assert_not_null(texture, id)
		if texture == null:
			continue
		var image := texture.get_image()
		assert_eq(image.get_size(), Vector2i(32, 32), id)
		assert_eq(image.get_pixel(0, 0).a, 0.0, id)
		assert_true(image.get_pixel(16, 16).a > 0.0, id)
