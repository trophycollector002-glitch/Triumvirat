extends "res://tests/test_case.gd"


func test_initial_state_and_turn_lifecycle() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))

	assert_eq(match_engine.get_state(), MatchController.State.PLAYER_TURN)
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACQUISITION)
	assert_eq(match_engine.get_active_player_id(), 1)
	assert_eq(match_engine.get_round_number(), 1)
	var turn_id: int = match_engine.get_turn_id()

	# Both reserves start empty
	assert_eq(match_engine.get_player_reserve(1).size(), 0)
	assert_eq(match_engine.get_player_reserve(2).size(), 0)
	assert_eq(match_engine.get_reserve_capacity(), 6)

	# Start of turn 1 production (+1 gold for P1 from starting House)
	assert_eq(match_engine.get_player(1).gold, 1)
	assert_eq(match_engine.get_player(2).gold, 0)
	assert_eq(match_engine.get_player(1).placement_allowance, 1)

	# Premature placement and end-turn rejected during ACQUISITION phase
	assert_false(match_engine.end_turn(turn_id), "Cannot end turn during acquisition phase")
	assert_false(match_engine.can_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, match_engine.get_reserve_revision(1)),
		"Cannot place tile during acquisition phase")
	assert_false(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, match_engine.get_reserve_revision(1)))

	# 3 distinct proposals available
	var proposals: Array[StringName] = match_engine.get_acquisition_proposals()
	assert_eq(proposals.size(), 3)
	assert_ne(proposals[0], proposals[1])
	assert_ne(proposals[1], proposals[2])
	assert_ne(proposals[0], proposals[2])

	# Resolve acquisition by picking proposal 0
	var chosen: StringName = proposals[0]
	assert_true(match_engine.resolve_acquisition_pick(1, turn_id, 0))
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(match_engine.get_acquisition_proposals().size(), 0, "Proposals cleared after resolution")
	assert_eq(match_engine.get_player_reserve(1), [chosen])

	# Repeated acquisition in same turn rejected
	assert_false(match_engine.resolve_acquisition_pick(1, turn_id, 0))
	assert_false(match_engine.resolve_acquisition_skip(1, turn_id))

	# Inactive player and stale turn token rejected
	assert_false(match_engine.resolve_acquisition_pick(2, turn_id, 0))
	assert_false(match_engine.resolve_acquisition_pick(1, turn_id - 1, 0))


func test_proposal_generation_and_deterministic_sampling() -> void:
	var match_engine := MatchController.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	match_engine.set_rng(rng)
	assert_true(match_engine.initialize_match(MatchConfig.new()))

	var proposals: Array[StringName] = match_engine.get_acquisition_proposals()
	assert_eq(proposals.size(), 3)

	# Proposal stability: snapshots are detached and unchanging during phase
	var snapshot_1: Array[StringName] = match_engine.get_acquisition_proposals()
	var snapshot_2: Array[StringName] = match_engine.get_acquisition_proposals()
	assert_eq(snapshot_1, snapshot_2)
	snapshot_1.clear()
	assert_eq(match_engine.get_acquisition_proposals().size(), 3, "Snapshots must not mutate domain state")

	# Subsequent turns generate fresh proposals
	var turn_id: int = match_engine.get_turn_id()
	assert_true(match_engine.resolve_acquisition_skip(1, turn_id))
	assert_true(match_engine.end_turn(turn_id))

	# Player 2 turn
	turn_id = match_engine.get_turn_id()
	assert_eq(match_engine.get_active_player_id(), 2)
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACQUISITION)
	var p2_proposals: Array[StringName] = match_engine.get_acquisition_proposals()
	assert_eq(p2_proposals.size(), 3)


