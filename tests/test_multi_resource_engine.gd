extends "res://tests/test_case.gd"

## Comprehensive test suite for I06-P02 Multi-Resource Domain Engine (D129-D142).


# -----------------------------------------------------------------------------
# 13.1 Initialization and State
# -----------------------------------------------------------------------------

func test_default_and_custom_initialization_and_validation() -> void:
	var default_config := MatchConfig.new()
	assert_true(default_config.is_valid())
	assert_eq(default_config.starting_gold, 0)
	assert_eq(default_config.starting_military, 0)
	assert_eq(default_config.starting_faith, 0)
	assert_eq(default_config.victory_threshold_gold, 100)
	assert_eq(default_config.victory_threshold_military, 100)
	assert_eq(default_config.victory_threshold_faith, 100)

	var custom_config := MatchConfig.new()
	custom_config.starting_gold = 15
	custom_config.starting_military = 10
	custom_config.starting_faith = 5
	custom_config.victory_threshold_gold = 50
	custom_config.victory_threshold_military = 60
	custom_config.victory_threshold_faith = 70
	assert_true(custom_config.is_valid())

	var engine := MatchController.new()
	assert_true(engine.initialize_match(custom_config))

	var p1 := engine.get_player(1)
	assert_eq(p1.gold, 15)
	assert_eq(p1.military, 10)
	assert_eq(p1.faith, 5)
	assert_eq(p1.get_resource(ResourceType.Type.GOLD), 15)
	assert_eq(p1.get_resource(ResourceType.Type.MILITARY), 10)
	assert_eq(p1.get_resource(ResourceType.Type.FAITH), 5)

	assert_eq(engine.get_victory_threshold_gold(), 50)
	assert_eq(engine.get_victory_threshold_military(), 60)
	assert_eq(engine.get_victory_threshold_faith(), 70)
	assert_eq(engine.get_victory_threshold(ResourceType.Type.GOLD), 50)
	assert_eq(engine.get_victory_threshold(ResourceType.Type.MILITARY), 60)
	assert_eq(engine.get_victory_threshold(ResourceType.Type.FAITH), 70)

	# Invalid configurations: negative starting resources or zero/negative thresholds
	var invalid_a := MatchConfig.new()
	invalid_a.starting_military = -1
	assert_false(invalid_a.is_valid())

	var invalid_b := MatchConfig.new()
	invalid_b.starting_faith = -5
	assert_false(invalid_b.is_valid())

	var invalid_c := MatchConfig.new()
	invalid_c.victory_threshold_military = 0
	assert_false(invalid_c.is_valid())

	var invalid_d := MatchConfig.new()
	invalid_d.victory_threshold_faith = -10
	assert_false(invalid_d.is_valid())


func test_detached_player_snapshots_and_restart_with_custom_config() -> void:
	var config := MatchConfig.new()
	config.starting_gold = 20
	config.starting_military = 10
	config.starting_faith = 10
	config.victory_threshold_gold = 30
	config.victory_threshold_military = 30
	config.victory_threshold_faith = 30

	var engine := MatchController.new()
	assert_true(engine.initialize_match(config))

	# Detached snapshot mutation isolation
	var snapshot := engine.get_player(1)
	snapshot.gold = 999
	snapshot.military = 999
	snapshot.faith = 999
	snapshot.placement_allowance = 999

	var fresh := engine.get_player(1)
	assert_eq(fresh.gold, 20, "Authoritative player state must remain unmodified by snapshot writes")
	assert_eq(fresh.military, 10)
	assert_eq(fresh.faith, 10)
	assert_eq(fresh.placement_allowance, 1)

	# Restart restores effective custom configuration
	assert_true(engine.restart_match())
	var restarted := engine.get_player(1)
	assert_eq(restarted.gold, 20)
	assert_eq(restarted.military, 10)
	assert_eq(restarted.faith, 10)
	assert_eq(engine.get_victory_threshold_gold(), 30)
	assert_eq(engine.get_victory_threshold_military(), 30)
	assert_eq(engine.get_victory_threshold_faith(), 30)


