extends "res://tests/test_case.gd"

## Comprehensive test suite for I07-P02 Provincial Gameplay Engine (D144-D161).

const _MATCH_SCENE := preload("res://src/scenes/match/match.tscn")

const _EXPECTED_MATRIX: Array = [
	["northwest_ridge", "northwest_ridge", "northern_highlands", "northern_highlands", "northern_highlands", "northern_highlands", "northern_highlands", "northern_highlands", "north_glade", "northern_highlands", "northeast_reach", "northeast_reach"],
	["northwest_ridge", "northwest_ridge", "northern_highlands", "northern_highlands", "northern_highlands", "north_glade", "north_glade", "north_glade", "north_glade", "northern_highlands", "northeast_reach", "northeast_reach"],
	["northwest_ridge", "northwest_ridge", "northwest_ridge", "northern_highlands", "northern_highlands", "northern_highlands", "northern_highlands", "northern_highlands", "northern_highlands", "northern_highlands", "northern_highlands", "northeast_reach"],
	["northwest_ridge", "northwest_ridge", "northwest_ridge", "northern_highlands", "northern_highlands", "grand_bastion", "northern_highlands", "northern_highlands", "northeast_reach", "northeast_reach", "northeast_reach", "northeast_reach"],
	["northwest_ridge", "west_haven", "west_haven", "west_haven", "grand_bastion", "grand_bastion", "grand_bastion", "grand_bastion", "grand_bastion", "grand_bastion", "northeast_reach", "northeast_reach"],
	["west_haven", "west_haven", "grand_bastion", "grand_bastion", "grand_bastion", "grand_bastion", "central_crossing", "grand_bastion", "east_march", "east_march", "east_march", "east_march"],
	["southwest_valley", "southwest_valley", "southwest_valley", "grand_bastion", "central_crossing", "central_crossing", "central_crossing", "grand_bastion", "grand_bastion", "grand_bastion", "southeast_hills", "east_march"],
	["southwest_valley", "southwest_valley", "grand_bastion", "grand_bastion", "central_crossing", "central_crossing", "southern_plains", "southern_plains", "grand_bastion", "grand_bastion", "southeast_hills", "southeast_hills"],
	["southwest_valley", "southwest_valley", "grand_bastion", "grand_bastion", "central_crossing", "central_crossing", "central_crossing", "southern_plains", "grand_bastion", "southern_plains", "southeast_hills", "southeast_hills"],
	["southwest_valley", "southwest_valley", "southwest_valley", "central_crossing", "central_crossing", "southern_plains", "southern_plains", "southern_plains", "southern_plains", "southern_plains", "southeast_hills", "southeast_hills"],
	["southern_plains", "southwest_valley", "southern_plains", "southern_plains", "southern_plains", "southern_plains", "south_fen", "southern_plains", "southeast_hills", "southeast_hills", "southeast_hills", "southeast_hills"],
	["southern_plains", "southern_plains", "southern_plains", "south_fen", "south_fen", "south_fen", "south_fen", "southern_plains", "southern_plains", "southern_plains", "southern_plains", "southern_plains"],
]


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
	assert_eq(pmap.get_last_validation_error(), "")
	assert_eq(pmap.get_province_at(Vector2i(1, 0)).id, &"left_side")
	assert_eq(pmap.get_province_at(Vector2i(2, 1)).id, &"right_side")