func test_anti_blocking_guarantee_scenarios() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()

	# Scenario 1: Empty reserve at game start.
	# Starting House at (0, 5) has Grass on North, East, South, West.
	# All 4 catalog tiles have Grass on at least one edge, so all 4 can connect:
	# - House connects at (1, 5) [West Grass == East Grass]
	# - Road Curve connects at (1, 5) [West Grass == East Grass]
	# - Straight Road connects at (0, 4) [South Grass == North Grass]
	# - Road End connects at (0, 4) [South Grass == North Grass]
	assert_false(match_engine.has_placeable_tile_in_reserve(1), "Empty reserve has no placeable tile")
	assert_true(match_engine.is_definition_placeable_on_board(1, &"house"))
	assert_true(match_engine.is_definition_placeable_on_board(1, &"road_curve"))
	assert_true(match_engine.is_definition_placeable_on_board(1, &"straight_road"))
	assert_true(match_engine.is_definition_placeable_on_board(1, &"road_end"))

	# Proposals must contain at least one placeable definition
	var proposals: Array[StringName] = match_engine.get_acquisition_proposals()
	assert_eq(proposals.size(), 3)
	var has_placeable: bool = false
	for prop: StringName in proposals:
		if match_engine.is_definition_placeable_on_board(1, prop):
			has_placeable = true
			break
	assert_true(has_placeable, "Proposals must guarantee at least one placeable tile when reserve has none")

	# Anti-blocking is non-coercive: player can skip
	assert_true(match_engine.resolve_acquisition_skip(1, turn_id))
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(match_engine.get_player_reserve(1).size(), 0)

	# Scenario 2: Unplaceable definition check.
	# A tile with all edges = ROAD cannot connect to starting House (which only has Grass edges).
	var all_road_def := TileDefinition.new()
	all_road_def.id = &"four_way_road"
	all_road_def.display_name = "Carrefour"
	all_road_def.texture_path = "res://assets/tiles/straight_road.png"
	all_road_def.edge_north = TileDefinition.EDGE_ROAD
	all_road_def.edge_east = TileDefinition.EDGE_ROAD
	all_road_def.edge_south = TileDefinition.EDGE_ROAD
	all_road_def.edge_west = TileDefinition.EDGE_ROAD
	match_engine._catalog._definitions[&"four_way_road"] = all_road_def

	assert_false(match_engine.is_definition_placeable_on_board(1, &"four_way_road"),
		"Four-way road tile cannot connect to a starting House with only Grass edges")

	# Scenario 3: Nonempty reserve with only unplaceable tile.
	var p1: PlayerState = match_engine._players[1]
	p1.reserve = [&"four_way_road"]
	assert_false(match_engine.has_placeable_tile_in_reserve(1),
		"Reserve with only four_way_road has no placeable tile")

	# Scenario 4: Reserve ALREADY contains a placeable tile (e.g. House).
	p1.reserve = [&"house"]
	assert_true(match_engine.has_placeable_tile_in_reserve(1),
		"Reserve with House has a placeable tile")


func test_reserve_capacity_and_replacement_workflow() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()
	var p1: PlayerState = match_engine._players[1]

	# Fill reserve to full capacity (6 tiles)
	p1.reserve = [&"straight_road", &"straight_road", &"road_end", &"road_end", &"road_curve", &"road_curve"]
	assert_eq(p1.get_reserve_count(), 6)
	assert_true(match_engine.is_reserve_full(1))

	# Acquisition pick when full must be rejected
	assert_false(match_engine.resolve_acquisition_pick(1, turn_id, 0),
		"Acquisition pick must be rejected when reserve is full")

	# Replacement with invalid slot index rejected
	assert_false(match_engine.resolve_acquisition_replace(1, turn_id, 0, -1))
	assert_false(match_engine.resolve_acquisition_replace(1, turn_id, 0, 6))

	# Valid replacement of slot 2 (road_end) with proposal 0
	var proposals: Array[StringName] = match_engine.get_acquisition_proposals()
	var new_tile: StringName = proposals[0]
	assert_true(match_engine.resolve_acquisition_replace(1, turn_id, 0, 2))
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(p1.get_reserve_count(), 6, "Capacity remains 6 after replacement")
	assert_eq(p1.reserve[2], new_tile, "Slot 2 must be replaced with the new tile")