func test_no_premature_victory_during_initialization_or_action_phase() -> void:
	# Even if starting resources exceed victory threshold, victory must ONLY be evaluated
	# upon complete end-of-turn resolution.
	var config := MatchConfig.new()
	config.starting_gold = 100
	config.starting_military = 100
	config.starting_faith = 100
	config.victory_threshold_gold = 50
	config.victory_threshold_military = 50
	config.victory_threshold_faith = 50

	var engine := MatchController.new()
	assert_true(engine.initialize_match(config))

	assert_eq(engine.get_state(), MatchController.State.PLAYER_TURN, "Must be in PLAYER_TURN, not MATCH_OVER")
	assert_eq(engine.get_winner_id(), 0, "No winner must be declared at initialization")
	assert_true(engine.get_winner_victory_paths().is_empty())

	# Skip draw to enter ACTIONS phase
	assert_true(engine.resolve_draw_skip(1, engine.get_turn_id()))
	assert_eq(engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(engine.get_winner_id(), 0)

	# Ending turn evaluates resolution and triggers victory
	var turn_id: int = engine.get_turn_id()
	var res := engine.begin_turn_resolution(turn_id)
	assert_not_null(res)
	assert_true(res.is_victory)
	assert_eq(res.winner_id, 1)
	assert_true(engine.complete_turn_resolution(turn_id))
	assert_eq(engine.get_state(), MatchController.State.MATCH_OVER)
	assert_eq(engine.get_winner_id(), 1)


# -----------------------------------------------------------------------------
# 13.2 Catalog Expansion & Tile Characteristics
# -----------------------------------------------------------------------------

func test_eleven_definition_catalog_and_new_tile_characteristics() -> void:
	var catalog := TileCatalog.new()
	var all_defs: Array[TileDefinition] = catalog.get_all_definitions()
	assert_eq(all_defs.size(), 11, "Catalog must register exactly 11 definitions (D132)")

	# Barracks verification (D132, D133, D134, D136)
	var barracks: TileDefinition = catalog.get_definition(&"barracks")
	assert_not_null(barracks)
	assert_eq(barracks.id, &"barracks")
	assert_eq(barracks.display_name, "Caserne")
	assert_eq(barracks.purchase_price, 2)
	assert_eq(barracks.placement_cost_gold, 3)
	assert_eq(barracks.placement_cost_military, 0)
	assert_eq(barracks.placement_cost_faith, 0)
	assert_eq(barracks.placement_cost, 3, "Transitional placement_cost accessor")
	assert_eq(barracks.production_gold, 0)
	assert_eq(barracks.production_military, 2)
	assert_eq(barracks.production_faith, 0)
	assert_eq(barracks.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(barracks.edge_east, TileDefinition.EDGE_GRASS)
	assert_eq(barracks.edge_south, TileDefinition.EDGE_GRASS)
	assert_eq(barracks.edge_west, TileDefinition.EDGE_GRASS)
	assert_eq(barracks.get_allowed_orientations(), [0])
	assert_false(barracks.requires_road_connection)
	assert_false(barracks.is_merchant)
	assert_false(barracks.is_periodic)
	assert_true(barracks.is_valid_definition())

	# Church verification (D132, D133, D134, D136)
	var church: TileDefinition = catalog.get_definition(&"church")
	assert_not_null(church)
	assert_eq(church.id, &"church")
	assert_eq(church.display_name, "Église")
	assert_eq(church.purchase_price, 2)
	assert_eq(church.placement_cost_gold, 3)
	assert_eq(church.placement_cost_military, 0)
	assert_eq(church.placement_cost_faith, 0)
	assert_eq(church.placement_cost, 3, "Transitional placement_cost accessor")
	assert_eq(church.production_gold, 0)
	assert_eq(church.production_military, 0)
	assert_eq(church.production_faith, 2)
	assert_eq(church.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(church.edge_east, TileDefinition.EDGE_GRASS)
	assert_eq(church.edge_south, TileDefinition.EDGE_GRASS)
	assert_eq(church.edge_west, TileDefinition.EDGE_GRASS)
	assert_eq(church.get_allowed_orientations(), [0])
	assert_false(church.requires_road_connection)
	assert_false(church.is_merchant)
	assert_false(church.is_periodic)
	assert_true(church.is_valid_definition())

	# Catalog memberships (D135)
	var market := catalog.get_definition(&"general_market")
	assert_eq(market.merchant_catalog_ids.size(), 11)
	assert_true(market.merchant_catalog_ids.has(&"barracks"))
	assert_true(market.merchant_catalog_ids.has(&"church"))

	var materials := catalog.get_definition(&"materials_merchant")
	assert_eq(materials.merchant_catalog_ids.size(), 3)
	assert_false(materials.merchant_catalog_ids.has(&"barracks"))
	assert_false(materials.merchant_catalog_ids.has(&"church"))

	var guild := catalog.get_definition(&"merchants_guild")
	assert_eq(guild.merchant_catalog_ids.size(), 3)
	assert_false(guild.merchant_catalog_ids.has(&"barracks"))
	assert_false(guild.merchant_catalog_ids.has(&"church"))

	# Rejection of invalid negative resource values
	var invalid_def := TileDefinition.new()
	invalid_def.id = &"invalid"
	invalid_def.display_name = "Invalid"
	invalid_def.texture_path = "res://assets/tiles/house.png"
	invalid_def.placement_cost_military = -1
	assert_false(invalid_def.is_valid_definition())

	invalid_def.placement_cost_military = 0
	invalid_def.production_faith = -2
	assert_false(invalid_def.is_valid_definition())


# -----------------------------------------------------------------------------
# 13.3 Multi-Resource Construction (Atomic Transactions & Diagnostics)
# -----------------------------------------------------------------------------

func _create_synthetic_tile_def(
	id: StringName,
	cost_gold: int,
	cost_mil: int,
	cost_faith: int,
	prod_gold: int = 0,
	prod_mil: int = 0,
	prod_faith: int = 0
) -> TileDefinition:
	var def := TileDefinition.new()
	def.id = id
	def.display_name = String(id)
	def.texture_path = "res://assets/tiles/house.png"
	def.placement_cost_gold = cost_gold
	def.placement_cost_military = cost_mil
	def.placement_cost_faith = cost_faith
	def.production_gold = prod_gold
	def.production_military = prod_mil
	def.production_faith = prod_faith
	return def


func test_multi_resource_construction_affordability_and_diagnostics() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))

	# Register synthetic definition requiring 5 gold, 3 military, 2 faith
	var synth := _create_synthetic_tile_def(&"synth_cost", 5, 3, 2)
	assert_true(synth.is_valid_definition())
	engine._catalog._register_definition(synth)

	var target := Vector2i(1, 5)
	var turn: int = engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))

	var p1: PlayerState = engine._players[1]
	p1.reserve = [&"synth_cost"]
	var rev: int = engine.get_reserve_revision(1)

	# Case A: Missing all resources (0 / 0 / 0)
	p1.gold = 0
	p1.military = 0
	p1.faith = 0
	var diag := engine.get_placement_diagnostics_from_reserve(1, turn, target, 0, rev, &"synth_cost")
	assert_false(diag.is_valid)
	assert_false(diag.is_affordable)
	assert_false(diag.has_sufficient_gold)
	assert_false(diag.has_sufficient_military)
	assert_false(diag.has_sufficient_faith)
	assert_eq(diag.get_missing_amount(ResourceType.Type.GOLD), 5)
	assert_eq(diag.get_missing_amount(ResourceType.Type.MILITARY), 3)
	assert_eq(diag.get_missing_amount(ResourceType.Type.FAITH), 2)
	assert_false(engine.try_place_from_reserve(1, turn, target, 0, rev, &"synth_cost"))

	# Case B: Missing only faith (has 5 gold, 3 military, 1 faith)
	p1.gold = 5
	p1.military = 3
	p1.faith = 1
	diag = engine.get_placement_diagnostics_from_reserve(1, turn, target, 0, rev, &"synth_cost")
	assert_false(diag.is_valid)
	assert_false(diag.is_affordable)
	assert_true(diag.has_sufficient_gold)
	assert_true(diag.has_sufficient_military)
	assert_false(diag.has_sufficient_faith)
	assert_eq(diag.get_missing_amount(ResourceType.Type.FAITH), 1)

	# Atomic rejection preserves all balances
	assert_false(engine.try_place_from_reserve(1, turn, target, 0, rev, &"synth_cost"))
	assert_eq(p1.gold, 5, "Gold must not be deducted on failed placement")
	assert_eq(p1.military, 3, "Military must not be deducted on failed placement")
	assert_eq(p1.faith, 1, "Faith must not be deducted on failed placement")
	assert_eq(p1.placement_allowance, 1)
	assert_eq(p1.reserve.size(), 1)

	# Case C: Exact balance (5 gold, 3 military, 2 faith) -> Atomic Success
	p1.faith = 2
	diag = engine.get_placement_diagnostics_from_reserve(1, turn, target, 0, rev, &"synth_cost")
	assert_true(diag.is_valid)
	assert_true(diag.is_affordable)
	assert_true(diag.has_sufficient_gold)
	assert_true(diag.has_sufficient_military)
	assert_true(diag.has_sufficient_faith)
	assert_true(diag.insufficient_resources.is_empty())

	assert_true(engine.try_place_from_reserve(1, turn, target, 0, rev, &"synth_cost"))
	assert_eq(p1.gold, 0, "5 gold deducted atomically")
	assert_eq(p1.military, 0, "3 military deducted atomically")
	assert_eq(p1.faith, 0, "2 faith deducted atomically")
	assert_eq(p1.placement_allowance, 0)
	assert_eq(p1.reserve.size(), 0)
	assert_not_null(engine.get_tile(target))


