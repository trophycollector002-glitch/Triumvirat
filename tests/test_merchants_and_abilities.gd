extends "res://tests/test_case.gd"


func test_nine_tile_catalog_integrity_and_merchant_metadata() -> void:
	var catalog := TileCatalog.new()
	var definitions: Array[TileDefinition] = catalog.get_all_definitions()
	assert_eq(definitions.size(), 11, "Production catalog must register exactly 11 definitions (D132)")
	assert_true(catalog.is_catalog_valid(), "All catalog references must be valid")

	var expected_ids: Array[StringName] = [
		&"house", &"straight_road", &"road_curve", &"road_end",
		&"trading_post", &"bank",
		&"general_market", &"materials_merchant", &"merchants_guild",
		&"barracks", &"church"
	]
	for i: int in range(expected_ids.size()):
		assert_eq(definitions[i].id, expected_ids[i])

	# Test purchase prices (D123, D136) and placement costs (D122, D133)
	var expected_pricing: Dictionary = {
		&"house": {"purchase": 2, "placement": 0, "prod": 1, "merchant": false},
		&"straight_road": {"purchase": 1, "placement": 0, "prod": 0, "merchant": false},
		&"road_curve": {"purchase": 1, "placement": 0, "prod": 0, "merchant": false},
		&"road_end": {"purchase": 1, "placement": 0, "prod": 0, "merchant": false},
		&"trading_post": {"purchase": 2, "placement": 4, "prod": 3, "merchant": false},
		&"bank": {"purchase": 3, "placement": 8, "prod": 0, "merchant": false},
		&"general_market": {"purchase": 2, "placement": 4, "prod": 0, "merchant": true},
		&"materials_merchant": {"purchase": 2, "placement": 3, "prod": 0, "merchant": true},
		&"merchants_guild": {"purchase": 3, "placement": 6, "prod": 2, "merchant": true},
		&"barracks": {"purchase": 2, "placement": 3, "prod": 0, "merchant": false},
		&"church": {"purchase": 2, "placement": 3, "prod": 0, "merchant": false},
	}
	for id: StringName in expected_pricing:
		var def := catalog.get_definition(id)
		assert_not_null(def, String(id))
		assert_eq(def.purchase_price, expected_pricing[id]["purchase"], "%s purchase price" % id)
		assert_eq(def.placement_cost, expected_pricing[id]["placement"], "%s placement cost" % id)
		assert_eq(def.base_gold_production, expected_pricing[id]["prod"], "%s base gold production" % id)
		assert_eq(def.is_merchant, expected_pricing[id]["merchant"], "%s is_merchant flag" % id)
		assert_true(def.is_valid_definition(), "%s definition validation" % id)

	# Test merchant catalogs (D114, D135)
	var market := catalog.get_definition(&"general_market")
	assert_eq(market.merchant_catalog_ids.size(), 11)
	for id: StringName in expected_ids:
		assert_true(market.merchant_catalog_ids.has(id))
	assert_eq(catalog.get_merchant_catalog(&"general_market").size(), 11)

	var materials := catalog.get_definition(&"materials_merchant")
	assert_eq(materials.merchant_catalog_ids, [&"straight_road", &"road_curve", &"road_end"])
	assert_eq(catalog.get_merchant_catalog(&"materials_merchant").size(), 3)

	var guild := catalog.get_definition(&"merchants_guild")
	assert_eq(guild.merchant_catalog_ids, [&"house", &"trading_post", &"bank"])
	assert_eq(catalog.get_merchant_catalog(&"merchants_guild").size(), 3)

	# Test fixed orientations (D120)
	assert_eq(market.get_allowed_orientations(), [0])
	assert_eq(materials.get_allowed_orientations(), [0])
	assert_eq(guild.get_allowed_orientations(), [0])

	# Test topologies (D118)
	assert_eq(market.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(market.edge_east, TileDefinition.EDGE_GRASS)
	assert_eq(market.edge_south, TileDefinition.EDGE_ROAD)
	assert_eq(market.edge_west, TileDefinition.EDGE_GRASS)

	assert_eq(materials.edge_north, TileDefinition.EDGE_ROAD)
	assert_eq(materials.edge_east, TileDefinition.EDGE_GRASS)
	assert_eq(materials.edge_south, TileDefinition.EDGE_ROAD)
	assert_eq(materials.edge_west, TileDefinition.EDGE_GRASS)

	assert_eq(guild.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(guild.edge_east, TileDefinition.EDGE_ROAD)
	assert_eq(guild.edge_south, TileDefinition.EDGE_ROAD)
	assert_eq(guild.edge_west, TileDefinition.EDGE_ROAD)


func test_definition_validation_rejects_invalid_merchant_and_pricing_data() -> void:
	var def := TileDefinition.new()
	def.id = &"test_merchant"
	def.display_name = "Test Merchant"
	def.texture_path = "res://assets/tiles/house.png"
	def.purchase_price = 2
	def.is_merchant = true
	def.requires_road_connection = true
	def.edge_south = TileDefinition.EDGE_ROAD
	def.road_connection_edges = [TileDefinition.Direction.SOUTH]
	def.merchant_catalog_ids = [&"house", &"bank"]
	assert_true(def.is_valid_definition())

	# Negative purchase price
	def.purchase_price = -1
	assert_false(def.is_valid_definition())
	def.purchase_price = 2

	# Merchant with empty catalog
	def.merchant_catalog_ids = []
	assert_false(def.is_valid_definition())

	# Merchant with duplicate catalog entries
	def.merchant_catalog_ids = [&"house", &"house"]
	assert_false(def.is_valid_definition())
	def.merchant_catalog_ids = [&"house", &"bank"]

	# Non-merchant with catalog entries
	def.is_merchant = false
	assert_false(def.is_valid_definition())
	def.is_merchant = true

	# Invalid edge direction in road_connection_edges
	def.road_connection_edges = [99]
	assert_false(def.is_valid_definition())

	# Candidate connection edge pointing to grass
	def.road_connection_edges = [TileDefinition.Direction.NORTH]
	assert_false(def.is_valid_definition())

	# Duplicate candidate edges
	def.road_connection_edges = [TileDefinition.Direction.SOUTH, TileDefinition.Direction.SOUTH]
	assert_false(def.is_valid_definition())


func test_multi_edge_road_activation_and_ownership() -> void:
	var catalog := TileCatalog.new()
	var board := BoardState.new(Vector2i(12, 12))

	# Materials Merchant at (2, 2) has candidate edges NORTH and SOUTH
	var materials := TileInstance.new(&"materials_merchant", 1, Vector2i(2, 2))
	board.place_tile(materials)
	assert_false(ProductionService.is_tile_condition_met(board, Vector2i(2, 2), catalog), "Isolated merchant is inactive")

	# Place friendly road to the North at (2, 1) with south road edge (straight_road at 0° has North/South roads)
	# Note: straight_road at 0° has East/West roads; straight_road at 90° (orientation 1) has North/South roads.
	var road_north := TileInstance.new(&"straight_road", 1, Vector2i(2, 1), 1)
	board.place_tile(road_north)
	assert_true(ProductionService.is_tile_condition_met(board, Vector2i(2, 2), catalog), "Connected via North edge")

	# Merchants Guild at (5, 5) has candidate edges EAST, SOUTH, WEST
	var guild := TileInstance.new(&"merchants_guild", 1, Vector2i(5, 5))
	board.place_tile(guild)
	assert_false(ProductionService.is_tile_condition_met(board, Vector2i(5, 5), catalog))

	# Connect opponent road to the West at (4, 5) with East road edge (straight_road at 0° has East/West roads)
	var opponent_road := TileInstance.new(&"straight_road", 2, Vector2i(4, 5), 0)
	board.place_tile(opponent_road)
	assert_true(ProductionService.is_tile_condition_met(board, Vector2i(5, 5), catalog), "Opponent road activates merchant")


func test_unconnected_merchant_construction_and_initial_offers() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))
	var p1: PlayerState = engine._players[1]
	p1.gold = 10
	p1.add_to_reserve(&"general_market", engine.get_reserve_capacity())

	# Place General Market next to starting house (0, 5) at (1, 5) without road connection
	var turn: int = engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))
	var rev: int = engine.get_reserve_revision(1)
	var coords := Vector2i(1, 5)
	assert_true(engine.try_place_from_reserve(1, turn, coords, 0, rev, &"general_market"))

	assert_eq(engine.get_player(1).gold, 6, "10 - 4 = 6 gold")
	assert_eq(engine.get_merchant_purchase_allowance(coords), 1)
	var offers := engine.get_merchant_offers(coords)
	assert_eq(offers.size(), 3, "Samples 3 distinct offers on construction")
	assert_false(engine.is_merchant_connected(coords), "Disconnected merchant")
	assert_false(engine.is_merchant_eligible(coords))
	assert_false(engine.can_purchase_from_merchant(coords, offers[0]))

	# Place road adjacent to its South edge at (1, 6) in the next round to connect it
	var road := TileInstance.new(&"straight_road", 1, Vector2i(1, 6), 1)
	engine._board.place_tile(road)
	assert_true(engine.is_merchant_connected(coords), "Now connected")
	assert_true(engine.is_merchant_eligible(coords), "Now eligible")
	assert_true(engine.can_purchase_from_merchant(coords, offers[0]))
	assert_eq(engine.get_merchant_offers(coords), offers, "Offers remain stable after connection")


