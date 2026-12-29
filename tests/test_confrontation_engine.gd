extends "res://tests/test_case.gd"

## Comprehensive test suite for I08-P02 Playable Military Confrontation.
## Covers intrinsic resistances, physical integrity, Barracks offensive ability,
## frontier targeting, atomic resolution, notifications, territorial victory,
## and mandatory multi-turn integration scenarios.

const MatchControllerScript = preload("res://src/core/match_controller.gd")
const MatchConfigScript = preload("res://src/core/match_config.gd")
const TileCatalogScript = preload("res://src/data/tile_catalog.gd")
const ResourceTypeScript = preload("res://src/core/resource_type.gd")
const ConfrontationServiceScript = preload("res://src/core/confrontation_service.gd")
const TileInstanceScript = preload("res://src/core/tile_instance.gd")
const TileDefinitionScript = preload("res://src/data/tile_definition.gd")


func test_intrinsic_resistance_catalog() -> void:
	var catalog := TileCatalog.new()
	var expected_resistances: Dictionary = {
		&"house": Vector2i(1, 1),
		&"straight_road": Vector2i(1, 1),
		&"road_curve": Vector2i(1, 1),
		&"road_end": Vector2i(1, 1),
		&"trading_post": Vector2i(1, 2),
		&"bank": Vector2i(2, 2),
		&"general_market": Vector2i(1, 2),
		&"materials_merchant": Vector2i(2, 1),
		&"merchants_guild": Vector2i(2, 2),
		&"barracks": Vector2i(3, 1),
		&"church": Vector2i(1, 3),
	}

	for id: StringName in expected_resistances:
		var def: TileDefinition = catalog.get_definition(id)
		assert_not_null(def, "Definition '%s' must exist in catalog" % id)
		if def != null:
			var exp: Vector2i = expected_resistances[id]
			assert_eq(def.military_resistance, exp.x, "Military resistance for %s" % id)
			assert_eq(def.religious_resistance, exp.y, "Religious resistance for %s" % id)


func test_barracks_and_church_offensive_ability_definitions() -> void:
	var catalog := TileCatalog.new()
	var barracks_def: TileDefinition = catalog.get_definition(&"barracks")
	assert_not_null(barracks_def)
	assert_true(barracks_def.has_offensive_ability, "Barracks must have offensive ability")
	assert_eq(barracks_def.offensive_pillar, ResourceType.Type.MILITARY, "Barracks must be MILITARY")
	assert_eq(barracks_def.offensive_power, 2, "Barracks power must be 2")
	assert_eq(barracks_def.offensive_range, 2, "Barracks range must be 2")
	assert_eq(barracks_def.offensive_cost_military, 5, "Barracks cost must be 5 Military")
	assert_eq(barracks_def.offensive_cooldown_turns, 2, "Barracks cooldown must be 2 owner turns")

	# Church offensive ability enabled in I08-P03
	var church_def: TileDefinition = catalog.get_definition(&"church")
	assert_not_null(church_def)
	assert_true(church_def.has_offensive_ability, "Church must have offensive ability in I08-P03")
	assert_eq(church_def.offensive_pillar, ResourceType.Type.FAITH, "Church must be FAITH")
	assert_eq(church_def.offensive_power, 2, "Church power must be 2")
	assert_eq(church_def.offensive_range, 2, "Church range must be 2")
	assert_eq(church_def.offensive_cost_faith, 8, "Church cost must be 8 Faith")
	assert_eq(church_def.offensive_cost_military, 0)
	assert_eq(church_def.offensive_cooldown_turns, 3, "Church cooldown must be 3 owner turns")


func test_tile_integrity_initialization_on_start_and_placement() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	# Starting houses at (0, 5) and (11, 5)
	var h1: TileInstance = engine.get_tile(Vector2i(0, 5))
	assert_not_null(h1)
	assert_eq(h1.physical_integrity, 1, "Starting house physical integrity must be 1")

	var h2: TileInstance = engine.get_tile(Vector2i(11, 5))
	assert_not_null(h2)
	assert_eq(h2.physical_integrity, 1, "Starting house physical integrity must be 1")

	# Place Barracks for P1 at (1, 5)
	engine._players[1].gold = 10
	engine._players[1].add_to_reserve(&"barracks", 6)
	var slot := engine.get_player_reserve(1).find(&"barracks")
	var turn_id: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, turn_id))
	assert_true(engine.try_place_from_reserve(1, turn_id, Vector2i(1, 5), slot, engine.get_reserve_revision(1)))

	var b1: TileInstance = engine.get_tile(Vector2i(1, 5))
	assert_not_null(b1)
	assert_eq(b1.physical_integrity, 3, "Placed Barracks physical integrity must be 3")


