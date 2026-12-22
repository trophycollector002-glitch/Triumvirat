extends "res://tests/test_case.gd"

## Comprehensive test suite for I07-P02 Provincial Gameplay Engine (D144-D161).


# =============================================================================
# Category 1: Partition Validation and Anchor Mechanics
# =============================================================================

func test_reference_map_integrity_and_validation() -> void:
	var ref_map: ProvinceMap = ProvinceMap.create_reference_map()
	assert_not_null(ref_map)
	assert_true(ref_map.validate_reference_map())
	assert_true(ref_map.validate_partition(Vector2i(12, 12)))
	assert_eq(ref_map.get_province_count(), 12)

	# Size category distribution: 4 small (5), 5 medium (11), 3 large (23)
	var small_count: int = 0
	var medium_count: int = 0
	var large_count: int = 0
	var total_cells: int = 0

	for prov: ProvinceDefinition in ref_map.get_all_provinces():
		assert_true(prov.is_valid_definition())
		total_cells += prov.cell_count
		match prov.cell_count:
			5:
				small_count += 1
			11:
				medium_count += 1
			23:
				large_count += 1

	assert_eq(small_count, 4)
	assert_eq(medium_count, 5)
	assert_eq(large_count, 3)
	assert_eq(total_cells, 144)

	# Starting positions
	var p1_fief: ProvinceDefinition = ref_map.get_province_at(Vector2i(0, 5))
	assert_not_null(p1_fief)
	assert_eq(p1_fief.id, &"west_haven")
	assert_eq(p1_fief.cell_count, 5)
	assert_eq(p1_fief.reward_gold, 2)

	var p2_fief: ProvinceDefinition = ref_map.get_province_at(Vector2i(11, 5))
	assert_not_null(p2_fief)
	assert_eq(p2_fief.id, &"east_march")
	assert_eq(p2_fief.cell_count, 5)
	assert_eq(p2_fief.reward_gold, 2)

	# Central crossing mixed rewards
	var p_center: ProvinceDefinition = ref_map.get_province_by_id(&"central_crossing")
	assert_not_null(p_center)
	assert_eq(p_center.cell_count, 11)
	assert_eq(p_center.reward_gold, 2)
	assert_eq(p_center.reward_military, 2)
	assert_eq(p_center.reward_faith, 2)


func test_generic_partition_validation_success() -> void:
	# Generic validator must work for arbitrary board dimensions and province counts (Section 4.2)
	var pmap := ProvinceMap.new()
	pmap.map_id = &"test_4x2"

	var p1 := ProvinceDefinition.new()
	p1.id = &"left_side"
	p1.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	p1.reward_gold = 1

	var p2 := ProvinceDefinition.new()
	p2.id = &"right_side"
	p2.cells = [Vector2i(2, 0), Vector2i(3, 0), Vector2i(2, 1), Vector2i(3, 1)]
	p2.reward_military = 1

	pmap.provinces = [p1, p2]
	assert_true(pmap.validate_partition(Vector2i(4, 2)))
	assert_eq(pmap.get_province_at(Vector2i(1, 0)).id, &"left_side")
	assert_eq(pmap.get_province_at(Vector2i(2, 1)).id, &"right_side")