func test_merchant_turn_start_renewal_order_and_independent_allowance() -> void:
	var engine := MatchController.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	engine.set_rng(rng)
	assert_true(engine.initialize_match(MatchConfig.new()))

	# Directly set up two connected merchants for Player 1 with distinct sequences
	var m1 := TileInstance.new(&"general_market", 1, Vector2i(1, 5))
	m1.placement_sequence = 10
	engine._board.place_tile(m1)

	var m2 := TileInstance.new(&"materials_merchant", 1, Vector2i(2, 5))
	m2.placement_sequence = 20
	engine._board.place_tile(m2)

	# Connect roads to both
	engine._board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(1, 6), 1))
	engine._board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(2, 6), 1))

	# Advance to Player 1's turn and verify start-of-turn renewal
	engine._start_turn()
	assert_eq(engine.get_merchant_purchase_allowance(Vector2i(1, 5)), 1)
	assert_eq(engine.get_merchant_purchase_allowance(Vector2i(2, 5)), 1)

	var offers1 := engine.get_merchant_offers(Vector2i(1, 5))
	var offers2 := engine.get_merchant_offers(Vector2i(2, 5))
	assert_eq(offers1.size(), 3)
	assert_eq(offers2.size(), 3)
	assert_eq(offers2, [&"straight_road", &"road_curve", &"road_end"])

	# Consume merchant 1's allowance
	m1.purchase_allowance = 0
	assert_eq(engine.get_merchant_purchase_allowance(Vector2i(1, 5)), 0)
	assert_eq(engine.get_merchant_purchase_allowance(Vector2i(2, 5)), 1, "Merchant 2 remains independent")

	# Read-only query does not mutate offers or RNG
	assert_eq(engine.get_merchant_offers(Vector2i(1, 5)), offers1)
	assert_eq(engine.get_merchant_offers(Vector2i(2, 5)), offers2)


