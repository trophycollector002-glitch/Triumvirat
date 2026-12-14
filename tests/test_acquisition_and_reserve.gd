extends "res://tests/test_case.gd"


func test_initial_state_and_turn_lifecycle() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))

	assert_eq(match_engine.get_state(), MatchController.State.PLAYER_TURN)
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.DRAW)
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACQUISITION, "ACQUISITION must alias DRAW")
	assert_eq(match_engine.get_active_player_id(), 1)
	assert_eq(match_engine.get_round_number(), 1)
	var turn_id: int = match_engine.get_turn_id()

	# Both reserves start empty
	assert_eq(match_engine.get_player_reserve(1).size(), 0)
	assert_eq(match_engine.get_player_reserve(2).size(), 0)
	assert_eq(match_engine.get_reserve_capacity(), 6)

	# Initial starting gold: 0 for both players (D075); no production before first draw
	assert_eq(match_engine.get_player(1).gold, 0)
	assert_eq(match_engine.get_player(2).gold, 0)
	assert_eq(match_engine.get_player(1).placement_allowance, 1)

	# Premature placement and end-turn rejected during DRAW phase
	assert_false(match_engine.end_turn(turn_id), "Cannot end turn during draw phase")
	assert_false(match_engine.can_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, match_engine.get_reserve_revision(1)),
		"Cannot place tile during draw phase")
	assert_false(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, match_engine.get_reserve_revision(1)))

	# 3 distinct proposals available
	var proposals: Array[StringName] = match_engine.get_acquisition_proposals()
	assert_eq(proposals.size(), 3)
	assert_ne(proposals[0], proposals[1])
	assert_ne(proposals[1], proposals[2])
	assert_ne(proposals[0], proposals[2])

	# Resolve draw by picking proposal 0 (drawing is free, D070)
	var chosen: StringName = proposals[0]
	assert_true(match_engine.resolve_draw_pick(1, turn_id, 0))
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(match_engine.get_acquisition_proposals().size(), 0, "Proposals cleared after resolution")
	assert_eq(match_engine.get_player_reserve(1), [chosen])
	assert_eq(match_engine.get_player(1).gold, 0, "Drawing a tile must consume 0 gold (D070)")

	# Repeated draw in same turn rejected
	assert_false(match_engine.resolve_draw_pick(1, turn_id, 0))
	assert_false(match_engine.resolve_draw_skip(1, turn_id))

	# Inactive player and stale turn token rejected
	assert_false(match_engine.resolve_draw_pick(2, turn_id, 0))
	assert_false(match_engine.resolve_draw_pick(1, turn_id - 1, 0))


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
	assert_true(match_engine.resolve_draw_skip(1, turn_id))
	assert_true(match_engine.end_turn(turn_id))

	# Player 2 turn
	turn_id = match_engine.get_turn_id()
	assert_eq(match_engine.get_active_player_id(), 2)
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.DRAW)
	var p2_proposals: Array[StringName] = match_engine.get_acquisition_proposals()
	assert_eq(p2_proposals.size(), 3)