func test_partition_validation_rejections() -> void:
	var pmap := ProvinceMap.new()

	# 1. Invalid board dimensions
	assert_false(pmap.validate_partition(Vector2i(0, 5)))
	assert_ne(pmap.get_last_validation_error(), "")
	assert_false(pmap.validate_partition(Vector2i(-4, -4)))

	# 2. Empty provinces
	assert_false(pmap.validate_partition(Vector2i(2, 2)))
	assert_ne(pmap.get_last_validation_error(), "")

	# 3. Duplicate province IDs
	var p1 := ProvinceDefinition.new()
	p1.id = &"dup_id"
	p1.cells = [Vector2i(0, 0)]
	var p2 := ProvinceDefinition.new()
	p2.id = &"dup_id"
	p2.cells = [Vector2i(1, 0)]
	pmap.provinces = [p1, p2]
	assert_false(pmap.validate_partition(Vector2i(2, 1)))
	assert_ne(pmap.get_last_validation_error(), "")
	assert_null(pmap.get_province_at(Vector2i(0, 0))) # Index invalidated!

	# 4. Out of bounds cell
	var p_oob := ProvinceDefinition.new()
	p_oob.id = &"p_oob"
	p_oob.cells = [Vector2i(0, 0), Vector2i(5, 5)]
	pmap.provinces = [p_oob]
	assert_false(pmap.validate_partition(Vector2i(2, 2)))
	assert_ne(pmap.get_last_validation_error(), "")

	# 5. Overlapping cells between provinces
	var p_a := ProvinceDefinition.new()
	p_a.id = &"p_a"
	p_a.cells = [Vector2i(0, 0), Vector2i(1, 0)]
	var p_b := ProvinceDefinition.new()
	p_b.id = &"p_b"
	p_b.cells = [Vector2i(1, 0), Vector2i(1, 1)]
	pmap.provinces = [p_a, p_b]
	assert_false(pmap.validate_partition(Vector2i(2, 2)))
	assert_ne(pmap.get_last_validation_error(), "")

	# 6. Missing cells (incomplete coverage)
	var p_inc := ProvinceDefinition.new()
	p_inc.id = &"p_inc"
	p_inc.cells = [Vector2i(0, 0)]
	pmap.provinces = [p_inc]
	assert_false(pmap.validate_partition(Vector2i(2, 2)))
	assert_ne(pmap.get_last_validation_error(), "")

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


func test_canonical_reference_map_exhaustive_fixture_and_anchor_stability() -> void:
	var ref_map: ProvinceMap = ProvinceMap.create_reference_map()
	assert_not_null(ref_map)

	# Verify all 144 cell-to-province assignments against independent canonical matrix
	for y: int in range(12):
		for x: int in range(12):
			var coords := Vector2i(x, y)
			var prov: ProvinceDefinition = ref_map.get_province_at(coords)
			assert_not_null(prov, "Cell %s must have a province" % str(coords))
			var expected_id: StringName = StringName(_EXPECTED_MATRIX[y][x])
			assert_eq(prov.id, expected_id, "Cell %s expected %s got %s" % [str(coords), expected_id, prov.id])

	# Exact approved reward configurations (D160, D161)
	var expected_rewards: Dictionary = {
		&"west_haven": [5, 2, 0, 0],
		&"east_march": [5, 2, 0, 0],
		&"north_glade": [5, 0, 0, 2],
		&"south_fen": [5, 0, 2, 0],
		&"northwest_ridge": [11, 2, 3, 0],
		&"northeast_reach": [11, 2, 3, 0],
		&"southwest_valley": [11, 2, 0, 3],
		&"southeast_hills": [11, 2, 0, 3],
		&"central_crossing": [11, 2, 2, 2],
		&"northern_highlands": [23, 0, 5, 4],
		&"grand_bastion": [23, 4, 4, 2],
		&"southern_plains": [23, 5, 0, 4],
	}

	for prov_id: StringName in expected_rewards:
		var cfg: Array = expected_rewards[prov_id]
		var prov: ProvinceDefinition = ref_map.get_province_by_id(prov_id)
		assert_not_null(prov, "Province %s must exist" % str(prov_id))
		assert_eq(prov.cell_count, cfg[0], "%s cell count" % str(prov_id))
		assert_eq(prov.reward_gold, cfg[1], "%s gold reward" % str(prov_id))
		assert_eq(prov.reward_military, cfg[2], "%s military reward" % str(prov_id))
		assert_eq(prov.reward_faith, cfg[3], "%s faith reward" % str(prov_id))

	# Anchor stability under cell order permutation
	for prov: ProvinceDefinition in ref_map.get_all_provinces():
		var original_anchor: Vector2i = prov.representative_anchor
		assert_true(prov.has_cell(original_anchor))

		# Reverse cells list
		var reversed_cells: Array[Vector2i] = prov.cells.duplicate()
		reversed_cells.reverse()
		var reversed_anchor: Vector2i = ProvinceDefinition.compute_representative_anchor(reversed_cells)
		assert_eq(reversed_anchor, original_anchor, "Anchor must be deterministic regardless of cell order")