func test_partition_validation_rejections() -> void:
	var pmap := ProvinceMap.new()

	# 1. Invalid board dimensions
	assert_false(pmap.validate_partition(Vector2i(0, 5)))
	assert_false(pmap.validate_partition(Vector2i(-4, -4)))

	# 2. Empty provinces
	assert_false(pmap.validate_partition(Vector2i(2, 2)))

	# 3. Duplicate province IDs
	var p1 := ProvinceDefinition.new()
	p1.id = &"dup_id"
	p1.cells = [Vector2i(0, 0)]
	var p2 := ProvinceDefinition.new()
	p2.id = &"dup_id"
	p2.cells = [Vector2i(1, 0)]
	pmap.provinces = [p1, p2]
	assert_false(pmap.validate_partition(Vector2i(2, 1)))

	# 4. Out of bounds cell
	var p_oob := ProvinceDefinition.new()
	p_oob.id = &"p_oob"
	p_oob.cells = [Vector2i(0, 0), Vector2i(5, 5)]
	pmap.provinces = [p_oob]
	assert_false(pmap.validate_partition(Vector2i(2, 2)))

	# 5. Overlapping cells between provinces
	var p_a := ProvinceDefinition.new()
	p_a.id = &"p_a"
	p_a.cells = [Vector2i(0, 0), Vector2i(1, 0)]
	var p_b := ProvinceDefinition.new()
	p_b.id = &"p_b"
	p_b.cells = [Vector2i(1, 0), Vector2i(1, 1)]
	pmap.provinces = [p_a, p_b]
	assert_false(pmap.validate_partition(Vector2i(2, 2)))

	# 6. Missing cells (incomplete coverage)
	var p_inc := ProvinceDefinition.new()
	p_inc.id = &"p_inc"
	p_inc.cells = [Vector2i(0, 0)]
	pmap.provinces = [p_inc]
	assert_false(pmap.validate_partition(Vector2i(2, 2)))

	# 7. Disconnected province fragments
	var p_disc := ProvinceDefinition.new()
	p_disc.id = &"p_disc"
	p_disc.cells = [Vector2i(0, 0), Vector2i(2, 0)] # gap at (1, 0)
	assert_false(p_disc.is_valid_definition())

	# 8. Diagonal-only connectivity
	var p_diag := ProvinceDefinition.new()
	p_diag.id = &"p_diag"
	p_diag.cells = [Vector2i(0, 0), Vector2i(1, 1)] # only diagonal contact
	assert_false(p_diag.is_valid_definition())

	# 9. Negative rewards
	var p_neg := ProvinceDefinition.new()
	p_neg.id = &"p_neg"
	p_neg.cells = [Vector2i(0, 0)]
	p_neg.reward_gold = -1
	assert_false(p_neg.is_valid_definition())


func test_deterministic_representative_anchor_computation() -> void:
	# Concave / C-shaped province: cells wrap around (1, 1) which is empty
	# [(0, 0), (1, 0), (2, 0), (0, 1), (0, 2), (1, 2), (2, 2)]
	# The arithmetic mean center is (1.0, 1.0).
	# Cell (1, 1) is NOT in the province.
	# The anchor algorithm MUST choose a cell belonging to the province.
	var c_cells: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(0, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)
	]
	var anchor: Vector2i = ProvinceDefinition.compute_representative_anchor(c_cells)
	assert_true(c_cells.has(anchor))

	# All 12 reference provinces must have anchors strictly within their own cells
	var ref_map := ProvinceMap.create_reference_map()
	for prov: ProvinceDefinition in ref_map.get_all_provinces():
		var prov_anchor: Vector2i = prov.representative_anchor
		assert_true(prov.has_cell(prov_anchor))


# =============================================================================
# Category 2: Control and Activation Rules
# =============================================================================

func test_majority_threshold_odd_and_even_sizes() -> void:
	var p := ProvinceDefinition.new()

	p.cells = [Vector2i(0, 0)] # Size 1 -> floor(1/2) + 1 = 1
	assert_eq(p.majority_threshold, 1)

	p.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)] # Size 4 -> floor(4/2) + 1 = 3
	assert_eq(p.majority_threshold, 3)

	p.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)] # Size 5 -> 3
	assert_eq(p.majority_threshold, 3)

	p.cells = [Vector2i(0,0), Vector2i(1,0), Vector2i(2,0), Vector2i(0,1), Vector2i(1,1), Vector2i(2,1)] # Size 6 -> 4
	assert_eq(p.majority_threshold, 4)

	# 11 cells -> 6
	var eleven_cells: Array[Vector2i] = []
	for i in range(11):
		eleven_cells.append(Vector2i(i, 0))
	p.cells = eleven_cells
	assert_eq(p.majority_threshold, 6)

	# 23 cells -> 12
	var twenty_three: Array[Vector2i] = []
	for i in range(23):
		twenty_three.append(Vector2i(i, 0))
	p.cells = twenty_three
	assert_eq(p.majority_threshold, 12)