func test_initial_offensive_availability_delay_and_exact_cooldown_counting() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	config.proposal_count = 11
	assert_true(engine.initialize_match(config))

	engine._players[1].gold = 10
	engine._players[1].military = 20

	# Turn 1 (Round 1, P1 owner turn T1): Place Barracks at (1, 5)
	var t1: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t1))
	engine._players[1].add_to_reserve(&"barracks", 6)
	var slot := engine.get_player_reserve(1).find(&"barracks")
	assert_true(engine.try_place_from_reserve(1, t1, Vector2i(1, 5), slot, engine.get_reserve_revision(1)))

	var barracks: TileInstance = engine.get_tile(Vector2i(1, 5))
	assert_not_null(barracks)
	# D168: initial cooldown turns is 1, unavailable on T1
	assert_eq(barracks.offensive_cooldown_turns, 1, "Barracks must have cooldown 1 on construction turn")
	assert_true(barracks.has_initial_attack_delay)

	# Setup a target for P2 at (2, 5)
	var board: BoardState = engine.get_board()
	var enemy_target := TileInstance.new(&"house", 2, Vector2i(2, 5), 0)
	enemy_target.physical_integrity = 1
	assert_true(board.place_tile(enemy_target))

	# Attempt attack on T1 -> MUST FAIL due to initial delay (D168)
	assert_false(
		engine.try_activate_offensive_ability(1, t1, Vector2i(1, 5), Vector2i(2, 5)),
		"Attack on construction turn must be rejected"
	)
	assert_eq(engine.get_player(1).military, 20, "Military power must not be deducted on rejected attack")

	# Complete Turn 1
	assert_not_null(engine.begin_turn_resolution(t1))
	assert_true(engine.complete_turn_resolution(t1))

	# Turn 2 (Round 1, P2 turn): Opponent turn must NOT decrement P1's cooldown!
	assert_eq(engine.get_active_player_id(), 2)
	barracks = engine.get_tile(Vector2i(1, 5))
	assert_eq(barracks.offensive_cooldown_turns, 1, "Opponent turn must not decrement cooldown")
	assert_true(barracks.has_initial_attack_delay)
	var t2: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t2))
	assert_not_null(engine.begin_turn_resolution(t2))
	assert_true(engine.complete_turn_resolution(t2))

	# Turn 3 (Round 2, P1 owner turn T2): Cooldown decrements to 0 -> Ready!
	assert_eq(engine.get_active_player_id(), 1)
	barracks = engine.get_tile(Vector2i(1, 5))
	assert_eq(barracks.offensive_cooldown_turns, 0, "Cooldown must be 0 on owner turn T2")
	assert_false(barracks.has_initial_attack_delay)

	var t3: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t3))

	# Execute attack on T2
	assert_true(
		engine.try_activate_offensive_ability(1, t3, Vector2i(1, 5), Vector2i(2, 5)),
		"Attack must succeed on owner turn T2"
	)
	assert_eq(engine.get_player(1).military, 17, "Cost of 5 Military Power deducted")
	barracks = engine.get_tile(Vector2i(1, 5))
	assert_eq(barracks.offensive_cooldown_turns, 2, "Cooldown must be reset to 2 owner turns")

	# Complete Turn 3 (T2 for P1)
	assert_not_null(engine.begin_turn_resolution(t3))
	assert_true(engine.complete_turn_resolution(t3))

	# Turn 4 (P2 turn): Cooldown stays 2
	var t4: int = engine.get_turn_id()
	barracks = engine.get_tile(Vector2i(1, 5))
	assert_eq(barracks.offensive_cooldown_turns, 2)
	assert_true(engine.resolve_acquisition_skip(2, t4))
	assert_not_null(engine.begin_turn_resolution(t4))
	assert_true(engine.complete_turn_resolution(t4))

	# Turn 5 (P1 owner turn T3): Cooldown decrements by 1 -> stays unavailable (cooldown 1)
	assert_eq(engine.get_active_player_id(), 1)
	barracks = engine.get_tile(Vector2i(1, 5))
	assert_eq(barracks.offensive_cooldown_turns, 1, "Cooldown must be 1 on owner turn T3")

	# Complete Turn 5
	var t5: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t5))
	assert_not_null(engine.begin_turn_resolution(t5))
	assert_true(engine.complete_turn_resolution(t5))

	# Turn 6 (P2 turn): Cooldown stays 1
	var t6: int = engine.get_turn_id()
	barracks = engine.get_tile(Vector2i(1, 5))
	assert_eq(barracks.offensive_cooldown_turns, 1)
	assert_true(engine.resolve_acquisition_skip(2, t6))
	assert_not_null(engine.begin_turn_resolution(t6))
	assert_true(engine.complete_turn_resolution(t6))

	# Turn 7 (P1 owner turn T4): Cooldown decrements to 0 -> Ready again!
	assert_eq(engine.get_active_player_id(), 1)
	barracks = engine.get_tile(Vector2i(1, 5))
	assert_eq(barracks.offensive_cooldown_turns, 0, "Cooldown must be 0 on owner turn T4")