func test_province_map_validation_lifecycle_and_diagnostics() -> void:
	# Test invalid map clears lookup index
	var pmap := ProvinceMap.new()
	var p1 := ProvinceDefinition.new()
	p1.id = &"partial"
	p1.cells = [Vector2i(0, 0)]
	pmap.provinces = [p1]

	assert_false(pmap.validate_partition(Vector2i(2, 2)))
	assert_ne(pmap.get_last_validation_error(), "")
	assert_null(pmap.get_province_at(Vector2i(0, 0)), "Invalid partition must clear lookup index")

	# Test enable_provinces = false behavior
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))
	assert_null(engine.get_province_map(), "Provinces must be null when enable_provinces is false")
	assert_eq(engine.get_province_states().size(), 0)

	# Test enable_provinces = false with explicit custom map: must be strictly disabled
	var custom_engine := MatchController.new()
	var custom_cfg := MatchConfig.new()
	custom_cfg.enable_provinces = false
	custom_cfg.province_map = ProvinceMap.create_reference_map()
	assert_true(custom_engine.initialize_match(custom_cfg))
	assert_null(custom_engine.get_province_map(), "Explicitly disabled province configuration must have null map")


func test_deterministic_representative_anchor_computation() -> void:
	# Concave / C-shaped province: cells wrap around (1, 1) which is empty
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

	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(0, 0)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 0)))

	var state := ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.controller_id, 0) # NEUTRAL!
	assert_eq(state.lifecycle_state, ProvinceState.LifecycleState.NEUTRAL)
	assert_false(state.is_productive)

	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 0)))
	state = ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.controller_id, 1) # CONTROLLED!
	assert_eq(state.lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_INACTIVE)
	assert_false(state.is_productive)


func test_production_activation_requires_full_occupancy() -> void:
	var board := BoardState.new(Vector2i(5, 5))
	var p := ProvinceDefinition.new()
	p.id = &"test_prov"
	p.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)] # size 5, maj 3

	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(0, 0)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 0)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 0)))

	var state := ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.controller_id, 1)
	assert_eq(state.empty_cells, 2)
	assert_false(state.is_productive)

	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(3, 0)))
	state = ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.empty_cells, 1)
	assert_false(state.is_productive)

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

	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(0, 0)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 0)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(0, 1)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(1, 1)))

	var state := ProvinceService.evaluate_single_province_state(board, p)
	assert_eq(state.empty_cells, 0)
	assert_eq(state.controller_id, 0)
	assert_false(state.is_productive)
	assert_eq(state.lifecycle_state, ProvinceState.LifecycleState.NEUTRAL)


func test_initial_starting_houses_province_states() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	var wh_state: ProvinceState = engine.get_province_state(&"west_haven")
	assert_not_null(wh_state)
	assert_eq(wh_state.p1_cells, 1)
	assert_eq(wh_state.p2_cells, 0)
	assert_eq(wh_state.empty_cells, 4)
	assert_eq(wh_state.controller_id, 0)
	assert_false(wh_state.is_productive)

	var em_state: ProvinceState = engine.get_province_state(&"east_march")
	assert_not_null(em_state)
	assert_eq(em_state.p1_cells, 0)
	assert_eq(em_state.p2_cells, 1)
	assert_eq(em_state.empty_cells, 4)
	assert_eq(em_state.controller_id, 0)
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


func test_province_activated_notification_integrity_and_reentrancy() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	var callback_results: Dictionary = {
		"observed_state": null,
		"reentrant_placement": true,
		"reentrant_resolution": true,
		"reentrant_restart": true,
		"reentrant_draw_skip": true,
	}

	engine.province_activated.connect(func(data: Dictionary) -> void:
		# 1. Authoritative state consistency inside callback
		callback_results["observed_state"] = engine.get_province_state(data["province_id"])

		# 2. Reentrancy lock checks: mutations MUST be rejected while notifying
		callback_results["reentrant_placement"] = engine.try_place_from_reserve(1, 1, Vector2i(4, 4), 0, engine.get_reserve_revision(1))
		callback_results["reentrant_resolution"] = (engine.begin_turn_resolution(1) != null)
		callback_results["reentrant_restart"] = engine.restart_match()
		callback_results["reentrant_draw_skip"] = engine.resolve_draw_skip(1, 1)

		# 3. Malicious subscriber mutating payload dictionary
		data["controller_id"] = 999
		data["reward_gold"] = 9999
	)

	var p1: PlayerState = engine._players[1]
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.placement_allowance = 4

	engine.resolve_acquisition_skip(1, 1)

	var ok1 := engine.try_place_from_reserve(1, 1, Vector2i(1, 5), 0, engine.get_reserve_revision(1))
	assert_true(ok1)
	var ok2 := engine.try_place_from_reserve(1, 1, Vector2i(1, 4), 0, engine.get_reserve_revision(1))
	assert_true(ok2)
	var ok3 := engine.try_place_from_reserve(1, 1, Vector2i(2, 4), 0, engine.get_reserve_revision(1))
	assert_true(ok3)
	var ok4 := engine.try_place_from_reserve(1, 1, Vector2i(3, 4), 0, engine.get_reserve_revision(1))
	assert_true(ok4)

	# Verify callback observed the committed productive state
	var observed: ProvinceState = callback_results["observed_state"]
	assert_not_null(observed)
	assert_eq(observed.lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE)
	assert_true(observed.is_productive)

	# Verify all reentrant mutation attempts were blocked
	assert_false(callback_results["reentrant_placement"], "Reentrant placement must be rejected")
	assert_false(callback_results["reentrant_resolution"], "Reentrant resolution must be rejected")
	assert_false(callback_results["reentrant_restart"], "Reentrant restart must be rejected")
	assert_false(callback_results["reentrant_draw_skip"], "Reentrant draw skip must be rejected")

	# Verify defensive payload isolation (internal activation record was NOT mutated by subscriber)
	var recent: Array[Dictionary] = engine.get_recent_province_activations()
	assert_eq(recent.size(), 1)
	assert_eq(recent[0]["controller_id"], 1, "Internal activation history must remain unmutated")
	assert_eq(recent[0]["reward_gold"], 2, "Internal reward record must remain unmutated")