func test_uniform_random_drawing_and_removal_of_anti_blocking() -> void:
	# D099: Standard drawing uses pure uniform random sampling without replacement from accessible definitions,
	# regardless of board compatibility, reserve contents, or affordability.
	var match_engine_a := MatchController.new()
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 424242
	match_engine_a.set_rng(rng_a)
	assert_true(match_engine_a.initialize_match(MatchConfig.new()))

	var match_engine_b := MatchController.new()
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 424242
	match_engine_b.set_rng(rng_b)
	assert_true(match_engine_b.initialize_match(MatchConfig.new()))

	# Mutate engine B: give P1 100 gold and pre-populate reserve with placeable tile
	match_engine_b._players[1].gold = 100
	match_engine_b._players[1].reserve = [&"house"]

	# Both engines with identical seed must produce EXACTLY identical proposals (D099)
	var proposals_a: Array[StringName] = match_engine_a.get_acquisition_proposals()
	var proposals_b: Array[StringName] = match_engine_b.get_acquisition_proposals()
	assert_eq(proposals_a, proposals_b, "Identical RNG seed must produce identical proposals regardless of gold or reserve state")

	# Anti-blocking is non-coercive: player can skip
	var turn_id: int = match_engine_a.get_turn_id()
	assert_true(match_engine_a.resolve_draw_skip(1, turn_id))
	assert_eq(match_engine_a.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(match_engine_a.get_player_reserve(1).size(), 0)


func test_free_drawing_with_expensive_and_incompatible_definitions() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()

	# Register an expensive test definition (cost 100) and an unplaceable definition
	var expensive_def := TileDefinition.new()
	expensive_def.id = &"cathedral"
	expensive_def.display_name = "Cathedrale"
	expensive_def.texture_path = "res://assets/tiles/house.png"
	expensive_def.placement_cost = 100
	expensive_def.edge_north = TileDefinition.EDGE_GRASS
	expensive_def.edge_east = TileDefinition.EDGE_GRASS
	expensive_def.edge_south = TileDefinition.EDGE_GRASS
	expensive_def.edge_west = TileDefinition.EDGE_GRASS
	match_engine._catalog._definitions[&"cathedral"] = expensive_def

	var all_road := TileDefinition.new()
	all_road.id = &"all_road"
	all_road.display_name = "Carrefour"
	all_road.texture_path = "res://assets/tiles/straight_road.png"
	all_road.placement_cost = 0
	all_road.edge_north = TileDefinition.EDGE_ROAD
	all_road.edge_east = TileDefinition.EDGE_ROAD
	all_road.edge_south = TileDefinition.EDGE_ROAD
	all_road.edge_west = TileDefinition.EDGE_ROAD
	match_engine._catalog._definitions[&"all_road"] = all_road

	# Catalog with 3 definitions including the expensive one
	match_engine._catalog._ordered_definitions = [expensive_def, all_road, match_engine._catalog.get_definition(&"house")]
	match_engine._generate_proposals()

	var proposals: Array[StringName] = match_engine.get_draw_proposals()
	assert_true(&"cathedral" in proposals)

	# Player has 0 gold: drawing the 100-gold definition MUST succeed (D070, D076)
	var cathedral_idx: int = proposals.find(&"cathedral")
	assert_true(match_engine.resolve_draw_pick(1, turn_id, cathedral_idx))
	assert_eq(match_engine.get_player(1).gold, 0, "Drawing an expensive definition must consume 0 gold")
	assert_eq(match_engine.get_player_reserve(1), [&"cathedral"])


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
	assert_false(match_engine.resolve_draw_pick(1, turn_id, 0),
		"Acquisition pick must be rejected when reserve is full")

	# Replacement with invalid slot index rejected
	assert_false(match_engine.resolve_draw_replace(1, turn_id, 0, -1))
	assert_false(match_engine.resolve_draw_replace(1, turn_id, 0, 6))

	# Valid replacement of slot 2 (road_end) with proposal 0
	var proposals: Array[StringName] = match_engine.get_acquisition_proposals()
	var new_tile: StringName = proposals[0]
	assert_true(match_engine.resolve_draw_replace(1, turn_id, 0, 2))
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
	assert_true(match_engine.resolve_draw_skip(1, turn_id))
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)

	var revision: int = match_engine.get_reserve_revision(1)
	# Slot 0 is road_curve (West is Grass). Can place at (1, 5) East of starting House.
	assert_true(match_engine.can_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"road_curve"))

	# Stale definition safety: if caller expects "house" at slot 0, must be rejected
	assert_false(match_engine.can_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"house"),
		"Stale selection expecting wrong definition must be rejected")
	assert_false(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"house"))

	# Execute successful placement from slot 0 (cost is 0 for road_curve, player gold stays 0)
	assert_true(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"road_curve"))
	assert_eq(match_engine.get_tile(Vector2i(1, 5)).definition_id, &"road_curve")
	assert_eq(p1.placement_allowance, 0)
	assert_eq(p1.gold, 0)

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
	config.starting_gold = 98
	config.victory_gold_threshold = 100
	assert_true(match_engine.initialize_match(config))

	var turn_id: int = match_engine.get_turn_id()
	match_engine._players[1].add_to_reserve(&"house", 6)
	assert_true(match_engine.resolve_draw_skip(1, turn_id))

	# Place the house at (1, 5) -> allowance consumed
	var rev: int = match_engine.get_reserve_revision(1)
	assert_true(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, rev, &"house"))
	assert_eq(match_engine.get_player(1).gold, 98)

	# End turn resolution: 2 houses * 1 gold = +2 gold -> gold = 100 >= 100 threshold!
	var res: ProductionService.ProductionResult = match_engine.begin_turn_resolution(turn_id)
	assert_not_null(res)
	assert_true(res.is_victory)
	assert_eq(match_engine.get_player(1).gold, 100)
	assert_true(match_engine.complete_turn_resolution(turn_id))

	assert_eq(match_engine.get_state(), MatchController.State.MATCH_OVER)
	assert_eq(match_engine.get_winner_id(), 1)
	assert_eq(match_engine.get_acquisition_proposals().size(), 0,
		"Victory must suppress proposal generation")
	assert_false(match_engine.resolve_draw_pick(1, turn_id, 0))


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
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.DRAW)
	assert_eq(match_engine.get_active_player_id(), 1)
	assert_eq(match_engine.get_round_number(), 1)

	# Both reserves empty
	assert_eq(match_engine.get_player_reserve(1).size(), 0)
	assert_eq(match_engine.get_player_reserve(2).size(), 0)
	# Both players start with 0 gold (D075); no production before first draw
	assert_eq(match_engine.get_player(1).gold, 0)
	assert_eq(match_engine.get_player(2).gold, 0)
	# P1 enters draw phase with 3 proposals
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
	assert_true(match_engine.resolve_draw_skip(1, turn_id))
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)