func test_frontier_targeting_rules() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	engine._players[1].military = 20

	# P1 placed Barracks at (1, 5) with cooldown 0
	var b1 := TileInstance.new(&"barracks", 1, Vector2i(1, 5), 0)
	b1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(b1))

	# Target 1: Empty cell at (2, 5) -> invalid
	assert_false(ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(2, 5), 2))

	# Target 2: Allied tile at (0, 5) -> invalid
	assert_false(ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(0, 5), 2))

	# Target 3: Out of range enemy tile at (11, 5) -> invalid (dist 10 > 2)
	assert_false(ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(11, 5), 2))

	# Target 4: Enemy tile at (2, 6) with diagonal-only contact to (1, 5) and NO orthogonal contact -> invalid (D196)
	var diag_enemy := TileInstance.new(&"house", 2, Vector2i(2, 6), 0)
	assert_true(board.place_tile(diag_enemy))
	# (2,6) has neighbors (1,6) empty, (3,6) empty, (2,5) empty, (2,7) empty. No orthogonal friendly contact!
	assert_false(ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(2, 6), 2))

	# Target 5: Enemy tile at (2, 5) with orthogonal contact to P1 at (1, 5) -> VALID
	var valid_enemy := TileInstance.new(&"house", 2, Vector2i(2, 5), 0)
	assert_true(board.place_tile(valid_enemy))
	assert_true(ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(2, 5), 2))

	# Target 6: Frontier contact through an allied tile OTHER than the offensive source (Section 4.3, D196)
	# P1 owns Barracks at (1, 5) and Road at (1, 4).
	# Enemy tile at (1, 3).
	# Distance from Barracks (1,5) to Enemy (1,3) is |1-1| + |5-3| = 2 <= 2.
	# Enemy at (1,3) is adjacent to P1's Road at (1,4), but NOT directly adjacent to Barracks at (1,5).
	var allied_road := TileInstance.new(&"straight_road", 1, Vector2i(1, 4), 0)
	assert_true(board.place_tile(allied_road))
	var indirect_enemy := TileInstance.new(&"house", 2, Vector2i(1, 3), 0)
	assert_true(board.place_tile(indirect_enemy))
	assert_true(
		ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(1, 3), 2),
		"Targeting through another allied tile on the frontier must be valid"
	)


func test_stale_command_and_stable_match_generation() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var initial_generation: int = engine.get_match_generation()
	engine._players[1].military = 20

	var board: BoardState = engine.get_board()
	var b1 := TileInstance.new(&"barracks", 1, Vector2i(1, 5), 0)
	b1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(b1))

	var target := TileInstance.new(&"house", 2, Vector2i(2, 5), 0)
	target.physical_integrity = 1
	assert_true(board.place_tile(target))

	var turn_id: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, turn_id))

	# Wrong turn ID -> rejected
	assert_false(engine.try_activate_offensive_ability(1, turn_id + 99, Vector2i(1, 5), Vector2i(2, 5)))

	# Wrong generation -> rejected
	assert_false(engine.try_activate_offensive_ability(1, turn_id, Vector2i(1, 5), Vector2i(2, 5), -1, initial_generation + 1))

	# Wrong revision -> rejected
	var cur_rev: int = engine.get_board_revision()
	assert_false(engine.try_activate_offensive_ability(1, turn_id, Vector2i(1, 5), Vector2i(2, 5), cur_rev + 99))

	# Correct execution
	assert_true(engine.try_activate_offensive_ability(1, turn_id, Vector2i(1, 5), Vector2i(2, 5), cur_rev, initial_generation))

	# Match generation MUST NOT have incremented (Section 4)
	assert_eq(engine.get_match_generation(), initial_generation, "Match generation must remain stable across attacks")


func test_deterministic_preview_and_execution_consistency() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	var b1 := TileInstance.new(&"barracks", 1, Vector2i(1, 5), 0)
	b1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(b1))

	var target := TileInstance.new(&"bank", 2, Vector2i(2, 5), 0)
	target.physical_integrity = 2
	assert_true(board.place_tile(target))

	var preview: Dictionary = ConfrontationService.preview_offensive_action(board, 1, Vector2i(1, 5), Vector2i(2, 5), engine.get_catalog())
	assert_true(preview.is_valid)
	assert_eq(preview.cost_military, 5)
	assert_eq(preview.current_gauge, 2)
	assert_eq(preview.max_gauge, 2)
	assert_eq(preview.post_gauge, 0)
	assert_eq(preview.actual_damage, 2)
	assert_eq(preview.outcome, "destruction")

	# Preview must be read-only: bank still has 2 integrity
	assert_eq(target.physical_integrity, 2, "Preview must not mutate target integrity")