# =============================================================================
# Category 3: Production Pipeline & Forecast Integration
# =============================================================================

func test_no_production_from_neutral_or_incomplete_provinces() -> void:
	var board := BoardState.new(Vector2i(12, 12))
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4)))
	board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 4)))

	var res := ProductionService.calculate_turn_production(
		board, 1, 0, 100, catalog, 0, 0, 100, 100, ref_map
	)
	assert_eq(res.credited_gold, 2)
	for rec in res.gain_records:
		assert_eq(rec.category, "ordinary")


func test_no_immediate_activation_reward() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	var p1: PlayerState = engine._players[1]
	p1.gold = 50
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.placement_allowance = 4
	engine.resolve_acquisition_skip(1, 1)

	engine.try_place_from_reserve(1, 1, Vector2i(1, 5), 0, engine.get_reserve_revision(1))
	engine.try_place_from_reserve(1, 1, Vector2i(1, 4), 0, engine.get_reserve_revision(1))
	engine.try_place_from_reserve(1, 1, Vector2i(2, 4), 0, engine.get_reserve_revision(1))

	# Pre-activation gold balance
	assert_eq(engine.get_player(1).gold, 50)

	# Place activating tile
	engine.try_place_from_reserve(1, 1, Vector2i(3, 4), 0, engine.get_reserve_revision(1))

	# Immediate post-activation balance: MUST STILL BE 50! No immediate reward credited! (D147)
	assert_eq(engine.get_player(1).gold, 50)


func test_mixed_resource_provincial_production_and_gain_records() -> void:
	var board := BoardState.new(Vector2i(12, 12))
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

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

	var res := ProductionService.calculate_turn_production(
		board, 1, 0, 100, catalog, 0, 0, 100, 100, ref_map
	)
	assert_eq(res.credited_gold, 8) # 6 + 2
	assert_eq(res.credited_military, 2)
	assert_eq(res.credited_faith, 2)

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
	for i in range(3):
		board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, wh.cells[i]))
	for i in range(3, 5):
		board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, wh.cells[i]))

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

	var bank_tile := TileInstance.new(TileCatalog.BANK_ID, 1, Vector2i(0, 0))
	bank_tile.placement_sequence = 1
	bank_tile.periodic_cycle_progress = 2
	board.place_tile(bank_tile)

	var wh := ref_map.get_province_by_id(&"west_haven")
	for i in range(5):
		var h := TileInstance.new(TileCatalog.HOUSE_ID, 1, wh.cells[i])
		h.placement_sequence = 2 + i
		board.place_tile(h)

	var res := ProductionService.calculate_turn_production(
		board, 1, 20, 100, catalog, 0, 0, 100, 100, ref_map
	)
	assert_eq(res.resulting_gold, 28)
	assert_eq(res.credited_gold, 8) # 5 + 2 + 1