func test_paid_construction_atomic_transactions_and_affordability() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()
	var p1: PlayerState = match_engine._players[1]

	# Create a paid test definition (cost 4 gold)
	var market := TileDefinition.new()
	market.id = &"market"
	market.display_name = "Marche"
	market.texture_path = "res://assets/tiles/house.png"
	market.placement_cost = 4
	market.edge_north = TileDefinition.EDGE_GRASS
	market.edge_east = TileDefinition.EDGE_GRASS
	market.edge_south = TileDefinition.EDGE_GRASS
	market.edge_west = TileDefinition.EDGE_GRASS
	match_engine._catalog._definitions[&"market"] = market

	# Register a negative-cost definition (invalid)
	var invalid_def := market.duplicate() as TileDefinition
	invalid_def.id = &"negative_cost"
	invalid_def.placement_cost = -2
	match_engine._catalog._definitions[&"negative_cost"] = invalid_def

	# Add market to reserve
	p1.reserve = [&"market", &"negative_cost"]
	assert_true(match_engine.resolve_draw_skip(1, turn_id))
	var revision: int = match_engine.get_reserve_revision(1)

	# 1. P1 has 0 gold, market costs 4 -> Insufficient funds!
	assert_eq(p1.gold, 0)
	var diag: PlacementDiagnostics = match_engine.get_placement_diagnostics_from_reserve(
		1, turn_id, Vector2i(1, 5), 0, revision, &"market")
	assert_false(diag.is_valid)
	assert_false(diag.has_sufficient_gold, "Diagnostics must flag insufficient funds")
	assert_true(diag.is_in_bounds)
	assert_true(diag.has_friendly_neighbor)
	assert_false(match_engine.can_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision))
	assert_false(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision))
	assert_null(match_engine.get_tile(Vector2i(1, 5)), "Failed placement must not place tile")
	assert_eq(p1.gold, 0, "Failed placement must preserve treasury")
	assert_eq(p1.placement_allowance, 1, "Failed placement must preserve allowance")
	assert_eq(p1.reserve.size(), 2, "Failed placement must preserve reserve")

	# 2. Geometric compatibility independent of affordability (D065, Section 6)
	assert_true(match_engine.is_definition_placeable_on_board(1, &"market"),
		"Hypothetical geometric compatibility must be true even at 0 gold")

	# 3. Negative cost definition must be rejected
	diag = match_engine.get_placement_diagnostics_from_reserve(
		1, turn_id, Vector2i(1, 5), 1, revision, &"negative_cost")
	assert_false(diag.is_valid)
	assert_false(diag.is_definition_valid, "Negative cost definition must be rejected as invalid")

	# 4. Paid placement with exactly required gold
	p1.gold = 4
	revision = match_engine.get_reserve_revision(1)
	assert_true(match_engine.can_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"market"))
	assert_true(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, revision, &"market"))
	assert_eq(p1.gold, 0, "Paid construction must deduct exact cost (4 - 4 = 0)")
	assert_eq(p1.placement_allowance, 0)
	assert_not_null(match_engine.get_tile(Vector2i(1, 5)))
	assert_eq(p1.reserve, [&"negative_cost"])