func test_merchant_atomic_purchase_into_free_reserve_slot() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))
	var coords := Vector2i(1, 5)
	var merchant := TileInstance.new(&"materials_merchant", 1, coords)
	merchant.placement_sequence = 5
	merchant.purchase_allowance = 1
	merchant.merchant_offers = [&"straight_road", &"road_curve", &"road_end"]
	engine._board.place_tile(merchant)
	engine._board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(1, 6), 1))

	var p1: PlayerState = engine._players[1]
	p1.gold = 5
	p1.reserve = [&"house"]
	p1.reserve_revision += 1
	var turn: int = engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))

	var gen: int = engine.get_match_generation()
	var rev: int = engine.get_reserve_revision(1)
	var allowance_before: int = p1.placement_allowance

	# Purchase straight_road (costs 1 gold)
	var event_data := [false, 0]
	engine.merchant_purchase_completed.connect(func(pid: int, c: Vector2i, def_id: StringName, cost: int) -> void:
		event_data[0] = true
		event_data[1] = cost
	)

	assert_true(engine.try_purchase_from_merchant(coords, &"straight_road", gen, turn, rev))
	assert_true(event_data[0])
	assert_eq(event_data[1], 1)
	assert_eq(engine.get_player(1).gold, 4, "5 - 1 = 4 gold")
	assert_eq(engine.get_player_reserve(1), [&"house", &"straight_road"])
	assert_eq(engine.get_merchant_purchase_allowance(coords), 0)
	assert_eq(p1.placement_allowance, allowance_before, "Purchase does not consume placement allowance")

	# Duplicate purchase attempt in same turn is rejected
	assert_false(engine.try_purchase_from_merchant(coords, &"road_curve", gen, turn, engine.get_reserve_revision(1)))
	assert_eq(engine.get_player(1).gold, 4)