func test_control_requires_absolute_majority_of_total_cells() -> void:
	var board := BoardState.new(Vector2i(5, 5))
	var p := ProvinceDefinition.new()
	p.id = &"test_prov"
	p.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)] # size 5, maj 3

	# Case A: 2 tiles owned by P1, 0 by P2, 3 empty cells.
	# Occupied percentage is 2/2 = 100%, but 2 < 3 (majority of total cells).
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(0, 0)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 0)))

	var state := ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.controller_id, 0) # NEUTRAL!
	assert_eq(state.lifecycle_state, ProvinceState.LifecycleState.NEUTRAL)
	assert_false(state.is_productive)

	# Case B: P1 places 3rd tile -> achieves majority!
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 0)))
	state = ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.controller_id, 1) # CONTROLLED!
	assert_eq(state.lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_INACTIVE) # Not full yet
	assert_false(state.is_productive)


func test_production_activation_requires_full_occupancy() -> void:
	var board := BoardState.new(Vector2i(5, 5))
	var p := ProvinceDefinition.new()
	p.id = &"test_prov"
	p.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)] # size 5, maj 3

	# P1 owns 3 tiles (0,0), (1,0), (2,0) -> Controlled inactive
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(0, 0)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 0)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 0)))

	var state := ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.controller_id, 1)
	assert_eq(state.empty_cells, 2)
	assert_false(state.is_productive)

	# Opponent P2 places in (3, 0)
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(3, 0)))
	state = ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.empty_cells, 1)
	assert_false(state.is_productive) # Still 1 empty cell

	# Opponent P2 places in (4, 0) -> 100% occupied!
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(4, 0)))
	state = ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.empty_cells, 0)
	assert_eq(state.controller_id, 1)
	assert_true(state.is_productive)
	assert_eq(state.lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE)


func test_fully_occupied_province_without_majority_is_neutral() -> void:
	var board := BoardState.new(Vector2i(4, 4))
	var p := ProvinceDefinition.new()
	p.id = &"even_prov"
	p.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)] # size 4, majority 3

	# 2 tiles P1, 2 tiles P2 -> tie at 50%
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(0, 0)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 0)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(0, 1)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(1, 1)))

	var state := ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.empty_cells, 0)
	assert_eq(state.controller_id, 0) # No majority!
	assert_false(state.is_productive)
	assert_eq(state.lifecycle_state, ProvinceState.LifecycleState.NEUTRAL)


func test_initial_starting_houses_province_states() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	# Player 1 has house at (0, 5) in west_haven (1/5 cells)
	var wh_state: ProvinceState = engine.get_province_state(&"west_haven")
	assert_not_null(wh_state)
	assert_eq(wh_state.p1_cells, 1)
	assert_eq(wh_state.p2_cells, 0)
	assert_eq(wh_state.empty_cells, 4)
	assert_eq(wh_state.controller_id, 0) # Neutral
	assert_false(wh_state.is_productive)

	# Player 2 has house at (11, 5) in east_march (1/5 cells)
	var em_state: ProvinceState = engine.get_province_state(&"east_march")
	assert_not_null(em_state)
	assert_eq(em_state.p1_cells, 0)
	assert_eq(em_state.p2_cells, 1)
	assert_eq(em_state.empty_cells, 4)
	assert_eq(em_state.controller_id, 0) # Neutral
	assert_false(em_state.is_productive)


func test_detached_snapshot_protection() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	var state: ProvinceState = engine.get_province_state(&"west_haven")
	state.controller_id = 1
	state.is_productive = true

	var fresh_state: ProvinceState = engine.get_province_state(&"west_haven")
	assert_eq(fresh_state.controller_id, 0)
	assert_false(fresh_state.is_productive)