func test_single_resource_military_and_faith_construction() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))

	# Synthetic military-only cost: 4 military
	var mil_def := _create_synthetic_tile_def(&"mil_only", 0, 4, 0)
	engine._catalog._register_definition(mil_def)

	var p1: PlayerState = engine._players[1]
	p1.gold = 0
	p1.military = 3
	p1.reserve = [&"mil_only"]
	var turn := engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))
	var rev := engine.get_reserve_revision(1)

	# Missing 1 military
	assert_false(engine.try_place_from_reserve(1, turn, Vector2i(1, 5), 0, rev, &"mil_only"))
	p1.military = 4
	assert_true(engine.try_place_from_reserve(1, turn, Vector2i(1, 5), 0, rev, &"mil_only"))
	assert_eq(p1.military, 0)
	assert_eq(p1.gold, 0)


func test_single_resource_faith_only_construction() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))

	# Synthetic faith-only cost: 4 faith
	var faith_def := _create_synthetic_tile_def(&"faith_only", 0, 0, 4)
	engine._catalog._register_definition(faith_def)

	var p1: PlayerState = engine._players[1]
	p1.gold = 100
	p1.military = 100
	p1.faith = 3
	p1.reserve = [&"faith_only"]
	var turn := engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))
	var rev := engine.get_reserve_revision(1)

	# Missing 1 faith: rejected, balances untouched
	assert_false(engine.try_place_from_reserve(1, turn, Vector2i(1, 5), 0, rev, &"faith_only"))
	assert_eq(p1.faith, 3)
	assert_eq(p1.gold, 100)
	assert_eq(p1.military, 100)

	# Sufficient faith: success, only faith deducted
	p1.faith = 4
	assert_true(engine.try_place_from_reserve(1, turn, Vector2i(1, 5), 0, rev, &"faith_only"))
	assert_eq(p1.faith, 0)
	assert_eq(p1.gold, 100)
	assert_eq(p1.military, 100)