func test_merchant_atomic_purchase_with_full_reserve_replacement() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))
	var coords := Vector2i(1, 5)
	var merchant := TileInstance.new(&"merchants_guild", 1, coords)
	merchant.placement_sequence = 5
	merchant.purchase_allowance = 1
	merchant.merchant_offers = [&"house", &"trading_post", &"bank"]
	engine._board.place_tile(merchant)
	engine._board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(1, 6), 1))

	var p1: PlayerState = engine._players[1]
	p1.gold = 10
	p1.reserve = [&"house", &"house", &"house", &"house", &"house", &"house"]
	p1.reserve_revision += 1
	assert_true(p1.is_reserve_full(6))

	var turn: int = engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))
	var gen: int = engine.get_match_generation()
	var rev: int = engine.get_reserve_revision(1)

	# Purchasing with full reserve without replacement index must be rejected
	assert_false(engine.try_purchase_from_merchant(coords, &"bank", gen, turn, rev, -1))
	assert_eq(engine.get_player(1).gold, 10)

	# Purchasing with out of bounds replacement index must be rejected
	assert_false(engine.try_purchase_from_merchant(coords, &"bank", gen, turn, rev, 6))
	assert_false(engine.try_purchase_from_merchant(coords, &"bank", gen, turn, rev, -2))
	assert_eq(engine.get_player(1).gold, 10)

	# Replace slot index 2 with Bank (costs 3 gold)
	assert_true(engine.try_purchase_from_merchant(coords, &"bank", gen, turn, rev, 2))
	assert_eq(engine.get_player(1).gold, 7, "10 - 3 = 7 gold")
	assert_eq(engine.get_player_reserve(1)[2], &"bank")
	assert_eq(engine.get_player_reserve(1).size(), 6)
	assert_eq(engine.get_merchant_purchase_allowance(coords), 0)


func test_merchant_purchase_rejections_and_zero_mutation() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))
	var coords := Vector2i(1, 5)
	var merchant := TileInstance.new(&"materials_merchant", 1, coords)
	merchant.placement_sequence = 5
	merchant.purchase_allowance = 1
	merchant.merchant_offers = [&"straight_road", &"road_curve", &"road_end"]
	engine._board.place_tile(merchant)
	engine._board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(1, 6), 1))

	var p1: PlayerState = engine._players[1]
	p1.gold = 0 # Insufficient gold for any purchase (roads cost 1 gold)
	p1.reserve = [&"house"]
	p1.reserve_revision += 1
	var turn: int = engine.get_turn_id()
	var gen: int = engine.get_match_generation()
	var rev: int = engine.get_reserve_revision(1)

	# Rejection: Still in DRAW phase
	assert_false(engine.try_purchase_from_merchant(coords, &"straight_road", gen, turn, rev))

	# Advance to ACTIONS phase
	assert_true(engine.resolve_draw_skip(1, turn))

	# Rejection: Insufficient gold
	assert_false(engine.try_purchase_from_merchant(coords, &"straight_road", gen, turn, rev))
	assert_eq(engine.get_player(1).gold, 0)
	assert_eq(engine.get_player_reserve(1), [&"house"])
	assert_eq(engine.get_merchant_purchase_allowance(coords), 1)

	p1.gold = 10
	# Rejection: Wrong generation
	assert_false(engine.try_purchase_from_merchant(coords, &"straight_road", gen + 1, turn, rev))
	# Rejection: Wrong turn ID
	assert_false(engine.try_purchase_from_merchant(coords, &"straight_road", gen, turn + 1, rev))
	# Rejection: Stale reserve revision
	assert_false(engine.try_purchase_from_merchant(coords, &"straight_road", gen, turn, rev + 1))
	# Rejection: Wrong player
	assert_false(engine.try_purchase_from_merchant(coords, &"straight_road", gen, turn, rev, -1, 2))
	# Rejection: Definition not in merchant's current offers
	assert_false(engine.try_purchase_from_merchant(coords, &"bank", gen, turn, rev))

	# Rejection: Opponent's merchant
	var opp_coords := Vector2i(10, 5)
	var opp_merchant := TileInstance.new(&"materials_merchant", 2, opp_coords)
	opp_merchant.purchase_allowance = 1
	opp_merchant.merchant_offers = [&"straight_road"]
	engine._board.place_tile(opp_merchant)
	assert_false(engine.try_purchase_from_merchant(opp_coords, &"straight_road", gen, turn, rev))

	# Verify state remained completely unmutated
	assert_eq(engine.get_player(1).gold, 10)
	assert_eq(engine.get_player_reserve(1), [&"house"])
	assert_eq(engine.get_merchant_purchase_allowance(coords), 1)