func test_damage_reporting_when_power_exceeds_remaining_integrity() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	engine._players[1].military = 10

	var b1 := TileInstance.new(&"barracks", 1, Vector2i(1, 5), 0)
	b1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(b1))

	# Target has only 1 physical integrity (power is 2)
	var target := TileInstance.new(&"house", 2, Vector2i(2, 5), 0)
	target.physical_integrity = 1
	assert_true(board.place_tile(target))

	var attack_events: Array[Dictionary] = []
	engine.tile_attacked.connect(func(_src: Vector2i, _tgt: Vector2i, _pil: int, dmg: int, data: Dictionary = {}) -> void:
		attack_events.append({"damage": dmg, "data": data})
	)

	var turn_id: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, turn_id))
	assert_true(engine.try_activate_offensive_ability(1, turn_id, Vector2i(1, 5), Vector2i(2, 5)))

	# Actual damage must be 1, NOT 2 (Section 4.4, D184)
	assert_false(attack_events.is_empty(), "Attack event must be emitted")
	assert_eq(attack_events[0].damage, 1, "Reported actual damage must be clamped to remaining integrity")
	assert_eq(attack_events[0].data.get("actual_damage", 0), 1)
	assert_null(engine.get_tile(Vector2i(2, 5)), "Target must be destroyed and removed")


func test_subscriber_observes_consistent_state_after_destruction() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	engine._players[1].military = 10

	var b1 := TileInstance.new(&"barracks", 1, Vector2i(1, 5), 0)
	b1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(b1))

	var target := TileInstance.new(&"house", 2, Vector2i(2, 5), 0)
	target.physical_integrity = 1
	assert_true(board.place_tile(target))

	var destroyed_events: Array[Dictionary] = []
	engine.tile_destroyed.connect(func(coords: Vector2i, prev_owner: int, def_id: StringName, orient: int = 0) -> void:
		destroyed_events.append({
			"empty": (engine.get_tile(coords) == null),
			"prev_owner": prev_owner,
			"def_id": def_id,
			"orient": orient
		})
	)

	var turn_id: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, turn_id))
	assert_true(engine.try_activate_offensive_ability(1, turn_id, Vector2i(1, 5), Vector2i(2, 5)))

	assert_false(destroyed_events.is_empty(), "Destroyed event must be emitted")
	assert_true(destroyed_events[0].empty, "Subscriber must see empty cell, not dangling zero-integrity tile")
	assert_eq(destroyed_events[0].prev_owner, 2)
	assert_eq(destroyed_events[0].def_id, &"house")


func test_immediate_cell_reuse_and_allowance_preservation() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	engine._players[1].military = 10
	engine._players[1].gold = 10

	var b1 := TileInstance.new(&"barracks", 1, Vector2i(1, 5), 0)
	b1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(b1))

	var target := TileInstance.new(&"house", 2, Vector2i(2, 5), 0)
	target.physical_integrity = 1
	assert_true(board.place_tile(target))

	var turn_id: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, turn_id))

	var allowance_before: int = engine.get_player(1).placement_allowance

	# Attack and destroy target
	assert_true(engine.try_activate_offensive_ability(1, turn_id, Vector2i(1, 5), Vector2i(2, 5)))
	assert_eq(engine.get_player(1).placement_allowance, allowance_before, "Offensive actions must not consume placement allowance")

	# Immediate reuse: P1 places House on newly vacated cell (2, 5) during the same turn! (Section 4.5, D176)
	engine._players[1].add_to_reserve(&"house", 6)
	var slot := engine.get_player_reserve(1).find(&"house")
	assert_true(
		engine.try_place_from_reserve(1, turn_id, Vector2i(2, 5), slot, engine.get_reserve_revision(1)),
		"Vacated cell must be immediately reusable for construction"
	)
	var new_tile: TileInstance = engine.get_tile(Vector2i(2, 5))
	assert_not_null(new_tile)
	assert_eq(new_tile.owner_id, 1)