func test_all_three_two_resource_cost_combinations() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))
	var turn := engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))
	var p1: PlayerState = engine._players[1]

	# 1. Gold + Military (3 gold, 2 military)
	var gm_def := _create_synthetic_tile_def(&"cost_gm", 3, 2, 0)
	engine._catalog._register_definition(gm_def)
	p1.reserve = [&"cost_gm"]
	var rev := engine.get_reserve_revision(1)

	p1.gold = 3
	p1.military = 1 # Missing military
	p1.faith = 50
	assert_false(engine.try_place_from_reserve(1, turn, Vector2i(1, 5), 0, rev, &"cost_gm"))
	assert_eq(p1.gold, 3, "No partial gold deduction")
	assert_eq(p1.military, 1)

	p1.military = 2 # Exact
	assert_true(engine.try_place_from_reserve(1, turn, Vector2i(1, 5), 0, rev, &"cost_gm"))
	assert_eq(p1.gold, 0)
	assert_eq(p1.military, 0)
	assert_eq(p1.faith, 50, "Faith untouched")

	# 2. Gold + Faith (4 gold, 2 faith)
	p1.placement_allowance = 1
	var gf_def := _create_synthetic_tile_def(&"cost_gf", 4, 0, 2)
	engine._catalog._register_definition(gf_def)
	p1.reserve = [&"cost_gf"]
	rev = engine.get_reserve_revision(1)

	p1.gold = 2 # Missing gold
	p1.faith = 2
	assert_false(engine.try_place_from_reserve(1, turn, Vector2i(1, 4), 0, rev, &"cost_gf"))
	assert_eq(p1.faith, 2, "No partial faith deduction")

	p1.gold = 4 # Exact
	assert_true(engine.try_place_from_reserve(1, turn, Vector2i(1, 4), 0, rev, &"cost_gf"))
	assert_eq(p1.gold, 0)
	assert_eq(p1.faith, 0)

	# 3. Military + Faith (3 military, 3 faith)
	p1.placement_allowance = 1
	var mf_def := _create_synthetic_tile_def(&"cost_mf", 0, 3, 3)
	engine._catalog._register_definition(mf_def)
	p1.reserve = [&"cost_mf"]
	rev = engine.get_reserve_revision(1)

	p1.military = 3
	p1.faith = 2 # Missing faith
	assert_false(engine.try_place_from_reserve(1, turn, Vector2i(1, 6), 0, rev, &"cost_mf"))
	assert_eq(p1.military, 3, "No partial military deduction")

	p1.faith = 3 # Exact
	assert_true(engine.try_place_from_reserve(1, turn, Vector2i(1, 6), 0, rev, &"cost_mf"))
	assert_eq(p1.military, 0)
	assert_eq(p1.faith, 0)