func test_discriminating_bank_interest_compounding_threshold() -> void:
	# Discriminating test where provincial Gold crosses an interest rounding threshold (Section 4):
	# Starting Gold: 23
	# Ordinary production (5 houses): 5
	# Balance before provincial production: 28
	#   -> Without provincial gold, 5% interest on 28 would be (28*5 + 50)/100 = 190/100 = 1 gold!
	# Provincial production (west_haven): 2
	# Balance before bank interest: 30
	#   -> With provincial gold, 5% interest on 30 is (30*5 + 50)/100 = 200/100 = 2 gold!
	# Correct bank interest: 2
	# Incorrect interest without provincial Gold: 1
	# Expected final balance: 23 + 5 + 2 + 2 = 32
	var board := BoardState.new(Vector2i(12, 12))
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

	var bank_tile := TileInstance.new(TileCatalog.BANK_ID, 1, Vector2i(0, 0))
	bank_tile.placement_sequence = 1
	bank_tile.periodic_cycle_progress = 2 # Due turn! (3 turns cycle)
	board.place_tile(bank_tile)

	var wh := ref_map.get_province_by_id(&"west_haven")
	for i in range(5):
		var h := TileInstance.new(TileCatalog.HOUSE_ID, 1, wh.cells[i])
		h.placement_sequence = 2 + i
		board.place_tile(h)

	var res := ProductionService.calculate_turn_production(
		board, 1, 23, 100, catalog, 0, 0, 100, 100, ref_map
	)

	assert_eq(res.resulting_gold, 32, "Final balance must be 32 (compounding provincial gold)")
	assert_eq(res.credited_gold, 9, "Credited gold must be 5 + 2 + 2 = 9")

	# Verify gain record ordering: ordinary -> province -> interest (D152)
	var categories: Array[String] = []
	var interest_gain: int = 0
	for rec in res.gain_records:
		categories.append(rec.category)
		if rec.category == "interest":
			interest_gain = rec.gain

	assert_eq(interest_gain, 2, "Bank interest gain must be 2, proving provincial gold was compounded")
	assert_eq(categories.slice(0, 5), ["ordinary", "ordinary", "ordinary", "ordinary", "ordinary"])
	assert_eq(categories[5], "province")
	assert_eq(categories[6], "interest")


func test_production_forecast_purity_and_equivalence() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	assert_true(engine.initialize_match(config))

	var f1 := engine.forecast_turn_production(1)
	assert_not_null(f1)
	assert_eq(f1.credited_gold, 1)

	var f2 := engine.forecast_turn_production(1)
	assert_eq(f1.resulting_gold, f2.resulting_gold)
	assert_eq(engine.get_player(1).gold, 0)


func test_provincial_production_triggers_tri_pillar_victories() -> void:
	var board := BoardState.new(Vector2i(12, 12))
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

	var ng := ref_map.get_province_by_id(&"north_glade")
	for c in ng.cells:
		board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, c))

	var res := ProductionService.calculate_turn_production(
		board, 1, 0, 100, catalog, 0, 0, 100, 2, ref_map
	)
	assert_true(res.is_victory)
	assert_eq(res.winner_id, 1)
	assert_true(res.victory_paths.has(ResourceType.Type.FAITH))


func test_tri_pillar_and_combined_victories_via_provincial_production() -> void:
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

	# Helper to create a board with central_crossing (+2 Gold, +2 Mil, +2 Faith) active for P1
	var create_cc_board := func() -> BoardState:
		var b := BoardState.new(Vector2i(12, 12))
		var cc := ref_map.get_province_by_id(&"central_crossing")
		for i in range(6):
			b.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, cc.cells[i]))
		for i in range(6, 11):
			b.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, cc.cells[i]))
		return b

	# 1. Economic victory alone: gold threshold 8, starting gold 0 (6 houses = 6g + 2g prov = 8g)
	var b1: BoardState = create_cc_board.call()
	var res1 := ProductionService.calculate_turn_production(b1, 1, 0, 8, catalog, 0, 0, 100, 100, ref_map)
	assert_true(res1.is_victory)
	assert_eq(res1.victory_paths, [ResourceType.Type.GOLD])

	# 2. Military victory alone: mil threshold 2, starting mil 0
	var b2: BoardState = create_cc_board.call()
	var res2 := ProductionService.calculate_turn_production(b2, 1, 0, 100, catalog, 0, 0, 2, 100, ref_map)
	assert_true(res2.is_victory)
	assert_eq(res2.victory_paths, [ResourceType.Type.MILITARY])

	# 3. Religious victory alone: faith threshold 2, starting faith 0
	var b3: BoardState = create_cc_board.call()
	var res3 := ProductionService.calculate_turn_production(b3, 1, 0, 100, catalog, 0, 0, 100, 2, ref_map)
	assert_true(res3.is_victory)
	assert_eq(res3.victory_paths, [ResourceType.Type.FAITH])

	# 4. Double Victory (Military + Faith): thresholds mil 2, faith 2
	var b4: BoardState = create_cc_board.call()
	var res4 := ProductionService.calculate_turn_production(b4, 1, 0, 100, catalog, 0, 0, 2, 2, ref_map)
	assert_true(res4.is_victory)
	assert_eq(res4.victory_paths, [ResourceType.Type.MILITARY, ResourceType.Type.FAITH])

	# 5. Three-Pillar Triumph (Gold + Military + Faith): thresholds gold 8, mil 2, faith 2
	var b5: BoardState = create_cc_board.call()
	var res5 := ProductionService.calculate_turn_production(b5, 1, 0, 8, catalog, 0, 0, 2, 2, ref_map)
	assert_true(res5.is_victory)
	assert_eq(res5.victory_paths, [ResourceType.Type.GOLD, ResourceType.Type.MILITARY, ResourceType.Type.FAITH])