func test_merchants_guild_ordinary_production_and_forecast_equality() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))
	var guild_coords := Vector2i(1, 5)
	var guild := TileInstance.new(&"merchants_guild", 1, guild_coords)
	guild.placement_sequence = 2
	engine._board.place_tile(guild)

	var turn: int = engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))

	# Disconnected Guild produces 0 gold (only starting House produces +1)
	var forecast_disconnected := engine.forecast_turn_production(1)
	assert_eq(forecast_disconnected.credited_gold, 1)
	var result_disconnected := engine.begin_turn_resolution(turn)
	assert_eq(result_disconnected.credited_gold, 1)
	assert_eq(result_disconnected.gain_records.size(), 1)
	assert_true(engine.complete_turn_resolution(turn))

	# Skip Player 2's turn
	var p2_turn: int = engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(2, p2_turn))
	assert_true(engine.end_turn(p2_turn))

	# Back to Player 1: connect the Guild via South road at (1, 6)
	var p1_turn: int = engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, p1_turn))
	var road := TileInstance.new(&"straight_road", 1, Vector2i(1, 6), 1)
	road.placement_sequence = 10
	engine._board.place_tile(road)

	# Connected Guild produces +2 gold (Total = starting House 1g + Guild 2g = 3g)
	var forecast_connected := engine.forecast_turn_production(1)
	assert_eq(forecast_connected.credited_gold, 3)
	var result_connected := engine.begin_turn_resolution(p1_turn)
	assert_eq(result_connected.credited_gold, 3)
	assert_eq(result_connected.gain_records.size(), 2)
	assert_eq(result_connected.gain_records[1]["tile_id"], &"merchants_guild")
	assert_eq(result_connected.gain_records[1]["gain"], 2)
	assert_eq(result_connected.gain_records, forecast_connected.gain_records)


func test_merchant_purchase_updates_treasury_and_interest_forecast() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))
	var coords := Vector2i(1, 5)
	var merchant := TileInstance.new(&"merchants_guild", 1, coords)
	merchant.placement_sequence = 2
	merchant.purchase_allowance = 1
	merchant.merchant_offers = [&"bank"]
	engine._board.place_tile(merchant)
	engine._board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(1, 6), 1))

	# Place a Bank due for interest this turn (cycle_progress = 2 out of 3)
	var bank := TileInstance.new(&"bank", 1, Vector2i(0, 4))
	bank.placement_sequence = 3
	bank.periodic_cycle_progress = 2
	engine._board.place_tile(bank)

	var p1: PlayerState = engine._players[1]
	p1.gold = 20
	var turn: int = engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))

	# Before purchase: Treasury = 20.
	# Ordinary: House (+1) + Guild (+2) = 3 -> running treasury = 23.
	# Interest: 5% of 23 = (115 + 50) / 100 = 1 gold. Total forecast = 4 gold.
	var forecast_before := engine.forecast_turn_production(1)
	assert_eq(forecast_before.credited_gold, 4)

	# Purchase Bank from guild (costs 3 gold) -> treasury drops to 17
	var gen: int = engine.get_match_generation()
	var rev: int = engine.get_reserve_revision(1)
	assert_true(engine.try_purchase_from_merchant(coords, &"bank", gen, turn, rev))
	assert_eq(p1.gold, 17)

	# After purchase: Treasury = 17.
	# Ordinary: House (+1) + Guild (+2) = 3 -> running treasury = 20.
	# Interest: 5% of 20 = (100 + 50) / 100 = 1 gold. Total forecast = 4 gold.
	var forecast_after := engine.forecast_turn_production(1)
	assert_eq(forecast_after.credited_gold, 4)
	var res := engine.begin_turn_resolution(turn)
	assert_eq(res.credited_gold, 4)
	assert_eq(res.resulting_gold, 21, "17 + 4 = 21 gold")