# =============================================================================
# Category 3: Production Pipeline & Forecast Integration
# =============================================================================

func test_no_production_from_neutral_or_incomplete_provinces() -> void:
	var board := BoardState.new(Vector2i(12, 12))
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

	# Place only 2 tiles in west_haven: incomplete
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 4)))

	var res := ProductionService.calculate_turn_production(
		board, 1, 0, 100, catalog, 0, 0, 100, 100, ref_map
	)
	assert_eq(res.credited_gold, 2) # Only the 2 houses produce +1 gold each
	for rec in res.gain_records:
		assert_eq(rec.category, "ordinary")


func test_mixed_resource_provincial_production_and_gain_records() -> void:
	var board := BoardState.new(Vector2i(12, 12))
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

	# Fill central_crossing (11 cells): P1 owns 6 cells (majority), P2 owns 5 cells
	var cc_prov := ref_map.get_province_by_id(&"central_crossing")
	assert_not_null(cc_prov)

	for i in range(6):
		var tile := TileInstance.new(TileCatalog.HOUSE_ID, 1, cc_prov.cells[i])
		tile.placement_sequence = i + 1
		board.place_tile(tile)
	for i in range(6, 11):
		var tile := TileInstance.new(TileCatalog.HOUSE_ID, 2, cc_prov.cells[i])
		tile.placement_sequence = i + 1
		board.place_tile(tile)

	# P1 end turn resolution:
	# 6 houses = 6 gold
	# central_crossing = +2 Gold, +2 Military, +2 Faith
	var res := ProductionService.calculate_turn_production(
		board, 1, 0, 100, catalog, 0, 0, 100, 100, ref_map
	)
	assert_eq(res.credited_gold, 8) # 6 + 2
	assert_eq(res.credited_military, 2)
	assert_eq(res.credited_faith, 2)

	# Verify gain records
	var prov_records: Array[Dictionary] = []
	for rec in res.gain_records:
		if rec.category == "province":
			prov_records.append(rec)

	assert_eq(prov_records.size(), 3)
	assert_eq(prov_records[0].resource_type, ResourceType.Type.GOLD)
	assert_eq(prov_records[0].gain, 2)
	assert_eq(prov_records[0].province_id, &"central_crossing")
	assert_eq(prov_records[0].coords, cc_prov.representative_anchor)

	assert_eq(prov_records[1].resource_type, ResourceType.Type.MILITARY)
	assert_eq(prov_records[1].gain, 2)

	assert_eq(prov_records[2].resource_type, ResourceType.Type.FAITH)
	assert_eq(prov_records[2].gain, 2)


func test_recurring_provincial_production_to_controller_only() -> void:
	var board := BoardState.new(Vector2i(12, 12))
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

	var wh := ref_map.get_province_by_id(&"west_haven")
	# Fill west_haven for P1: 3 P1 tiles, 2 P2 tiles
	for i in range(3):
		board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, wh.cells[i]))
	for i in range(3, 5):
		board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, wh.cells[i]))

	# During P2's turn: P2 must NOT receive west_haven's reward!
	var res_p2 := ProductionService.calculate_turn_production(
		board, 2, 0, 100, catalog, 0, 0, 100, 100, ref_map
	)
	assert_eq(res_p2.credited_gold, 2) # P2 has 2 houses = +2 gold, 0 from west_haven
	for rec in res_p2.gain_records:
		assert_eq(rec.category, "ordinary")