func test_placement_from_reserve_and_compaction_safety() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()
	var p1: PlayerState = match_engine._players[1]

	# Populate P1 reserve with [road_curve, house, straight_road]
	p1.reserve = [&"road_curve", &"house", &"straight_road"]

	# Transition to ACTIONS phase via skip
	assert_true(match_engine.resolve_acquisition_skip(1, turn_id))
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)

	var revision: int = match_engine.get_reserve_revision(1)
	# Slot 0 is road_curve (West is Grass). Can place at (1, 5) East of starting House.
	assert_true(match_engine.can_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"road_curve"))

	# Stale definition safety: if caller expects "house" at slot 0, must be rejected
	assert_false(match_engine.can_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"house"),
		"Stale selection expecting wrong definition must be rejected")
	assert_false(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"house"))

	# Execute successful placement from slot 0
	assert_true(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"road_curve"))
	assert_eq(match_engine.get_tile(Vector2i(1, 5)).definition_id, &"road_curve")
	assert_eq(p1.placement_allowance, 0)

	# Reserve was compacted: slot 0 is now "house", slot 1 is now "straight_road"
	assert_eq(p1.reserve, [&"house", &"straight_road"])

	# Re-attempting placement from old slot 0 with expected "road_curve" fails (now contains house)
	assert_false(match_engine.try_place_from_reserve(1, turn_id, Vector2i(2, 5), 0, revision, &"road_curve"))

	# A fresh selection also fails because the allowance was consumed.
	revision = match_engine.get_reserve_revision(1)
	assert_false(match_engine.can_place_from_reserve(1, turn_id, Vector2i(2, 5), 0, revision, &"house"))

	# But reserve consultation is permitted (returns detached view of reserve)
	var remaining: Array[StringName] = match_engine.get_player_reserve(1)
	assert_eq(remaining.size(), 2)
	assert_eq(remaining[0], &"house")
	assert_eq(remaining[1], &"straight_road")


func test_victory_suppresses_acquisition() -> void:
	var match_engine := MatchController.new()
	var config := MatchConfig.new()
	config.starting_gold = 19
	config.victory_gold_threshold = 20
	assert_true(match_engine.initialize_match(config))

	# Turn 1 starts: P1 gets +1 gold production -> gold = 20 >= 20 threshold!
	# Victory reached immediately!
	assert_eq(match_engine.get_state(), MatchController.State.MATCH_OVER)
	assert_eq(match_engine.get_winner_id(), 1)
	assert_eq(match_engine.get_acquisition_proposals().size(), 0,
		"Victory must suppress proposal generation")
	assert_false(match_engine.resolve_acquisition_pick(1, 1, 0))


func test_restart_resets_both_reserves_and_starts_clean_turn_1() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()

	# Give P1 and P2 items in reserve
	match_engine._players[1].reserve = [&"house", &"straight_road"]
	match_engine._players[2].reserve = [&"road_curve"]

	# Restart match
	assert_true(match_engine.restart_match())
	assert_eq(match_engine.get_state(), MatchController.State.PLAYER_TURN)
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACQUISITION)
	assert_eq(match_engine.get_active_player_id(), 1)
	assert_eq(match_engine.get_round_number(), 1)

	# Corrected AC-PLACE-12:
	# Both reserves empty
	assert_eq(match_engine.get_player_reserve(1).size(), 0)
	assert_eq(match_engine.get_player_reserve(2).size(), 0)
	# P1 has 1 gold (after turn 1 production), P2 has 0 gold
	assert_eq(match_engine.get_player(1).gold, 1)
	assert_eq(match_engine.get_player(2).gold, 0)
	# P1 enters acquisition phase with 3 proposals
	assert_eq(match_engine.get_acquisition_proposals().size(), 3)