func test_treasury_saturation_and_no_spurious_activations() -> void:
	var board := BoardState.new(Vector2i(12, 12))
	var catalog := TileCatalog.new()
	var ref_map := ProvinceMap.create_reference_map()

	var wh := ref_map.get_province_by_id(&"west_haven")
	for c in wh.cells:
		board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, c))

	# Player starting with MAX_TREASURY - 2
	# 5 houses (+5) + 2 province (+2) = +7, but capped at MAX_TREASURY
	var starting: int = ProductionService.MAX_TREASURY - 2
	var res := ProductionService.calculate_turn_production(
		board, 1, starting, 1000, catalog, 0, 0, 1000, 1000, ref_map
	)
	assert_eq(res.resulting_gold, ProductionService.MAX_TREASURY)
	assert_eq(res.credited_gold, 2)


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

	var p1: PlayerState = engine._players[1]
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.placement_allowance = 4

	engine.resolve_acquisition_skip(1, 1)

	var ok1 := engine.try_place_from_reserve(1, 1, Vector2i(1, 5), 0, engine.get_reserve_revision(1))
	assert_true(ok1)
	assert_eq(activations.size(), 0)

	var ok2 := engine.try_place_from_reserve(1, 1, Vector2i(1, 4), 0, engine.get_reserve_revision(1))
	assert_true(ok2)
	assert_eq(activations.size(), 0)

	var ok3 := engine.try_place_from_reserve(1, 1, Vector2i(2, 4), 0, engine.get_reserve_revision(1))
	assert_true(ok3)
	assert_eq(activations.size(), 0)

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
	assert_eq(act.controller_id, 1)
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