func test_preservation_of_all_state_invariants_on_rejected_transactions() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))
	var turn := engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))

	var p1: PlayerState = engine._players[1]
	p1.gold = 10
	p1.military = 5
	p1.faith = 5
	p1.reserve = [&"barracks"] # Costs 3 gold
	var rev_before := engine.get_reserve_revision(1)
	var allowance_before := p1.placement_allowance
	var seq_before := engine._next_placement_sequence
	var rng_before := engine._rng.state if engine._rng != null else 0
	var occupied_cells_before: int = engine._board.get_player_tiles(1).size()

	# Stale revision attempt
	assert_false(engine.try_place_from_reserve(1, turn, Vector2i(1, 5), 0, rev_before + 1, &"barracks"))
	# Invalid out-of-bounds attempt
	assert_false(engine.try_place_from_reserve(1, turn, Vector2i(999, 999), 0, rev_before, &"barracks"))
	# Non-adjacent attempt
	assert_false(engine.try_place_from_reserve(1, turn, Vector2i(5, 5), 0, rev_before, &"barracks"))

	# Assert complete invariance across all dimensions
	assert_eq(p1.gold, 10, "Gold invariant")
	assert_eq(p1.military, 5, "Military invariant")
	assert_eq(p1.faith, 5, "Faith invariant")
	assert_eq(engine.get_reserve_revision(1), rev_before, "Reserve revision invariant")
	assert_eq(p1.placement_allowance, allowance_before, "Placement allowance invariant")
	assert_eq(p1.reserve, [&"barracks"], "Reserve contents invariant")
	assert_eq(engine._next_placement_sequence, seq_before, "Placement sequence invariant")
	assert_eq(engine._board.get_player_tiles(1).size(), occupied_cells_before, "Board occupancy invariant")
	if engine._rng != null:
		assert_eq(engine._rng.state, rng_before, "RNG state invariant")