func test_catalog_size_edge_cases_and_empty_catalog() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()

	# Case 1: Catalog with 2 definitions (< proposal_count 3)
	var house_def: TileDefinition = match_engine._catalog._definitions[&"house"]
	var road_def: TileDefinition = match_engine._catalog._definitions[&"straight_road"]
	match_engine._catalog._definitions = {
		&"house": house_def,
		&"straight_road": road_def,
	}
	match_engine._catalog._ordered_definitions = [house_def, road_def]
	match_engine._generate_proposals()
	var proposals: Array[StringName] = match_engine.get_acquisition_proposals()
	assert_eq(proposals.size(), 2, "Must return exactly available definitions when catalog < proposal_count")
	assert_ne(proposals[0], proposals[1], "Must not contain duplicates")

	# Case 2: Catalog with 1 definition
	match_engine._catalog._definitions = {
		&"house": house_def,
	}
	match_engine._catalog._ordered_definitions = [house_def]
	match_engine._generate_proposals()
	proposals = match_engine.get_acquisition_proposals()
	assert_eq(proposals.size(), 1)
	assert_eq(proposals[0], &"house")

	# Case 3: Empty catalog
	match_engine._catalog._definitions.clear()
	match_engine._catalog._ordered_definitions.clear()
	match_engine._generate_proposals()
	proposals = match_engine.get_acquisition_proposals()
	assert_eq(proposals.size(), 0, "Empty catalog returns 0 proposals without crash")
	# Player can skip without deadlock
	assert_true(match_engine.resolve_acquisition_skip(1, turn_id))
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)


func test_anti_blocking_single_compatible_definition_and_no_compatible_definition() -> void:
	var match_engine := MatchController.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99999
	match_engine.set_rng(rng)
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()

	# Define an unplaceable tile (all Road edges)
	var all_road := TileDefinition.new()
	all_road.id = &"unplaceable_road"
	all_road.display_name = "Route isolee"
	all_road.texture_path = "res://assets/tiles/straight_road.png"
	all_road.edge_north = TileDefinition.EDGE_ROAD
	all_road.edge_east = TileDefinition.EDGE_ROAD
	all_road.edge_south = TileDefinition.EDGE_ROAD
	all_road.edge_west = TileDefinition.EDGE_ROAD

	# Catalog with 3 unplaceable definitions and exactly 1 placeable definition (&"house")
	var unplaceable_2 := all_road.duplicate() as TileDefinition
	unplaceable_2.id = &"unplaceable_2"
	var unplaceable_3 := all_road.duplicate() as TileDefinition
	unplaceable_3.id = &"unplaceable_3"

	match_engine._catalog._definitions = {
		&"house": match_engine._catalog.get_definition(&"house"),
		&"unplaceable_road": all_road,
		&"unplaceable_2": unplaceable_2,
		&"unplaceable_3": unplaceable_3,
	}

	# Anti-blocking guarantee must guarantee &"house" is present
	match_engine._generate_proposals()
	var proposals: Array[StringName] = match_engine.get_acquisition_proposals()
	assert_eq(proposals.size(), 3)
	assert_true(&"house" in proposals, "The single placeable definition must be guaranteed")

	# Final proposal order is randomized (guaranteed definition is not systematically index 0)
	var positions: Dictionary = {0: 0, 1: 0, 2: 0}
	for seed_val: int in range(10):
		var test_rng := RandomNumberGenerator.new()
		test_rng.seed = seed_val * 42 + 7
		match_engine.set_rng(test_rng)
		match_engine._generate_proposals()
		var p: Array[StringName] = match_engine.get_acquisition_proposals()
		var idx: int = p.find(&"house")
		if idx >= 0:
			positions[idx] += 1
	# Positions must not be all at index 0 across different seeds
	assert_true(positions[0] < 10, "Guaranteed proposal position must be randomized")

	# Case where NO definition in catalog is placeable
	match_engine._catalog._definitions = {
		&"unplaceable_road": all_road,
		&"unplaceable_2": unplaceable_2,
		&"unplaceable_3": unplaceable_3,
	}
	match_engine._generate_proposals()
	proposals = match_engine.get_acquisition_proposals()
	assert_eq(proposals.size(), 3)
	# Player can skip without deadlock
	assert_true(match_engine.resolve_acquisition_skip(1, turn_id))