func test_genuine_public_commands_multi_turn_integration() -> void:
	# Deterministic multi-turn integration test using exclusively public gameplay commands (Section 5):
	# - No direct mutation of private reserves (_players[p].reserve NOT used)
	# - No direct board mutation (_board.place_tile NOT used)
	# - 1 placement per turn
	# - Proposal count = 11 guarantees all definitions available for drafting
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.proposal_count = 11 # Full standard draft accessibility
	assert_true(engine.initialize_match(config))

	var activations: Array[Dictionary] = []
	engine.province_activated.connect(func(data: Dictionary) -> void:
		activations.append(data)
	)

	# -------------------------------------------------------------------------
	# Round 1 - Turn 1 (Player 1)
	# -------------------------------------------------------------------------
	var t1: int = engine.get_turn_id()
	var props1: Array[StringName] = engine.get_acquisition_proposals()
	var house_idx1: int = props1.find(&"house")
	assert_true(house_idx1 >= 0)
	assert_true(engine.resolve_acquisition_pick(1, t1, house_idx1))

	var reserve1: Array[StringName] = engine.get_player_reserve(1)
	var slot1: int = reserve1.find(&"house")
	assert_true(slot1 >= 0)
	assert_true(engine.try_place_from_reserve(1, t1, Vector2i(1, 5), slot1, engine.get_reserve_revision(1)))

	# Province is neutral (2/5 cells)
	var wh1: ProvinceState = engine.get_province_state(&"west_haven")
	assert_eq(wh1.controller_id, 0)
	assert_false(wh1.is_productive)
	assert_eq(activations.size(), 0)

	var res1 := engine.begin_turn_resolution(t1)
	assert_eq(res1.credited_gold, 2) # 2 houses, 0 province
	assert_true(engine.complete_turn_resolution(t1))

	# Round 1 - Turn 2 (Player 2): opponent skips draw and resolves
	var t2: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t2))
	assert_true(engine.begin_turn_resolution(t2) != null)
	assert_true(engine.complete_turn_resolution(t2))

	# -------------------------------------------------------------------------
	# Round 2 - Turn 3 (Player 1) -> Majority control reached!
	# -------------------------------------------------------------------------
	var t3: int = engine.get_turn_id()
	var props3: Array[StringName] = engine.get_acquisition_proposals()
	var house_idx3: int = props3.find(&"house")
	assert_true(engine.resolve_acquisition_pick(1, t3, house_idx3))

	var slot3: int = engine.get_player_reserve(1).find(&"house")
	assert_true(engine.try_place_from_reserve(1, t3, Vector2i(1, 4), slot3, engine.get_reserve_revision(1)))

	# P1 now has 3/5 cells -> Majority reached, but not full -> CONTROLLED_INACTIVE
	var wh3: ProvinceState = engine.get_province_state(&"west_haven")
	assert_eq(wh3.controller_id, 1)
	assert_eq(wh3.lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_INACTIVE)
	assert_false(wh3.is_productive)
	assert_eq(activations.size(), 0)

	var res3 := engine.begin_turn_resolution(t3)
	assert_eq(res3.credited_gold, 3) # 3 houses, 0 province
	assert_true(engine.complete_turn_resolution(t3))

	# Round 2 - Turn 4 (Player 2)
	var t4: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t4))
	assert_true(engine.begin_turn_resolution(t4) != null)
	assert_true(engine.complete_turn_resolution(t4))

	# -------------------------------------------------------------------------
	# Round 3 - Turn 5 (Player 1) -> 4/5 cells
	# -------------------------------------------------------------------------
	var t5: int = engine.get_turn_id()
	var props5: Array[StringName] = engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(1, t5, props5.find(&"house")))
	var slot5: int = engine.get_player_reserve(1).find(&"house")
	assert_true(engine.try_place_from_reserve(1, t5, Vector2i(2, 4), slot5, engine.get_reserve_revision(1)))

	var wh5: ProvinceState = engine.get_province_state(&"west_haven")
	assert_eq(wh5.controller_id, 1)
	assert_eq(wh5.empty_cells, 1)
	assert_false(wh5.is_productive)

	var res5 := engine.begin_turn_resolution(t5)
	assert_eq(res5.credited_gold, 4)
	assert_true(engine.complete_turn_resolution(t5))

	# Round 3 - Turn 6 (Player 2)
	var t6: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t6))
	assert_true(engine.begin_turn_resolution(t6) != null)
	assert_true(engine.complete_turn_resolution(t6))

	# -------------------------------------------------------------------------
	# Round 4 - Turn 7 (Player 1) -> 5/5 cells: FULL OCCUPANCY ACTIVATION!
	# -------------------------------------------------------------------------
	var t7: int = engine.get_turn_id()
	var props7: Array[StringName] = engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(1, t7, props7.find(&"house")))
	var gold_before_placement: int = engine.get_player(1).gold
	var slot7: int = engine.get_player_reserve(1).find(&"house")

	assert_true(engine.try_place_from_reserve(1, t7, Vector2i(3, 4), slot7, engine.get_reserve_revision(1)))

	# Check EXACTLY ONE activation event emitted
	assert_eq(activations.size(), 1)
	assert_eq(activations[0]["province_id"], &"west_haven")
	assert_eq(activations[0]["controller_id"], 1)
	assert_eq(activations[0]["triggering_cell"], Vector2i(3, 4))
	assert_eq(activations[0]["resulting_lifecycle_state"], ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE)

	# Verify NO IMMEDIATE RESOURCE CREDIT (D147)
	assert_eq(engine.get_player(1).gold, gold_before_placement, "Activation must not credit resources immediately")

	# Verify province state is now productive
	var wh7: ProvinceState = engine.get_province_state(&"west_haven")
	assert_eq(wh7.controller_id, 1)
	assert_true(wh7.is_productive)
	assert_eq(wh7.lifecycle_state, ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE)

	# Verify pure forecast incorporates provincial reward: 5 houses (+5) + west_haven (+2) = 7
	var forecast7 := engine.forecast_turn_production(1)
	assert_eq(forecast7.credited_gold, 7)

	# End turn resolution: credits 5 houses + 2 west_haven = 7 gold!
	var res7 := engine.begin_turn_resolution(t7)
	assert_eq(res7.credited_gold, 7)
	assert_true(engine.complete_turn_resolution(t7))

	# -------------------------------------------------------------------------
	# Round 4 - Turn 8 (Player 2) -> Opponent turn: receives ZERO provincial rewards
	# -------------------------------------------------------------------------
	var t8: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t8))
	var res8 := engine.begin_turn_resolution(t8)
	assert_eq(res8.credited_gold, 1) # Only P2's starting house, 0 province
	assert_true(engine.complete_turn_resolution(t8))

	# -------------------------------------------------------------------------
	# Round 5 - Turn 9 (Player 1) -> Recurring provincial production!
	# -------------------------------------------------------------------------
	var t9: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t9))
	# P1 places no tiles, just ends turn
	var res9 := engine.begin_turn_resolution(t9)
	assert_eq(res9.credited_gold, 7, "Recurring provincial production must credit +2 again")
	assert_true(engine.complete_turn_resolution(t9))
	assert_eq(activations.size(), 1, "No duplicate activation signal on recurring turns")