func test_starting_house_loss_without_elimination_when_other_tiles_remain() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	engine._players[1].military = 10

	# P2 owns starting house at (11, 5) AND an extra house at (10, 5)
	var p2_extra := TileInstance.new(&"house", 2, Vector2i(10, 5), 0)
	assert_true(board.place_tile(p2_extra))

	# P1 Barracks adjacent to P2 starting house at (11, 5)
	var b1 := TileInstance.new(&"barracks", 1, Vector2i(11, 6), 0)
	b1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(b1))

	var turn_id: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, turn_id))

	# Destroy P2's starting house at (11, 5)
	assert_true(engine.try_activate_offensive_ability(1, turn_id, Vector2i(11, 6), Vector2i(11, 5)))
	assert_null(engine.get_tile(Vector2i(11, 5)))

	# Match must continue because P2 still owns (10, 5)! (D173, Section 4.6)
	assert_eq(engine.get_state(), MatchController.State.PLAYER_TURN)
	assert_eq(engine.get_winner_id(), 0)
	assert_false(engine.is_territorial_victory())


func test_immediate_territorial_victory_upon_final_tile_destruction() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	engine._players[1].military = 10

	# P1 places Barracks next to P2's ONLY tile at (11, 5)
	var b1 := TileInstance.new(&"barracks", 1, Vector2i(11, 6), 0)
	b1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(b1))

	var turn_id: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, turn_id))

	var victory_winners: Array[int] = []
	engine.territorial_victory.connect(func(w_id: int) -> void: victory_winners.append(w_id))

	# Destroy P2's ONLY tile -> Sudden death territorial victory! (D174, Section 3, 4.6)
	assert_true(engine.try_activate_offensive_ability(1, turn_id, Vector2i(11, 6), Vector2i(11, 5)))

	assert_eq(engine.get_state(), MatchController.State.MATCH_OVER, "Match must be over immediately")
	assert_eq(engine.get_winner_id(), 1, "Player 1 must be winner")
	assert_true(engine.is_territorial_victory(), "Must be recorded as territorial victory")
	assert_true(engine.get_winner_victory_paths().is_empty(), "Resource victory paths must be empty, not mapped to GOLD")
	assert_false(victory_winners.is_empty(), "Territorial victory must be emitted")
	assert_eq(victory_winners[0], 1)

	# Subsequent mutations must be locked out
	assert_false(
		engine.try_activate_offensive_ability(1, turn_id, Vector2i(11, 6), Vector2i(11, 5)),
		"No mutations allowed after match over"
	)


func test_province_deactivation_after_destruction() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = true
	config.board_width = 12
	config.board_height = 12
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	engine._players[1].military = 20

	# West Haven has 5 cells: (0,5), (1,5), (1,4), (2,4), (3,4).
	# P1 starts with (0,5).
	# Fill remaining 4 cells with P1 tiles to activate West Haven.
	var wh_cells: Array[Vector2i] = [Vector2i(1, 5), Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4)]
	for c in wh_cells:
		var tile := TileInstance.new(&"house", 1, c, 0)
		tile.physical_integrity = 1
		assert_true(board.place_tile(tile))

	# Recalculate province states
	var ref_map: ProvinceMap = engine.get_province_map()
	engine._province_states = ProvinceService.evaluate_province_states(board, ref_map)
	var wh_state: ProvinceState = engine.get_province_state(&"west_haven")
	assert_not_null(wh_state)
	assert_true(wh_state.is_productive, "West Haven must initially be productive (5/5 cells)")

	# Place an enemy Barracks owned by P2 at (4, 4), with P2 frontier contact at (5, 4)
	var p2_frontier := TileInstance.new(&"house", 2, Vector2i(5, 4), 0)
	assert_true(board.place_tile(p2_frontier))
	var p2_barracks := TileInstance.new(&"barracks", 2, Vector2i(4, 4), 0)
	p2_barracks.offensive_cooldown_turns = 0
	assert_true(board.place_tile(p2_barracks))

	# Advance to Player 2's turn
	var t1: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t1))
	assert_not_null(engine.begin_turn_resolution(t1))
	assert_true(engine.complete_turn_resolution(t1))

	assert_eq(engine.get_active_player_id(), 2)
	engine._players[2].military = 10

	var t2: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t2))

	# P2 attacks P1's house at (3, 4) inside West Haven (distance from (4,4) to (3,4) is 1 <= 2)
	assert_true(engine.try_activate_offensive_ability(2, t2, Vector2i(4, 4), Vector2i(3, 4)))
	assert_null(engine.get_tile(Vector2i(3, 4)), "Cell (3, 4) must be empty")

	# West Haven now has 4/5 cells occupied -> MUST DEACTIVATE! (Section 4.5, 9)
	var updated_wh: ProvinceState = engine.get_province_state(&"west_haven")
	assert_not_null(updated_wh)
	assert_false(updated_wh.is_productive, "West Haven must be deactivated immediately after tile destruction")
	assert_eq(updated_wh.empty_cells, 1)
	assert_eq(updated_wh.p1_cells, 4)