func test_provincial_gold_compounds_into_bank_interest() -> void:
	var board := BoardState.new(Vector2i(12, 12))
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

	# Place bank for P1 with cycle ready to pay (turns: 3, progress: 2)
	var bank_tile := TileInstance.new(TileCatalog.BANK_ID, 1, Vector2i(0, 0))
	bank_tile.placement_sequence = 1
	bank_tile.periodic_cycle_progress = 2
	board.place_tile(bank_tile)

	# Fill west_haven for P1 (+2 gold)
	var wh := ref_map.get_province_by_id(&"west_haven")
	for i in range(5):
		var h := TileInstance.new(TileCatalog.HOUSE_ID, 1, wh.cells[i])
		h.placement_sequence = 2 + i
		board.place_tile(h)

	# P1 starts with 20 gold.
	# Ordinary: 5 houses = +5 gold -> running gold = 25.
	# Provincial: west_haven = +2 gold -> running gold = 27.
	# Bank interest: 5% on 27 gold = (27 * 5 + 50) / 100 = 185 / 100 = 1 gold!
	# Total gold = 28.
	var res := ProductionService.calculate_turn_production(
		board, 1, 20, 100, catalog, 0, 0, 100, 100, ref_map
	)
	assert_eq(res.resulting_gold, 28)
	assert_eq(res.credited_gold, 8) # 5 + 2 + 1


func test_production_forecast_purity_and_equivalence() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	# Initial forecast
	var f1 := engine.forecast_turn_production(1)
	assert_not_null(f1)
	assert_eq(f1.credited_gold, 1) # Only starting house

	# Repeat forecast: pure and immutable
	var f2 := engine.forecast_turn_production(1)
	assert_eq(f1.resulting_gold, f2.resulting_gold)
	assert_eq(engine.get_player(1).gold, 0)


func test_provincial_production_triggers_tri_pillar_victories() -> void:
	var board := BoardState.new(Vector2i(12, 12))
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

	# Fill north_glade (+2 Faith) for P1
	var ng := ref_map.get_province_by_id(&"north_glade")
	for c in ng.cells:
		board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, c))

	# Threshold for Faith = 2, starting faith = 0.
	# Houses produce gold, not faith.
	# Provincial production produces +2 Faith, triggering religious victory!
	var res := ProductionService.calculate_turn_production(
		board, 1, 0, 100, catalog, 0, 0, 100, 2, ref_map
	)
	assert_true(res.is_victory)
	assert_eq(res.winner_id, 1)
	assert_true(res.victory_paths.has(ResourceType.Type.FAITH))


# =============================================================================
# Category 4: Lifecycle, Signals and Integration
# =============================================================================

func test_province_activated_signal_emission() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	var activations: Array[Dictionary] = []
	engine.province_activated.connect(func(data: Dictionary) -> void:
		activations.append(data)
	)

	# P1 home province west_haven has 5 cells: (1,4), (2,4), (3,4), (0,5), (1,5).
	# Starting house is at (0, 5).
	# Remaining cells: (1,5), (1,4), (2,4), (3,4).
	var p1: PlayerState = engine._players[1]
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.placement_allowance = 4

	# Turn to Actions phase
	engine.resolve_acquisition_skip(1, 1)

	# Place at (1, 5) -> 2/5 cells: no activation
	var ok1 := engine.try_place_from_reserve(1, 1, Vector2i(1, 5), 0, engine.get_reserve_revision(1))
	assert_true(ok1)
	assert_eq(activations.size(), 0)

	# Place at (1, 4) -> 3/5 cells: majority achieved, but not 100% full -> no activation signal
	var ok2 := engine.try_place_from_reserve(1, 1, Vector2i(1, 4), 0, engine.get_reserve_revision(1))
	assert_true(ok2)
	assert_eq(activations.size(), 0)

	# Place at (2, 4) -> 4/5 cells: no activation
	var ok3 := engine.try_place_from_reserve(1, 1, Vector2i(2, 4), 0, engine.get_reserve_revision(1))
	assert_true(ok3)
	assert_eq(activations.size(), 0)

	# Place at (3, 4) -> 5/5 cells: 100% full under majority! MUST EMIT ACTIVATION!
	var ok4 := engine.try_place_from_reserve(1, 1, Vector2i(3, 4), 0, engine.get_reserve_revision(1))
	assert_true(ok4)
	assert_eq(activations.size(), 1)

	var act: Dictionary = activations[0]
	assert_eq(act.province_id, &"west_haven")
	assert_eq(act.controller_id, 1)
	assert_eq(act.triggering_cell, Vector2i(3, 4))
	assert_eq(act.previous_lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_INACTIVE)
	assert_eq(act.resulting_lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE)
	assert_eq(act.reward_gold, 2)