func test_end_of_turn_resolution_and_immediate_eligibility() -> void:
	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var turn_id: int = match_engine.get_turn_id()
	var p1: PlayerState = match_engine._players[1]
	var p2: PlayerState = match_engine._players[2]

	# Both start with 0 gold (D075)
	assert_eq(p1.gold, 0)
	assert_eq(p2.gold, 0)

	# P1 acquires and places a House at (1, 5)
	p1.reserve = [&"house"]
	assert_true(match_engine.resolve_draw_skip(1, turn_id))
	assert_true(match_engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), 0, match_engine.get_reserve_revision(1), &"house"))
	assert_eq(p1.gold, 0)

	# P1 begins end-of-turn resolution:
	# Starting House at (0, 5) + newly constructed House at (1, 5) both produce (+2 gold immediately, D047)
	var res: ProductionService.ProductionResult = match_engine.begin_turn_resolution(turn_id)
	assert_not_null(res)
	assert_eq(res.starting_gold, 0)
	assert_eq(res.credited_gold, 2)
	assert_eq(res.resulting_gold, 2)
	assert_false(res.is_victory)
	assert_eq(p1.gold, 2)
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.RESOLUTION)

	# While in RESOLUTION: mutations blocked
	assert_false(match_engine.try_place_from_reserve(1, turn_id, Vector2i(2, 5), 0, match_engine.get_reserve_revision(1)))
	assert_null(match_engine.begin_turn_resolution(turn_id), "Cannot begin resolution twice in the same turn")

	# P1 completes resolution
	assert_true(match_engine.complete_turn_resolution(turn_id))
	assert_false(match_engine.complete_turn_resolution(turn_id), "Stale completion must be rejected")

	# Now P2 turn starts: P2 has 0 gold, is in DRAW phase
	turn_id = match_engine.get_turn_id()
	assert_eq(match_engine.get_active_player_id(), 2)
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.DRAW)
	assert_eq(p2.gold, 0, "P2 must start with 0 gold (no production at start of turn)")

	# P2 skips draw, places nothing, ends turn
	assert_true(match_engine.resolve_draw_skip(2, turn_id))
	res = match_engine.begin_turn_resolution(turn_id)
	assert_not_null(res)
	assert_eq(res.credited_gold, 1, "P2 owns 1 House, produces 1 gold")
	assert_eq(p2.gold, 1)
	assert_true(match_engine.complete_turn_resolution(turn_id))

	# Now Round 2 starts: P1 active with 2 gold!
	turn_id = match_engine.get_turn_id()
	assert_eq(match_engine.get_active_player_id(), 1)
	assert_eq(match_engine.get_round_number(), 2)
	assert_eq(p1.gold, 2)
	assert_eq(match_engine.get_turn_phase(), MatchController.TurnPhase.DRAW)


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

	assert_true(match_engine.resolve_draw_skip(1, turn_id))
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
	match_engine._turn_phase = MatchController.TurnPhase.DRAW
	match_engine._current_proposals = [&"house", &"straight_road", &"road_curve"]
	var before_replace: int = match_engine.get_reserve_revision(1)
	assert_true(match_engine.resolve_draw_replace(1, turn_id, 0, 0))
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
	assert_true(match_engine.resolve_draw_skip(1, turn_id))
	assert_true(match_engine.is_definition_placeable_on_board(1, &"road_curve"))
	var missing: PlacementDiagnostics = match_engine.get_placement_diagnostics(1, turn_id, target, &"road_curve")
	assert_false(missing.is_definition_valid)
	assert_false(missing.is_valid)
	assert_false(match_engine.can_place_tile(1, turn_id, target, &"road_curve"))
	assert_false(match_engine.try_place_tile(1, turn_id, target, &"road_curve", revision))
	assert_true(match_engine.get_placement_diagnostics(1, turn_id, target, &"house").is_valid)
	assert_true(match_engine.can_place_tile(1, turn_id, target, &"house"))
	assert_true(match_engine.try_place_tile(1, turn_id, target, &"house", revision))