func test_forecast_purity_with_periodic_bank_cycle() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))
	var turn := engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))

	var p1: PlayerState = engine._players[1]
	p1.gold = 20

	# Place Bank at (1, 5)
	var bank_tile := TileInstance.new(&"bank", 1, Vector2i(1, 5))
	bank_tile.placement_sequence = 2
	bank_tile.periodic_cycle_progress = 1
	engine._board.place_tile(bank_tile)

	# Execute repeated forecasts
	for i: int in range(5):
		var fc := engine.forecast_turn_production(1)
		assert_not_null(fc)
		assert_eq(bank_tile.periodic_cycle_progress, 1, "Forecast must not advance Bank cycle progress")
		assert_eq(p1.gold, 20, "Forecast must not mutate treasury")


# -----------------------------------------------------------------------------
# 13.4 Multi-Resource Production & Resolution Ordering
# -----------------------------------------------------------------------------

func test_barracks_and_church_immediate_turn_production() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))

	var p1: PlayerState = engine._players[1]
	p1.gold = 10
	var turn := engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))

	# Construct Barracks at (1, 5)
	p1.reserve = [&"barracks"]
	var rev := engine.get_reserve_revision(1)
	assert_true(engine.try_place_from_reserve(1, turn, Vector2i(1, 5), 0, rev, &"barracks"))
	assert_eq(p1.gold, 7, "3 gold deducted for Barracks")

	# End turn and verify immediate production on placement turn (D133)
	var res := engine.begin_turn_resolution(turn)
	assert_not_null(res)
	assert_eq(res.credited_gold, 1, "House produces 1 gold")
	assert_eq(res.credited_military, 2, "Barracks immediately produces 2 military")
	assert_eq(res.credited_faith, 0)
	assert_eq(p1.military, 2)
	assert_eq(p1.gold, 8)
	assert_true(engine.complete_turn_resolution(turn))


func test_deterministic_multi_resource_and_within_tile_production_ordering() -> void:
	var board := BoardState.new(Vector2i(5, 5))
	var catalog := TileCatalog.new()

	# Synthetic mixed tile yielding +2 Gold, +3 Military, +1 Faith
	var mixed_def := _create_synthetic_tile_def(&"mixed_prod", 0, 0, 0, 2, 3, 1)
	catalog._register_definition(mixed_def)

	# Place tiles with controlled placement sequence
	# Tile 1 at (0, 0), sequence 1 -> House (+1 gold)
	var t1 := TileInstance.new(&"house", 1, Vector2i(0, 0))
	t1.placement_sequence = 1
	board.place_tile(t1)

	# Tile 2 at (1, 0), sequence 2 -> Mixed Tile (+2 gold, +3 military, +1 faith)
	var t2 := TileInstance.new(&"mixed_prod", 1, Vector2i(1, 0))
	t2.placement_sequence = 2
	board.place_tile(t2)

	# Tile 3 at (2, 0), sequence 3 -> Church (+2 faith)
	var t3 := TileInstance.new(&"church", 1, Vector2i(2, 0))
	t3.placement_sequence = 3
	board.place_tile(t3)

	var res := ProductionService.calculate_turn_production(board, 1, 0, 100, catalog, 0, 0, 100, 100)
	assert_eq(res.credited_gold, 3) # 1 (house) + 2 (mixed)
	assert_eq(res.credited_military, 3) # 3 (mixed)
	assert_eq(res.credited_faith, 3) # 1 (mixed) + 2 (church)

	# Verify strict chronological and within-tile (Gold -> Military -> Faith) order:
	# Record 0: House (gold +1)
	assert_eq(res.gain_records[0]["tile_id"], &"house")
	assert_eq(res.gain_records[0]["resource_type"], ResourceType.Type.GOLD)
	assert_eq(res.gain_records[0]["amount"], 1)

	# Record 1: Mixed (gold +2)
	assert_eq(res.gain_records[1]["tile_id"], &"mixed_prod")
	assert_eq(res.gain_records[1]["resource_type"], ResourceType.Type.GOLD)
	assert_eq(res.gain_records[1]["amount"], 2)

	# Record 2: Mixed (military +3)
	assert_eq(res.gain_records[2]["tile_id"], &"mixed_prod")
	assert_eq(res.gain_records[2]["resource_type"], ResourceType.Type.MILITARY)
	assert_eq(res.gain_records[2]["amount"], 3)

	# Record 3: Mixed (faith +1)
	assert_eq(res.gain_records[3]["tile_id"], &"mixed_prod")
	assert_eq(res.gain_records[3]["resource_type"], ResourceType.Type.FAITH)
	assert_eq(res.gain_records[3]["amount"], 1)

	# Record 4: Church (faith +2)
	assert_eq(res.gain_records[4]["tile_id"], &"church")
	assert_eq(res.gain_records[4]["resource_type"], ResourceType.Type.FAITH)
	assert_eq(res.gain_records[4]["amount"], 2)