func test_merchant_purchase_notification_reentrancy_guard() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))
	var coords := Vector2i(1, 5)
	var merchant := TileInstance.new(&"general_market", 1, coords)
	merchant.placement_sequence = 2
	merchant.purchase_allowance = 1
	merchant.merchant_offers = [&"straight_road", &"house", &"bank"]
	engine._board.place_tile(merchant)
	engine._board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(1, 6), 1))

	var p1: PlayerState = engine._players[1]
	p1.gold = 10
	p1.reserve = []
	var turn: int = engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))

	var gen: int = engine.get_match_generation()
	var rev: int = engine.get_reserve_revision(1)

	var reentrant_purchase_result := [true]
	var reentrant_placement_result := [true]
	var reentrant_end_turn_result := [true]
	var reentrant_restart_result := [true]
	var observed_gold_in_callback := [-1]
	var observed_reserve_in_callback: Array[Array] = [[]]
	var observed_allowance_in_callback := [-1]

	# Connect subscriber that attempts various re-entrant gameplay mutations during merchant_purchase_completed
	engine.merchant_purchase_completed.connect(func(pid: int, c: Vector2i, def_id: StringName, cost: int) -> void:
		# 1. Observe committed state
		observed_gold_in_callback[0] = engine.get_player(1).gold
		observed_reserve_in_callback[0] = engine.get_player_reserve(1)
		observed_allowance_in_callback[0] = engine.get_merchant_purchase_allowance(c)

		# 2. Attempt re-entrant purchase from the same or another merchant
		reentrant_purchase_result[0] = engine.try_purchase_from_merchant(
			c, &"house", gen, turn, engine.get_reserve_revision(1)
		)

		# 3. Attempt re-entrant tile placement from reserve
		reentrant_placement_result[0] = engine.try_place_from_reserve(
			pid, turn, Vector2i(2, 5), 0, engine.get_reserve_revision(1), &"straight_road", 1
		)

		# 4. Attempt re-entrant end-turn / resolution
		reentrant_end_turn_result[0] = engine.end_turn(turn)

		# 5. Attempt re-entrant match restart
		reentrant_restart_result[0] = engine.restart_match()
	)

	# Execute the primary purchase of straight_road (costs 1 gold)
	assert_true(engine.try_purchase_from_merchant(coords, &"straight_road", gen, turn, rev))

	# Verify callback observed the committed transaction state
	assert_eq(observed_gold_in_callback[0], 9, "Callback must observe deducted gold (10 - 1 = 9)")
	assert_eq(observed_reserve_in_callback[0], [&"straight_road"], "Callback must observe purchased tile in reserve")
	assert_eq(observed_allowance_in_callback[0], 0, "Callback must observe consumed purchase allowance")

	# Verify all re-entrant gameplay mutations were rejected
	assert_false(reentrant_purchase_result[0], "Re-entrant purchase must be rejected")
	assert_false(reentrant_placement_result[0], "Re-entrant placement must be rejected")
	assert_false(reentrant_end_turn_result[0], "Re-entrant end-turn must be rejected")
	assert_false(reentrant_restart_result[0], "Re-entrant restart must be rejected")

	# Verify authoritative state remains coherent after notification completes
	assert_eq(engine.get_player(1).gold, 9)
	assert_eq(engine.get_player_reserve(1), [&"straight_road"])
	assert_eq(engine.get_merchant_purchase_allowance(coords), 0)
	assert_eq(engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_null(engine.get_tile(Vector2i(2, 5)), "Re-entrant placement must not have placed any tile")

	# Verify normal subsequent commands remain available after notification
	var current_rev: int = engine.get_reserve_revision(1)
	assert_true(engine.try_place_from_reserve(1, turn, Vector2i(2, 5), 0, current_rev, &"straight_road", 1))
	assert_not_null(engine.get_tile(Vector2i(2, 5)), "Subsequent normal placement must succeed")
	assert_eq(engine.get_player_reserve(1), [])