func test_mandatory_public_command_multi_turn_integration_scenario() -> void:
	# Mandatory multi-turn scenario using EXCLUSIVELY public commands (Section 9):
	# 1. Initialize valid match.
	# 2. Earn resources through normal production.
	# 3. Construct a Barracks using public gameplay commands.
	# 4. Establish a valid territorial frontier.
	# 5. Accumulate at least 5 Military Power.
	# 6. Resolve the acquisition phase before attacking.
	# 7. Attack an opponent Barracks with 3 physical integrity.
	# 8. Verify that the first attack leaves exactly 1 integrity.
	# 9. Verify damage persistence across intervening turns.
	# 10. Verify cooldown restrictions.
	# 11. Earn or retain sufficient Military Power for a second attack.
	# 12. Execute the second attack when available.
	# 13. Verify actual damage of 1 and permanent target destruction.

	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.proposal_count = 11 # Controlled deterministic draft configuration (disclosed per Section 9)
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	# --- Round 1: Turn 1 (Player 1) ---
	var t1: int = engine.get_turn_id()
	var props1 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(1, t1, props1.find(&"house")))
	var slot1: int = engine.get_player_reserve(1).find(&"house")
	assert_true(engine.try_place_from_reserve(1, t1, Vector2i(1, 5), slot1, engine.get_reserve_revision(1)))
	assert_not_null(engine.begin_turn_resolution(t1))
	assert_true(engine.complete_turn_resolution(t1))
	assert_eq(engine.get_player(1).gold, 2) # 2 houses * +1 = 2 gold

	# --- Round 1: Turn 2 (Player 2) ---
	var t2: int = engine.get_turn_id()
	var props2 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(2, t2, props2.find(&"house")))
	var slot2: int = engine.get_player_reserve(2).find(&"house")
	assert_true(engine.try_place_from_reserve(2, t2, Vector2i(10, 5), slot2, engine.get_reserve_revision(2)))
	assert_not_null(engine.begin_turn_resolution(t2))
	assert_true(engine.complete_turn_resolution(t2))
	assert_eq(engine.get_player(2).gold, 2)

	# --- Round 2: Turn 3 (Player 1) ---
	var t3: int = engine.get_turn_id()
	var props3 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(1, t3, props3.find(&"house")))
	var slot3: int = engine.get_player_reserve(1).find(&"house")
	assert_true(engine.try_place_from_reserve(1, t3, Vector2i(2, 5), slot3, engine.get_reserve_revision(1)))
	assert_not_null(engine.begin_turn_resolution(t3))
	assert_true(engine.complete_turn_resolution(t3))
	assert_eq(engine.get_player(1).gold, 5) # 2 + 3 = 5 gold

	# --- Round 2: Turn 4 (Player 2) ---
	var t4: int = engine.get_turn_id()
	var props4 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(2, t4, props4.find(&"house")))
	var slot4: int = engine.get_player_reserve(2).find(&"house")
	assert_true(engine.try_place_from_reserve(2, t4, Vector2i(9, 5), slot4, engine.get_reserve_revision(2)))
	assert_not_null(engine.begin_turn_resolution(t4))
	assert_true(engine.complete_turn_resolution(t4))
	assert_eq(engine.get_player(2).gold, 5)

	# --- Round 3: Turn 5 (Player 1) ---
	# P1 constructs Barracks at (3, 5) (costs 3 gold, leaves 2 gold). Cooldown starts at 1.
	var t5: int = engine.get_turn_id()
	var props5 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(1, t5, props5.find(&"barracks")))
	var slot5: int = engine.get_player_reserve(1).find(&"barracks")
	assert_true(engine.try_place_from_reserve(1, t5, Vector2i(3, 5), slot5, engine.get_reserve_revision(1)))
	assert_not_null(engine.begin_turn_resolution(t5))
	assert_true(engine.complete_turn_resolution(t5))
	assert_eq(engine.get_player(1).gold, 5) # 5 - 3 + 3 houses = 5 gold
	assert_eq(engine.get_player(1).military, 2) # +2 military from Barracks!

	# --- Round 3: Turn 6 (Player 2) ---
	# P2 constructs Barracks at (8, 5) (costs 3 gold).
	var t6: int = engine.get_turn_id()
	var props6 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(2, t6, props6.find(&"barracks")))
	var slot6: int = engine.get_player_reserve(2).find(&"barracks")
	assert_true(engine.try_place_from_reserve(2, t6, Vector2i(8, 5), slot6, engine.get_reserve_revision(2)))
	assert_not_null(engine.begin_turn_resolution(t6))
	assert_true(engine.complete_turn_resolution(t6))
	assert_eq(engine.get_player(2).military, 2)

	# --- Round 4: Turn 7 (Player 1) ---
	# P1 advances frontier: builds House at (4, 5). P1's Barracks cooldown decrements from 1 to 0!
	var t7: int = engine.get_turn_id()
	var props7 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(1, t7, props7.find(&"house")))
	var slot7: int = engine.get_player_reserve(1).find(&"house")
	assert_true(engine.try_place_from_reserve(1, t7, Vector2i(4, 5), slot7, engine.get_reserve_revision(1)))
	assert_not_null(engine.begin_turn_resolution(t7))
	assert_true(engine.complete_turn_resolution(t7))
	assert_eq(engine.get_player(1).military, 4) # 2 + 2 = 4 military

	# --- Round 4: Turn 8 (Player 2) ---
	# P2 advances frontier: builds House at (7, 5).
	var t8: int = engine.get_turn_id()
	var props8 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(2, t8, props8.find(&"house")))
	var slot8: int = engine.get_player_reserve(2).find(&"house")
	assert_true(engine.try_place_from_reserve(2, t8, Vector2i(7, 5), slot8, engine.get_reserve_revision(2)))
	assert_not_null(engine.begin_turn_resolution(t8))
	assert_true(engine.complete_turn_resolution(t8))
	assert_eq(engine.get_player(2).military, 4)

	# --- Round 5: Turn 9 (Player 1) ---
	# P1 advances frontier to (5, 5) with House.
	var t9: int = engine.get_turn_id()
	var props9 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(1, t9, props9.find(&"house")))
	var slot9: int = engine.get_player_reserve(1).find(&"house")
	assert_true(engine.try_place_from_reserve(1, t9, Vector2i(5, 5), slot9, engine.get_reserve_revision(1)))
	assert_not_null(engine.begin_turn_resolution(t9))
	assert_true(engine.complete_turn_resolution(t9))
	assert_eq(engine.get_player(1).military, 6) # 4 + 2 = 6 military (now >= 5!)

	# --- Round 5: Turn 10 (Player 2) ---
	# P2 constructs target Barracks at (6, 5) adjacent to P1 at (5, 5)!
	var t10: int = engine.get_turn_id()
	var props10 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(2, t10, props10.find(&"barracks")))
	var slot10: int = engine.get_player_reserve(2).find(&"barracks")
	assert_true(engine.try_place_from_reserve(2, t10, Vector2i(6, 5), slot10, engine.get_reserve_revision(2)))
	assert_not_null(engine.begin_turn_resolution(t10))
	assert_true(engine.complete_turn_resolution(t10))

	# Verify target Barracks at (6, 5) has exactly 3 physical integrity
	var target_barracks: TileInstance = engine.get_tile(Vector2i(6, 5))
	assert_not_null(target_barracks)
	assert_eq(target_barracks.physical_integrity, 3, "Target Barracks must have 3 integrity")

	# --- Round 6: Turn 11 (Player 1) ---
	# P1 has 6 Military Power.
	# But P1's Barracks at (3, 5) is at distance |3-6| = 3 > 2 (out of range).
	# P1 builds a forward Barracks at (5, 4), adjacent to P1's road at (5, 5).
	# Distance from (5, 4) to (6, 5) is |5-6| + |4-5| = 1 + 1 = 2 (in range!).
	var t11: int = engine.get_turn_id()
	var props11 := engine.get_acquisition_proposals()
	assert_true(engine.resolve_acquisition_pick(1, t11, props11.find(&"barracks")))
	var slot11: int = engine.get_player_reserve(1).find(&"barracks")
	assert_true(engine.try_place_from_reserve(1, t11, Vector2i(5, 4), slot11, engine.get_reserve_revision(1)))

	# Turn ends, forward Barracks starts initial cooldown 1.
	assert_not_null(engine.begin_turn_resolution(t11))
	assert_true(engine.complete_turn_resolution(t11))
	# P1 earned +2 (from 1st barracks) + 2 (from 2nd barracks) = +4 military. Total military = 6 + 4 = 10!
	assert_eq(engine.get_player(1).military, 10)

	# --- Round 6: Turn 12 (Player 2) ---
	var t12: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t12))
	assert_not_null(engine.begin_turn_resolution(t12))
	assert_true(engine.complete_turn_resolution(t12))

	# --- Round 7: Turn 13 (Player 1) ---
	# P1's forward Barracks at (5, 4) is now ready (cooldown 0)!
	var t13: int = engine.get_turn_id()
	var forward_barracks: TileInstance = engine.get_tile(Vector2i(5, 4))
	assert_not_null(forward_barracks)
	assert_eq(forward_barracks.offensive_cooldown_turns, 0, "Forward Barracks must be ready")

	# Step 6: Resolve acquisition phase before attacking
	assert_true(engine.resolve_acquisition_skip(1, t13))

	# Step 7 & 8: First attack against opponent Barracks at (6, 5)
	var rev13: int = engine.get_board_revision()
	var gen13: int = engine.get_match_generation()
	assert_true(
		engine.try_activate_offensive_ability(1, t13, Vector2i(5, 4), Vector2i(6, 5), rev13, gen13),
		"First attack must succeed"
	)
	assert_eq(engine.get_player(1).military, 5, "10 - 5 = 5 Military Power remaining")

	# Step 8: Verify first attack leaves exactly 1 integrity (3 - 2 = 1)
	target_barracks = engine.get_tile(Vector2i(6, 5))
	assert_not_null(target_barracks)
	assert_eq(target_barracks.physical_integrity, 1, "Target Barracks must have exactly 1 integrity after first attack")
	forward_barracks = engine.get_tile(Vector2i(5, 4))
	assert_eq(forward_barracks.offensive_cooldown_turns, 2, "Barracks cooldown must be 2")

	# Step 10: Verify cooldown restrictions (cannot attack again on same turn)
	assert_false(
		engine.try_activate_offensive_ability(1, t13, Vector2i(5, 4), Vector2i(6, 5)),
		"Attack must be rejected due to cooldown"
	)

	# Complete Turn 13
	assert_not_null(engine.begin_turn_resolution(t13))
	assert_true(engine.complete_turn_resolution(t13))
	# P1 earned +4 military -> military is now 5 + 4 = 9 (Step 11: retained sufficient military!)

	# --- Round 7: Turn 14 (Player 2) ---
	# Step 9: Verify damage persistence across intervening turns
	target_barracks = engine.get_tile(Vector2i(6, 5))
	assert_not_null(target_barracks)
	assert_eq(target_barracks.physical_integrity, 1, "Damage must persist on opponent turn")
	var t14: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t14))
	assert_not_null(engine.begin_turn_resolution(t14))
	assert_true(engine.complete_turn_resolution(t14))

	# --- Round 8: Turn 15 (Player 1) ---
	# Turn 15: forward Barracks cooldown decrements from 2 to 1 (still in cooldown, Step 10)
	forward_barracks = engine.get_tile(Vector2i(5, 4))
	assert_not_null(forward_barracks)
	assert_eq(forward_barracks.offensive_cooldown_turns, 1)
	var t15: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t15))
	assert_false(
		engine.try_activate_offensive_ability(1, t15, Vector2i(5, 4), Vector2i(6, 5)),
		"Attack must be rejected while cooldown is 1"
	)
	assert_not_null(engine.begin_turn_resolution(t15))
	assert_true(engine.complete_turn_resolution(t15))

	# --- Round 8: Turn 16 (Player 2) ---
	var t16: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t16))
	assert_not_null(engine.begin_turn_resolution(t16))
	assert_true(engine.complete_turn_resolution(t16))

	# --- Round 9: Turn 17 (Player 1) ---
	# Forward Barracks cooldown decrements from 1 to 0 -> Ready for second attack!
	forward_barracks = engine.get_tile(Vector2i(5, 4))
	assert_not_null(forward_barracks)
	assert_eq(forward_barracks.offensive_cooldown_turns, 0, "Forward Barracks must be ready on Turn 17")
	assert_true(engine.get_player(1).military >= 5, "P1 has sufficient Military Power")

	var t17: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t17))

	# Track damage reported on second attack using Array
	var attack_events: Array[Dictionary] = []
	var destroyed_events: Array[Dictionary] = []
	engine.tile_attacked.connect(func(_src: Vector2i, _tgt: Vector2i, _pil: int, dmg: int, data: Dictionary = {}) -> void:
		attack_events.append({"damage": dmg, "data": data})
	)
	engine.tile_destroyed.connect(func(coords: Vector2i, p_owner: int, def_id: StringName, orient: int = 0) -> void:
		destroyed_events.append({"coords": coords, "owner": p_owner, "def_id": def_id, "orient": orient})
	)

	# Step 12: Execute second attack
	var rev17: int = engine.get_board_revision()
	var gen17: int = engine.get_match_generation()
	assert_true(
		engine.try_activate_offensive_ability(1, t17, Vector2i(5, 4), Vector2i(6, 5), rev17, gen17),
		"Second attack must succeed"
	)

	# Step 13: Verify actual damage of 1 and permanent target destruction
	assert_false(attack_events.is_empty(), "Attack event must be emitted")
	assert_eq(attack_events[0].damage, 1, "Second attack actual damage must be exactly 1")
	assert_false(destroyed_events.is_empty(), "Destroyed event must be emitted")
	assert_eq(destroyed_events[0].coords, Vector2i(6, 5), "Destroyed coordinates must be (6, 5)")
	assert_null(engine.get_tile(Vector2i(6, 5)), "Target Barracks must be permanently removed from board")