# -----------------------------------------------------------------------------
# 13.5 Forecasts
# -----------------------------------------------------------------------------

func test_multi_resource_forecast_equivalence_and_immutability() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))

	var p1: PlayerState = engine._players[1]
	p1.gold = 10
	var turn := engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))

	# Place Church at (1, 5)
	p1.reserve = [&"church"]
	var rev := engine.get_reserve_revision(1)
	assert_true(engine.try_place_from_reserve(1, turn, Vector2i(1, 5), 0, rev, &"church"))

	var rng_before := engine._rng.state if engine._rng != null else 0

	# Forecast calculation
	var forecast := engine.forecast_turn_production(1)
	assert_not_null(forecast)
	assert_eq(forecast.credited_gold, 1, "Forecast gold must be 1 from starting house")
	assert_eq(forecast.credited_military, 0)
	assert_eq(forecast.credited_faith, 2, "Forecast faith must be 2 from Church")

	# Verify zero mutation of player balances, periodic counters, and RNG state
	assert_eq(p1.gold, 7)
	assert_eq(p1.military, 0)
	assert_eq(p1.faith, 0)
	if engine._rng != null:
		assert_eq(engine._rng.state, rng_before)

	# Resolution matches forecast exactly
	var res := engine.begin_turn_resolution(turn)
	assert_eq(res.credited_gold, forecast.credited_gold)
	assert_eq(res.credited_military, forecast.credited_military)
	assert_eq(res.credited_faith, forecast.credited_faith)
	assert_eq(res.resulting_gold, forecast.resulting_gold)
	assert_eq(res.resulting_military, forecast.resulting_military)
	assert_eq(res.resulting_faith, forecast.resulting_faith)


# -----------------------------------------------------------------------------
# 13.6 Victory Paths (All Seven Combinations)
# -----------------------------------------------------------------------------