func test_opponent_placement_emits_activation_with_correct_controller() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	var activations: Array[Dictionary] = []
	engine.province_activated.connect(func(data: Dictionary) -> void:
		activations.append(data)
	)

	# P1 controls west_haven with 3 tiles at (0,5), (1,5), (1,4).
	# P1 also placed at (2,4).
	# P1 ends turn. Now it's P2's turn.
	# P2 places at (3, 4) which is adjacent and connected.
	# In this test, we verify the contract directly on try_place_from_reserve when P2 fills the last cell:
	var p1: PlayerState = engine._players[1]
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.placement_allowance = 3
	engine.resolve_acquisition_skip(1, 1)

	engine.try_place_from_reserve(1, 1, Vector2i(1, 5), 0, engine.get_reserve_revision(1))
	engine.try_place_from_reserve(1, 1, Vector2i(1, 4), 0, engine.get_reserve_revision(1))
	engine.try_place_from_reserve(1, 1, Vector2i(2, 4), 0, engine.get_reserve_revision(1))

	# Advance turn to P2
	engine.begin_turn_resolution(1)
	engine.complete_turn_resolution(1)

	# Give P2 an adjacent friendly bridgehead at (4, 4) in grand_bastion so (3, 4) has a friendly neighbor
	var p2_bridgehead := TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(4, 4))
	p2_bridgehead.placement_sequence = 10
	engine._board.place_tile(p2_bridgehead)

	var p2: PlayerState = engine._players[2]
	p2.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	engine.resolve_acquisition_skip(2, 2)

	# P2 places at (3, 4): P2 is placing, but P1 is controller of west_haven!
	var ok := engine.try_place_from_reserve(2, 2, Vector2i(3, 4), 0, engine.get_reserve_revision(2))
	assert_true(ok)
	assert_eq(activations.size(), 1)

	var act: Dictionary = activations[0]
	assert_eq(act.province_id, &"west_haven")
	assert_eq(act.controller_id, 1) # P1 is controller!
	assert_eq(act.triggering_cell, Vector2i(3, 4))
	assert_eq(act.resulting_lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE)


func test_restart_clears_activations_and_resets_provinces() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	var p1: PlayerState = engine._players[1]
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.placement_allowance = 4
	engine.resolve_acquisition_skip(1, 1)

	engine.try_place_from_reserve(1, 1, Vector2i(1, 5), 0, engine.get_reserve_revision(1))
	engine.try_place_from_reserve(1, 1, Vector2i(1, 4), 0, engine.get_reserve_revision(1))
	engine.try_place_from_reserve(1, 1, Vector2i(2, 4), 0, engine.get_reserve_revision(1))
	engine.try_place_from_reserve(1, 1, Vector2i(3, 4), 0, engine.get_reserve_revision(1))

	assert_eq(engine.get_recent_province_activations().size(), 1)

	# Restart
	assert_true(engine.restart_match())
	assert_eq(engine.get_recent_province_activations().size(), 0)

	var wh: ProvinceState = engine.get_province_state(&"west_haven")
	assert_eq(wh.controller_id, 0)
	assert_false(wh.is_productive)
	assert_eq(wh.p1_cells, 1)
	assert_eq(wh.empty_cells, 4)