func test_presentation_scheduler_compatibility_with_province_records() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var screen: MatchScreen = _MATCH_SCENE.instantiate() as MatchScreen
	screen.economy_animation_scale = 1.0
	tree.root.add_child(screen)
	await tree.process_frame

	var gen: int = screen._match.get_match_generation()
	var tid: int = screen._match.get_turn_id()

	# Create production result with ordinary, provincial, and bank interest
	var res := ProductionService.ProductionResult.new()
	res.starting_gold = 10
	res.starting_military = 0
	res.starting_faith = 0

	var ref_map := ProvinceMap.create_reference_map()
	var wh := ref_map.get_province_by_id(&"west_haven")
	var cc := ref_map.get_province_by_id(&"central_crossing")

	# 1. Ordinary building record
	res.gain_records.append({
		"coords": Vector2i(0, 5),
		"player_id": 1,
		"resource_type": ResourceType.Type.GOLD,
		"tile_id": &"house",
		"sequence": 1,
		"category": "ordinary",
		"is_interest": false,
		"gain": 1,
		"amount": 1,
	})

	# 2. Provincial gain records (west_haven +2 gold, central_crossing +2 mil, +2 faith)
	res.gain_records.append({
		"coords": wh.representative_anchor,
		"player_id": 1,
		"resource_type": ResourceType.Type.GOLD,
		"province_id": &"west_haven",
		"sequence": 1001,
		"category": "province",
		"is_interest": false,
		"gain": 2,
		"amount": 2,
	})
	res.gain_records.append({
		"coords": cc.representative_anchor,
		"player_id": 1,
		"resource_type": ResourceType.Type.MILITARY,
		"province_id": &"central_crossing",
		"sequence": 1009,
		"category": "province",
		"is_interest": false,
		"gain": 2,
		"amount": 2,
	})
	res.gain_records.append({
		"coords": cc.representative_anchor,
		"player_id": 1,
		"resource_type": ResourceType.Type.FAITH,
		"province_id": &"central_crossing",
		"sequence": 1009,
		"category": "province",
		"is_interest": false,
		"gain": 2,
		"amount": 2,
	})

	# 3. Bank interest record
	res.gain_records.append({
		"coords": Vector2i(0, 0),
		"player_id": 1,
		"resource_type": ResourceType.Type.GOLD,
		"tile_id": &"bank",
		"sequence": 2000,
		"category": "interest",
		"is_interest": true,
		"gain": 1,
		"amount": 1,
	})

	res.resulting_gold = 14 # 10 + 1 + 2 + 1
	res.resulting_military = 2
	res.resulting_faith = 2
	res.credited_gold = 4
	res.credited_military = 2
	res.credited_faith = 2

	var duration: float = screen._schedule_production_presentation(gen, tid, res)
	assert_true(duration > 0.0 and duration <= 2.50, "Presentation duration must be bounded <= 2.5s (got %f)" % duration)

	# Step to completion
	screen._economy_tween.custom_step(duration + 0.1)
	assert_eq(screen._displayed_gold, 14, "Displayed gold must match authoritative resulting gold")
	assert_eq(screen._displayed_military, 2, "Displayed military must match authoritative resulting military")
	assert_eq(screen._displayed_faith, 2, "Displayed faith must match authoritative resulting faith")

	# Verify restart cleans up cleanly without stale state
	screen._match.restart_match()
	assert_null(screen._economy_tween, "Restart must clear economy tween")
	screen.free()