func test_reserve_edge_cases_and_multiple_placement_allowances() -> void:
	var match_engine := MatchController.new()
	var config := MatchConfig.new()
	config.max_placements_per_turn = 2
	assert_true(match_engine.initialize_match(config))
	var turn_id: int = match_engine.get_turn_id()
	var p1: PlayerState = match_engine._players[1]
	for id: StringName in [&"house", &"house", &"road_curve"]:
		assert_true(p1.add_to_reserve(id, match_engine.get_reserve_capacity()))
	var revision: int = match_engine.get_player(1).reserve_revision

	assert_true(match_engine.resolve_acquisition_skip(1, turn_id))
	assert_eq(match_engine.get_reserve_revision(1), revision)
	assert_true(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"house"))
	assert_eq(p1.placement_allowance, 1)
	assert_eq(p1.reserve, [&"house", &"road_curve"])
	assert_eq(match_engine.get_reserve_revision(1), revision + 1)
	assert_eq(match_engine.get_reserve_revision(2), 0)

	var target := Vector2i(2, 5)
	var stale: PlacementDiagnostics = match_engine.get_placement_diagnostics_from_reserve(
		1, turn_id, target, 0, revision, &"house")
	assert_false(stale.is_valid)
	assert_false(stale.is_reserve_revision_valid)
	assert_true(stale.is_definition_valid, "The identical definition must still be rejected")
	assert_false(match_engine.can_place_from_reserve(1, turn_id, target, 0, revision))
	assert_false(match_engine.try_place_from_reserve(1, turn_id, target, 0, revision))
	assert_false(match_engine.try_place_tile(1, turn_id, target, &"house", revision))
	assert_null(match_engine.get_tile(target))
	assert_eq(p1.placement_allowance, 1)
	assert_eq(p1.get_reserve_count(), 2)

	var fresh_revision: int = match_engine.get_reserve_revision(1)
	assert_true(match_engine.try_place_from_reserve(1, turn_id, target, 0, fresh_revision, &"house"))
	assert_eq(p1.placement_allowance, 0)
	assert_eq(p1.reserve, [&"road_curve"])
	assert_false(match_engine.try_place_from_reserve(
		1, turn_id, Vector2i(3, 5), 0, match_engine.get_reserve_revision(1)))

	# Replacing a definition with an identical one invalidates old snapshots as well.
	p1.reserve = [&"house", &"house", &"house", &"house", &"house", &"house"]
	assert_true(match_engine.is_reserve_full(1))
	match_engine._turn_phase = MatchController.TurnPhase.ACQUISITION
	match_engine._current_proposals = [&"house", &"straight_road", &"road_curve"]
	var before_replace: int = match_engine.get_reserve_revision(1)
	assert_true(match_engine.resolve_acquisition_replace(1, turn_id, 0, 0))
	assert_eq(match_engine.get_reserve_revision(1), before_replace + 1)
	assert_eq(p1.get_reserve_count(), 6)
	assert_eq(p1.reserve[0], &"house")


func test_hypothetical_compatibility_and_authorized_diagnostics_are_independent() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var player: PlayerState = match_engine._players[1]
	assert_true(player.add_to_reserve(&"house", 6))
	var turn_id: int = match_engine.get_turn_id()
	var revision: int = match_engine.get_reserve_revision(1)
	var target := Vector2i(1, 5)
	assert_true(match_engine.is_definition_placeable_on_board(1, &"house"))
	var phase_block: PlacementDiagnostics = match_engine.get_placement_diagnostics(1, turn_id, target, &"house")
	assert_false(phase_block.is_action_phase)
	assert_false(phase_block.is_valid)
	assert_false(match_engine.can_place_tile(1, turn_id, target, &"house"))
	assert_false(match_engine.try_place_tile(1, turn_id, target, &"house", revision))
	assert_true(match_engine.resolve_acquisition_skip(1, turn_id))
	assert_true(match_engine.is_definition_placeable_on_board(1, &"road_curve"))
	var missing: PlacementDiagnostics = match_engine.get_placement_diagnostics(1, turn_id, target, &"road_curve")
	assert_false(missing.is_definition_valid)
	assert_false(missing.is_valid)
	assert_false(match_engine.can_place_tile(1, turn_id, target, &"road_curve"))
	assert_false(match_engine.try_place_tile(1, turn_id, target, &"road_curve", revision))
	assert_true(match_engine.get_placement_diagnostics(1, turn_id, target, &"house").is_valid)
	assert_true(match_engine.can_place_tile(1, turn_id, target, &"house"))
	assert_true(match_engine.try_place_tile(1, turn_id, target, &"house", revision))