func test_playable_multi_turn_controller_integration() -> void:
	# End-to-end playable scenario through MatchController over 4 full rounds (8 turns)
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	var activations: Array[Dictionary] = []
	engine.province_activated.connect(func(data: Dictionary) -> void:
		activations.append(data)
	)

	# Round 1 - Turn 1 (Player 1)
	var t1: int = engine.get_turn_id()
	engine._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	engine.resolve_acquisition_skip(1, t1)
	# Place at (1, 5) -> 2/5 cells in west_haven
	assert_true(engine.try_place_from_reserve(1, t1, Vector2i(1, 5), 0, engine.get_reserve_revision(1)))
	var res1 := engine.begin_turn_resolution(t1)
	assert_eq(res1.credited_gold, 2) # 2 houses (0,5 and 1,5), 0 province
	assert_true(engine.complete_turn_resolution(t1))

	# Round 1 - Turn 2 (Player 2)
	var t2: int = engine.get_turn_id()
	engine.resolve_acquisition_skip(2, t2)
	engine.begin_turn_resolution(t2)
	engine.complete_turn_resolution(t2)

	# Round 2 - Turn 3 (Player 1)
	# P1 has 1 house at (0,5), 1 at (1,5). P1 places at (1, 4) -> 3/5 cells!
	# ACHIEVES ABSOLUTE MAJORITY! State must become CONTROLLED_INACTIVE.
	var t3: int = engine.get_turn_id()
	engine._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	engine.resolve_acquisition_skip(1, t3)
	assert_true(engine.try_place_from_reserve(1, t3, Vector2i(1, 4), 0, engine.get_reserve_revision(1)))

	var wh_t3: ProvinceState = engine.get_province_state(&"west_haven")
	assert_eq(wh_t3.controller_id, 1)
	assert_eq(wh_t3.lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_INACTIVE)
	assert_false(wh_t3.is_productive)

	var res3 := engine.begin_turn_resolution(t3)
	assert_eq(res3.credited_gold, 3) # 3 houses, still 0 province
	assert_true(engine.complete_turn_resolution(t3))

	# Round 2 - Turn 4 (Player 2)
	var t4: int = engine.get_turn_id()
	engine.resolve_acquisition_skip(2, t4)
	engine.begin_turn_resolution(t4)
	engine.complete_turn_resolution(t4)

	# Round 3 - Turn 5 (Player 1)
	# P1 places at (2, 4) -> 4/5 cells in west_haven
	var t5: int = engine.get_turn_id()
	engine._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	engine.resolve_acquisition_skip(1, t5)
	assert_true(engine.try_place_from_reserve(1, t5, Vector2i(2, 4), 0, engine.get_reserve_revision(1)))
	engine.begin_turn_resolution(t5)
	engine.complete_turn_resolution(t5)

	# Round 3 - Turn 6 (Player 2)
	var t6: int = engine.get_turn_id()
	engine.resolve_acquisition_skip(2, t6)
	engine.begin_turn_resolution(t6)
	engine.complete_turn_resolution(t6)

	# Round 4 - Turn 7 (Player 1)
	# P1 places at (3, 4) -> 5/5 cells! 100% OCCUPANCY REACHED!
	# MUST ACTIVATE PROVINCE AND EMIT province_activated!
	var t7: int = engine.get_turn_id()
	engine._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	engine.resolve_acquisition_skip(1, t7)
	assert_true(engine.try_place_from_reserve(1, t7, Vector2i(3, 4), 0, engine.get_reserve_revision(1)))

	# Check activation signal
	assert_eq(activations.size(), 1)
	assert_eq(activations[0].province_id, &"west_haven")
	assert_eq(activations[0].controller_id, 1)

	# Check province state
	var wh_t7: ProvinceState = engine.get_province_state(&"west_haven")
	assert_eq(wh_t7.controller_id, 1)
	assert_true(wh_t7.is_productive)
	assert_eq(wh_t7.lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE)

	# Check forecast before resolution: 5 houses (+5) + west_haven (+2) = +7 gold
	var forecast: ProductionService.ProductionResult = engine.forecast_turn_production(1)
	assert_eq(forecast.credited_gold, 7)

	# Resolve turn: 5 houses (+5) + west_haven (+2) = +7 gold
	var res7 := engine.begin_turn_resolution(t7)
	assert_eq(res7.credited_gold, 7)
	assert_true(engine.complete_turn_resolution(t7))