func test_all_seven_victory_combinations() -> void:
	var board := BoardState.new(Vector2i(5, 5))
	var catalog := TileCatalog.new()

	# Configured thresholds: 100 for all three
	var tg: int = 100
	var tm: int = 100
	var tf: int = 100

	# 1. Gold only
	var res1 := ProductionService.calculate_turn_production(board, 1, 100, tg, catalog, 50, 50, tm, tf)
	assert_true(res1.is_victory)
	assert_eq(res1.victory_paths, [ResourceType.Type.GOLD])

	# 2. Military only
	var res2 := ProductionService.calculate_turn_production(board, 1, 50, tg, catalog, 100, 50, tm, tf)
	assert_true(res2.is_victory)
	assert_eq(res2.victory_paths, [ResourceType.Type.MILITARY])

	# 3. Faith only
	var res3 := ProductionService.calculate_turn_production(board, 1, 50, tg, catalog, 50, 100, tm, tf)
	assert_true(res3.is_victory)
	assert_eq(res3.victory_paths, [ResourceType.Type.FAITH])

	# 4. Gold and Military
	var res4 := ProductionService.calculate_turn_production(board, 1, 100, tg, catalog, 100, 50, tm, tf)
	assert_true(res4.is_victory)
	assert_eq(res4.victory_paths, [ResourceType.Type.GOLD, ResourceType.Type.MILITARY])

	# 5. Gold and Faith
	var res5 := ProductionService.calculate_turn_production(board, 1, 100, tg, catalog, 50, 100, tm, tf)
	assert_true(res5.is_victory)
	assert_eq(res5.victory_paths, [ResourceType.Type.GOLD, ResourceType.Type.FAITH])

	# 6. Military and Faith
	var res6 := ProductionService.calculate_turn_production(board, 1, 50, tg, catalog, 100, 100, tm, tf)
	assert_true(res6.is_victory)
	assert_eq(res6.victory_paths, [ResourceType.Type.MILITARY, ResourceType.Type.FAITH])

	# 7. Gold, Military, and Faith
	var res7 := ProductionService.calculate_turn_production(board, 1, 100, tg, catalog, 100, 100, tm, tf)
	assert_true(res7.is_victory)
	assert_eq(res7.victory_paths, [ResourceType.Type.GOLD, ResourceType.Type.MILITARY, ResourceType.Type.FAITH])

	# 8. Unmet thresholds -> No victory
	var res8 := ProductionService.calculate_turn_production(board, 1, 99, tg, catalog, 99, 99, tm, tf)
	assert_false(res8.is_victory)
	assert_true(res8.victory_paths.is_empty())


# -----------------------------------------------------------------------------
# 13.7 Merchant Regressions
# -----------------------------------------------------------------------------

func test_merchant_purchase_gold_denomination_and_military_faith_isolation() -> void:
	var engine := MatchController.new()
	assert_true(engine.initialize_match(MatchConfig.new()))

	# Set up connected General Market at (1, 4) with connecting road at (1, 5)
	var road := TileInstance.new(&"straight_road", 1, Vector2i(1, 5), 1)
	engine._board.place_tile(road)
	var market := TileInstance.new(&"general_market", 1, Vector2i(1, 4), 0)
	market.purchase_allowance = 1
	market.merchant_offers = [&"barracks", &"church"]
	engine._board.place_tile(market)

	var turn := engine.get_turn_id()
	assert_true(engine.resolve_draw_skip(1, turn))

	var p1: PlayerState = engine._players[1]
	p1.gold = 1 # Barracks price is 2 gold
	p1.military = 100 # High military power cannot compensate for insufficient gold
	p1.faith = 100    # High faith cannot compensate for insufficient gold

	var rev := engine.get_reserve_revision(1)
	var gen := engine.get_match_generation()
	# Attempt purchase of Barracks with insufficient gold
	assert_false(engine.try_purchase_from_merchant(Vector2i(1, 4), &"barracks", gen, turn, rev))
	assert_eq(p1.gold, 1, "Gold must remain unchanged on rejected purchase")
	assert_eq(p1.military, 100, "Military must remain unchanged")
	assert_eq(p1.faith, 100, "Faith must remain unchanged")
	assert_eq(market.purchase_allowance, 1)

	# Give 2 gold -> Purchase succeeds, military and faith completely unaffected
	p1.gold = 2
	assert_true(engine.try_purchase_from_merchant(Vector2i(1, 4), &"barracks", gen, turn, rev))
	assert_eq(p1.gold, 0)
	assert_eq(p1.military, 100)
	assert_eq(p1.faith, 100)
	assert_eq(p1.reserve, [&"barracks"])
	assert_eq(market.purchase_allowance, 0)
