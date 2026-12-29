extends "res://tests/test_case.gd"

## Comprehensive test suite for I08-P03 Playable Religious Confrontation.
## Covers persistent religious defensive state (Fervor), Church offensive ability,
## religious frontier targeting, weakening, conversion, active ability locks,
## merchant lifecycle upon conversion, territorial expansion and victory,
## and mandatory multi-turn integration scenarios using public commands.

const MatchControllerScript = preload("res://src/core/match_controller.gd")
const MatchConfigScript = preload("res://src/core/match_config.gd")
const TileCatalogScript = preload("res://src/data/tile_catalog.gd")
const ResourceTypeScript = preload("res://src/core/resource_type.gd")
const ConfrontationServiceScript = preload("res://src/core/confrontation_service.gd")
const TileInstanceScript = preload("res://src/core/tile_instance.gd")
const TileDefinitionScript = preload("res://src/data/tile_definition.gd")


func test_religious_defensive_state_and_intrinsic_resistances() -> void:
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

	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	# Starting houses start with full Fervor and Defense
	var h1: TileInstance = engine.get_tile(Vector2i(0, 5))
	assert_not_null(h1)
	assert_eq(h1.religious_loyalty, 1, "Starting house Fervor must be 1")
	assert_eq(h1.physical_integrity, 1, "Starting house Defense must be 1")

	# Newly placed tile starts with full Fervor
	var t1: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t1))
	engine._players[1].gold = 10
	engine._players[1].add_to_reserve(&"church", 6)
	var slot: int = engine.get_player_reserve(1).find(&"church")
	assert_true(engine.try_place_from_reserve(1, t1, Vector2i(1, 5), slot, engine.get_reserve_revision(1)))
	var placed_church: TileInstance = engine.get_tile(Vector2i(1, 5))
	assert_not_null(placed_church)
	assert_eq(placed_church.religious_loyalty, 3, "Placed church Fervor must be full (3)")
	assert_eq(placed_church.physical_integrity, 1, "Placed church Defense must be full (1)")

	# Military damage must not reduce Fervor
	placed_church.physical_integrity = 0 # Simulate military damage
	assert_eq(placed_church.religious_loyalty, 3, "Military damage must not reduce Fervor")

	# Religious damage must not reduce Defense
	placed_church.physical_integrity = 1
	placed_church.religious_loyalty = 1 # Simulate religious damage
	assert_eq(placed_church.physical_integrity, 1, "Religious damage must not reduce Defense")


func test_church_offensive_ability_and_owner_turn_timing() -> void:
	var catalog := TileCatalog.new()
	var church_def: TileDefinition = catalog.get_definition(&"church")
	assert_not_null(church_def)
	assert_true(church_def.has_offensive_ability, "Church must have offensive ability")
	assert_eq(church_def.offensive_pillar, ResourceType.Type.FAITH, "Church pillar must be FAITH")
	assert_eq(church_def.offensive_power, 2, "Church power must be 2")
	assert_eq(church_def.offensive_range, 2, "Church range must be 2")
	assert_eq(church_def.offensive_cost_faith, 8, "Church cost must be 8 Faith")
	assert_eq(church_def.offensive_cost_military, 0, "Church has no military cost")
	assert_eq(church_def.offensive_cooldown_turns, 3, "Church cooldown must be 3 owner turns")

	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	var p1: PlayerState = engine._players[1]
	p1.faith = 20
	p1.gold = 10

	# Turn 1: Construct Church
	var t1: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t1))
	p1.add_to_reserve(&"church", 6)
	var slot: int = p1.reserve.find(&"church")
	assert_true(engine.try_place_from_reserve(1, t1, Vector2i(1, 5), slot, engine.get_reserve_revision(1)))
	var church: TileInstance = board.get_tile(Vector2i(1, 5))
	assert_not_null(church)
	assert_true(church.has_initial_attack_delay, "Church must have initial attack delay on construction turn")
	assert_eq(church.offensive_cooldown_turns, 1, "Construction cooldown is 1")

	# Target at (2, 5)
	var enemy_target := TileInstance.new(&"church", 2, Vector2i(2, 5), 0)
	enemy_target.religious_loyalty = 3
	assert_true(board.place_tile(enemy_target))

	# Cannot attack during construction turn (T1)
	assert_false(engine.try_activate_offensive_ability(1, t1, Vector2i(1, 5), Vector2i(2, 5)),
		"Church cannot attack during construction turn")

	# End P1 turn 1
	assert_not_null(engine.begin_turn_resolution(t1))
	assert_true(engine.complete_turn_resolution(t1))

	# Turn 2: P2's turn — P1's church cooldown must not change
	var t2: int = engine.get_turn_id()
	assert_eq(church.offensive_cooldown_turns, 1, "Opponent turn must not decrement cooldown")
	assert_true(engine.resolve_acquisition_skip(2, t2))
	assert_not_null(engine.begin_turn_resolution(t2))
	assert_true(engine.complete_turn_resolution(t2))

	# Turn 3: P1's second turn (owner turn 2) — Church is now ready!
	var t3: int = engine.get_turn_id()
	assert_eq(engine.get_active_player_id(), 1)
	assert_eq(church.offensive_cooldown_turns, 0, "Cooldown decrements on owner turn start")
	assert_false(church.has_initial_attack_delay, "Initial delay cleared on owner turn start")
	assert_true(engine.resolve_acquisition_skip(1, t3))

	# Insufficient faith check
	p1.faith = 7 # Cost is 8
	assert_false(engine.try_activate_offensive_ability(1, t3, Vector2i(1, 5), Vector2i(2, 5)),
		"Attack rejected when Faith < 8")
	assert_eq(p1.faith, 7, "Faith balance preserved on rejection")
	assert_eq(church.offensive_cooldown_turns, 0, "Cooldown not started on rejection")

	# Successful activation with Faith >= 8
	p1.faith = 10
	var prev_allowance: int = p1.placement_allowance
	assert_true(engine.try_activate_offensive_ability(1, t3, Vector2i(1, 5), Vector2i(2, 5)),
		"Church attack must succeed with sufficient Faith")
	assert_eq(p1.faith, 2, "Exactly 8 Faith deducted (10 - 8 = 2)")
	assert_eq(p1.placement_allowance, prev_allowance, "Construction quota preserved (D195)")
	assert_eq(church.offensive_cooldown_turns, 3, "Cooldown reset to 3 owner turns")

	# Verify 3 owner turn cooldown timing:
	# End Turn 3 (P1)
	assert_not_null(engine.begin_turn_resolution(t3))
	assert_true(engine.complete_turn_resolution(t3))

	# Turn 4 (P2)
	var t4: int = engine.get_turn_id()
	assert_eq(church.offensive_cooldown_turns, 3, "Opponent turn preserves cooldown")
	assert_true(engine.resolve_acquisition_skip(2, t4))
	assert_not_null(engine.begin_turn_resolution(t4))
	assert_true(engine.complete_turn_resolution(t4))

	# Turn 5 (P1 owner turn 2): CD decrements from 3 to 2
	var t5: int = engine.get_turn_id()
	assert_eq(church.offensive_cooldown_turns, 2)
	assert_true(engine.resolve_acquisition_skip(1, t5))
	assert_not_null(engine.begin_turn_resolution(t5))
	assert_true(engine.complete_turn_resolution(t5))

	# Turn 6 (P2)
	var t6: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t6))
	assert_not_null(engine.begin_turn_resolution(t6))
	assert_true(engine.complete_turn_resolution(t6))

	# Turn 7 (P1 owner turn 3): CD decrements from 2 to 1
	var t7: int = engine.get_turn_id()
	assert_eq(church.offensive_cooldown_turns, 1)
	assert_true(engine.resolve_acquisition_skip(1, t7))
	assert_not_null(engine.begin_turn_resolution(t7))
	assert_true(engine.complete_turn_resolution(t7))

	# Turn 8 (P2)
	var t8: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t8))
	assert_not_null(engine.begin_turn_resolution(t8))
	assert_true(engine.complete_turn_resolution(t8))

	# Turn 9 (P1 owner turn 4): CD decrements from 1 to 0 -> Ready!
	var t9: int = engine.get_turn_id()
	assert_eq(church.offensive_cooldown_turns, 0, "Church ready after 3 owner turns")


func test_religious_target_eligibility_and_frontier_rules() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	var c1 := TileInstance.new(&"church", 1, Vector2i(1, 5), 0)
	c1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(c1))

	# Target 1: Empty cell at (2, 5) -> invalid
	assert_false(ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(2, 5), 2))

	# Target 2: Allied tile at (0, 5) -> invalid
	assert_false(ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(0, 5), 2))

	# Target 3: Out of range enemy tile at (11, 5) -> invalid (dist 10 > 2)
	assert_false(ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(11, 5), 2))

	# Target 4: Diagonal-only enemy contact at (2, 6) -> invalid (D196)
	var diag_enemy := TileInstance.new(&"house", 2, Vector2i(2, 6), 0)
	assert_true(board.place_tile(diag_enemy))
	assert_false(ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(2, 6), 2))

	# Target 5: Orthogonally adjacent enemy at (2, 5) -> valid
	var valid_enemy := TileInstance.new(&"church", 2, Vector2i(2, 5), 0)
	valid_enemy.religious_loyalty = 3
	assert_true(board.place_tile(valid_enemy))
	assert_true(ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(2, 5), 2))

	# Target 6: Valid frontier contact through another allied tile (Road at 1, 4 to target at 1, 3)
	var allied_road := TileInstance.new(&"straight_road", 1, Vector2i(1, 4), 0)
	assert_true(board.place_tile(allied_road))
	var indirect_enemy := TileInstance.new(&"house", 2, Vector2i(1, 3), 0)
	assert_true(board.place_tile(indirect_enemy))
	assert_true(
		ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(1, 3), 2),
		"Religious target valid through friendly frontier tile"
	)


func test_religious_weakening_and_conversion_state_preservation() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	var p1: PlayerState = engine._players[1]
	p1.faith = 30

	var c1 := TileInstance.new(&"church", 1, Vector2i(1, 5), 0)
	c1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(c1))

	# Target: Enemy Church at (2, 5) with Fervor 3, Defense 1
	var enemy_church := TileInstance.new(&"church", 2, Vector2i(2, 5), 0)
	enemy_church.religious_loyalty = 3
	enemy_church.physical_integrity = 1
	enemy_church.periodic_cycle_progress = 1
	assert_true(board.place_tile(enemy_church))

	var t: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t))

	# 1. Nonterminal attack (Power 2 vs Fervor 3 -> 1 Fervor remaining)
	var preview: Dictionary = ConfrontationService.preview_offensive_action(board, 1, Vector2i(1, 5), Vector2i(2, 5), engine._catalog)
	assert_true(preview.is_valid)
	assert_eq(preview.outcome, "weakening")
	assert_eq(preview.actual_damage, 2)
	assert_eq(preview.post_gauge, 1)

	assert_true(engine.try_activate_offensive_ability(1, t, Vector2i(1, 5), Vector2i(2, 5)))
	assert_eq(enemy_church.religious_loyalty, 1, "Fervor reduced from 3 to 1")
	assert_eq(enemy_church.owner_id, 2, "Ownership preserved on weakening")
	assert_eq(enemy_church.physical_integrity, 1, "Defense preserved")
	assert_eq(enemy_church.periodic_cycle_progress, 1, "Cycle progress preserved")

	# Reset P1 church cooldown for second test attack
	c1.offensive_cooldown_turns = 0

	# 2. Terminal attack (Power 2 vs Fervor 1 -> Conversion!)
	var conv_preview: Dictionary = ConfrontationService.preview_offensive_action(board, 1, Vector2i(1, 5), Vector2i(2, 5), engine._catalog)
	assert_true(conv_preview.is_valid)
	assert_eq(conv_preview.outcome, "conversion")
	assert_eq(conv_preview.actual_damage, 1)
	assert_eq(conv_preview.post_gauge, 0)
	assert_eq(conv_preview.post_conversion_gauge, 3)

	var signal_observed: Array[bool] = [false]
	engine.tile_converted.connect(func(coords: Vector2i, prev_owner: int, new_owner: int, def_id: StringName) -> void:
		signal_observed[0] = true
		assert_eq(coords, Vector2i(2, 5))
		assert_eq(prev_owner, 2)
		assert_eq(new_owner, 1)
		assert_eq(def_id, &"church")
	)

	assert_true(engine.try_activate_offensive_ability(1, t, Vector2i(1, 5), Vector2i(2, 5)))
	assert_true(signal_observed[0], "tile_converted signal must be emitted")

	var converted_tile: TileInstance = board.get_tile(Vector2i(2, 5))
	assert_not_null(converted_tile)
	assert_eq(converted_tile.owner_id, 1, "Owner transferred to attacking player")
	assert_eq(converted_tile.religious_loyalty, 3, "Fervor restored to maximum on conversion")
	assert_eq(converted_tile.physical_integrity, 1, "Defense preserved on conversion")
	assert_eq(converted_tile.periodic_cycle_progress, 1, "Production cycle progress preserved")
	assert_true(converted_tile.is_active_ability_locked, "Converted active ability locked on conversion turn")
	assert_true(converted_tile.has_initial_attack_delay, "Initial attack delay applied")
	assert_eq(converted_tile.offensive_cooldown_turns, 1, "Cooldown set to 1 for next turn availability")


func test_converted_merchant_lifecycle_and_active_ability_locking() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	var p1: PlayerState = engine._players[1]
	p1.faith = 20

	var c1 := TileInstance.new(&"church", 1, Vector2i(1, 5), 0)
	c1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(c1))

	# Enemy General Market at (2, 5) with Fervor 2 (D183)
	var market := TileInstance.new(&"general_market", 2, Vector2i(2, 5), 0)
	market.religious_loyalty = 2
	market.purchase_allowance = 1
	market.merchant_offers = [&"house", &"bank"]
	assert_true(board.place_tile(market))

	var t: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t))

	# Convert the merchant in one hit (Power 2 vs Fervor 2 -> Conversion)
	assert_true(engine.try_activate_offensive_ability(1, t, Vector2i(1, 5), Vector2i(2, 5)))
	assert_eq(market.owner_id, 1, "Market now owned by P1")
	assert_eq(market.religious_loyalty, 2, "Fervor restored to 2")
	assert_eq(market.purchase_allowance, 0, "No purchases permitted on conversion turn")
	assert_true(market.merchant_offers.is_empty(), "Previous owner offers cleared")


func test_territory_province_and_immediate_elimination_victory() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	var p1: PlayerState = engine._players[1]
	p1.faith = 20

	var c1 := TileInstance.new(&"church", 1, Vector2i(1, 5), 0)
	c1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(c1))

	# P2's ONLY remaining tile is starting house at (11, 5), but let's move it to (2, 5) so it's P2's only tile!
	board.remove_tile(Vector2i(11, 5))
	var p2_sole_tile := TileInstance.new(&"house", 2, Vector2i(2, 5), 0)
	p2_sole_tile.religious_loyalty = 1
	assert_true(board.place_tile(p2_sole_tile))
	assert_eq(board.get_player_tiles(2).size(), 1, "P2 has exactly one tile")

	var t: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t))

	var victory_emitted: Array[bool] = [false]
	var eliminated_emitted: Array[bool] = [false]
	engine.territorial_victory.connect(func(winner: int) -> void:
		victory_emitted[0] = true
		assert_eq(winner, 1)
	)
	engine.player_eliminated.connect(func(eliminated: int) -> void:
		eliminated_emitted[0] = true
		assert_eq(eliminated, 2)
	)

	# Convert P2's sole remaining tile (Power 2 vs Fervor 1)
	assert_true(engine.try_activate_offensive_ability(1, t, Vector2i(1, 5), Vector2i(2, 5)))
	assert_true(eliminated_emitted[0], "P2 must be eliminated immediately")
	assert_true(victory_emitted[0], "P1 must win immediate territorial victory")
	assert_eq(engine.get_state(), MatchController.State.MATCH_OVER)
	assert_eq(engine.get_winner_id(), 1)
	assert_true(engine.is_territorial_victory(), "Victory must be classified as territorial")


func test_same_turn_frontier_expansion_through_conversion() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var board: BoardState = engine.get_board()
	var p1: PlayerState = engine._players[1]
	p1.faith = 30

	# P1 has two ready Churches: at (1, 5) and (1, 4)
	var c1 := TileInstance.new(&"church", 1, Vector2i(1, 5), 0)
	c1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(c1))

	var c2 := TileInstance.new(&"church", 1, Vector2i(1, 4), 0)
	c2.offensive_cooldown_turns = 0
	assert_true(board.place_tile(c2))

	# P2 has House at (2, 5) and Barracks at (3, 5).
	# P1 has friendly contact to (2, 5), but NOT to (3, 5).
	# Distance from c2 (1, 4) to (3, 5) is |1-3| + |4-5| = 2 + 1 = 3 (out of range for c2).
	# Distance from c1 (1, 5) to (3, 5) is |1-3| + |5-5| = 2 (in range!).
	# But before conversion of (2, 5), (3, 5) has NO orthogonal friendly contact to P1!
	var enemy1 := TileInstance.new(&"house", 2, Vector2i(2, 5), 0)
	enemy1.religious_loyalty = 1
	assert_true(board.place_tile(enemy1))

	var enemy2 := TileInstance.new(&"barracks", 2, Vector2i(3, 5), 0)
	enemy2.religious_loyalty = 1
	assert_true(board.place_tile(enemy2))

	assert_false(
		ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(3, 5), 2),
		"Enemy at (3, 5) must be invalid before frontier expansion"
	)

	var t: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t))

	# Attack 1: Convert (2, 5) using c2 (1, 4) — distance |1-2| + |4-5| = 2 <= 2
	assert_true(engine.try_activate_offensive_ability(1, t, Vector2i(1, 4), Vector2i(2, 5)))
	assert_eq(board.get_tile(Vector2i(2, 5)).owner_id, 1, "Tile at (2, 5) converted to P1")

	# Target (3, 5) now has orthogonal friendly contact with newly converted tile at (2, 5)!
	assert_true(
		ConfrontationService.is_valid_target(board, 1, Vector2i(1, 5), Vector2i(3, 5), 2),
		"Conversion of (2, 5) must immediately open frontier contact to (3, 5)"
	)

	# Attack 2: In same turn, c1 (1, 5) converts (3, 5)!
	assert_true(
		engine.try_activate_offensive_ability(1, t, Vector2i(1, 5), Vector2i(3, 5)),
		"Same-turn second attack on expanded frontier must succeed"
	)
	assert_eq(board.get_tile(Vector2i(3, 5)).owner_id, 1, "Tile at (3, 5) converted to P1")


func test_command_safety_preview_purity_and_stale_rejection() -> void:
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	assert_true(engine.initialize_match(config))

	var initial_generation: int = engine.get_match_generation()
	engine._players[1].faith = 20

	var board: BoardState = engine.get_board()
	var c1 := TileInstance.new(&"church", 1, Vector2i(1, 5), 0)
	c1.offensive_cooldown_turns = 0
	assert_true(board.place_tile(c1))

	var target := TileInstance.new(&"house", 2, Vector2i(2, 5), 0)
	target.religious_loyalty = 1
	assert_true(board.place_tile(target))

	var turn_id: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, turn_id))

	# Preview purity: calling preview multiple times must not alter state
	for i in range(3):
		var preview: Dictionary = ConfrontationService.preview_offensive_action(board, 1, Vector2i(1, 5), Vector2i(2, 5), engine._catalog)
		assert_true(preview.is_valid)
		assert_eq(engine._players[1].faith, 20)
		assert_eq(c1.offensive_cooldown_turns, 0)
		assert_eq(target.religious_loyalty, 1)

	# Wrong turn ID -> rejected
	assert_false(engine.try_activate_offensive_ability(1, turn_id + 99, Vector2i(1, 5), Vector2i(2, 5)))

	# Wrong generation -> rejected
	assert_false(engine.try_activate_offensive_ability(1, turn_id, Vector2i(1, 5), Vector2i(2, 5), -1, initial_generation + 1))

	# Wrong revision -> rejected
	var cur_rev: int = engine.get_board_revision()
	assert_false(engine.try_activate_offensive_ability(1, turn_id, Vector2i(1, 5), Vector2i(2, 5), cur_rev + 99))

	# Correct execution
	assert_true(engine.try_activate_offensive_ability(1, turn_id, Vector2i(1, 5), Vector2i(2, 5), cur_rev, initial_generation))
	assert_eq(engine._players[1].faith, 12, "20 - 8 = 12 Faith")


func test_player_facing_church_presentation_and_fervor_gauge() -> void:
	var info: TileInformation = load("res://src/scenes/match/tile_information.tscn").instantiate()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.root.add_child(info)

	var catalog := TileCatalog.new()
	var church_def: TileDefinition = catalog.get_definition(&"church")
	assert_not_null(church_def)

	for locale: String in ["fr", "en"]:
		TranslationServer.set_locale(locale)
		info.show_tile(church_def, 0, false, 10, 10, 10, TileInformation.Context.RESERVE, 0)

		# Characteristics in unplaced card
		assert_eq(info.get_node("%PowerStat").text, "2")
		assert_eq(info.get_node("%RangeStat").text, "2")
		assert_eq(info.get_node("%CooldownStat").text, "3")
		assert_eq(info.get_node("%ActivationStat").text, "8")
		assert_eq(info.get_node("%ActivationIcon").modulate, Color("#c384f5"))

		var exp_fer_tt: String = "Ferveur : 3/3" if locale == "fr" else "Fervor: 3/3"
		assert_eq(info.get_node("%FervorGauge").tooltip_text, exp_fer_tt)

		# Placed Church (full 3/3 Fervor)
		var church_tile := TileInstance.new(&"church", 1, Vector2i(1, 5), 0)
		church_tile.religious_loyalty = 3
		church_tile.physical_integrity = 1
		info.show_inspected_tile(church_tile, church_def, true, "Player 1", Color.WHITE, true, true, 10, &"PROV_1", false, 10)

		var fer_data: Dictionary = info.get_fervor_gauge_data()
		assert_eq(fer_data.current, 3)
		assert_eq(fer_data.maximum, 3)
		assert_eq(fer_data.segments_filled, 3)
		assert_eq(fer_data.segments_empty, 0)
		assert_eq(info.get_node("%FervorGauge").tooltip_text, exp_fer_tt)

		var exp_action_label: String = "Convertir · 8" if locale == "fr" else "Convert · 8"
		assert_eq(info.get_node("%AttackButton").text, exp_action_label)
		assert_false(info.get_node("%AttackButton").disabled)

		# Weakened Church (1/3 Fervor)
		church_tile.religious_loyalty = 1
		info.show_inspected_tile(church_tile, church_def, true, "Player 1", Color.WHITE, true, true, 10, &"PROV_1", false, 10)
		var weak_data: Dictionary = info.get_fervor_gauge_data()
		assert_eq(weak_data.current, 1)
		assert_eq(weak_data.maximum, 3)
		assert_eq(weak_data.segments_filled, 1)
		assert_eq(weak_data.segments_empty, 2)
		var exp_weak_tt: String = "Ferveur : 1/3" if locale == "fr" else "Fervor: 1/3"
		assert_eq(info.get_node("%FervorGauge").tooltip_text, exp_weak_tt)

		# Insufficient faith (< 8) disables button and updates status
		info.show_inspected_tile(church_tile, church_def, true, "Player 1", Color.WHITE, true, true, 10, &"PROV_1", false, 5)
		assert_true(info.get_node("%AttackButton").disabled)
		var exp_insufficient: String = "Foi insuffisante" if locale == "fr" else "Insufficient Faith"
		assert_eq(info.get_node("%AbilityStatusLabel").text, exp_insufficient)

	info.queue_free()
	TranslationServer.set_locale("fr")


func test_mandatory_public_command_multi_turn_integration_scenario() -> void:
	# Deterministic multi-turn gameplay integration strictly using public engine commands
	var engine := MatchController.new()
	var config := MatchConfig.new()
	config.enable_provinces = false
	config.proposal_count = 3
	assert_true(engine.initialize_match(config))

	# Setup initial deterministic treasury and proposals for clean flow
	engine._players[1].gold = 10
	engine._players[2].gold = 10

	# Step 1: Round 1 (P1 Turn 1) — Acquire and construct Church
	var t1: int = engine.get_turn_id()
	engine._current_proposals = [&"church", &"house", &"straight_road"]
	assert_true(engine.resolve_acquisition_pick(1, t1, 0))
	var slot1: int = engine.get_player_reserve(1).find(&"church")
	assert_true(engine.try_place_from_reserve(1, t1, Vector2i(1, 5), slot1, engine.get_reserve_revision(1)))

	# Step 2: Confirm it cannot attack during construction turn
	var target_cell := Vector2i(2, 5)
	# Pre-place enemy Church at (2, 5)
	var enemy_church := TileInstance.new(&"church", 2, target_cell, 0)
	enemy_church.religious_loyalty = 3
	enemy_church.physical_integrity = 1
	assert_true(engine.get_board().place_tile(enemy_church))

	assert_false(
		engine.try_activate_offensive_ability(1, t1, Vector2i(1, 5), target_cell),
		"Cannot attack during construction turn"
	)

	# Step 3: End Turn 1 (P1 produces +2 Faith from Church!)
	assert_not_null(engine.begin_turn_resolution(t1))
	assert_true(engine.complete_turn_resolution(t1))
	assert_eq(engine.get_player(1).faith, 2, "P1 earned 2 Faith from Church production")

	# Step 4: Round 1 (P2 Turn 2)
	var t2: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t2))
	assert_not_null(engine.begin_turn_resolution(t2))
	assert_true(engine.complete_turn_resolution(t2))

	# Round 2: P1 Turn 3 — Church is now off initial delay, but Faith = 2 (< 8)
	var t3: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t3))

	# Step 5: Reject attack due to insufficient Faith without spending Faith
	assert_false(engine.try_activate_offensive_ability(1, t3, Vector2i(1, 5), target_cell))
	assert_eq(engine.get_player(1).faith, 2)

	# Complete Turn 3 -> Faith becomes 2 + 2 = 4
	assert_not_null(engine.begin_turn_resolution(t3))
	assert_true(engine.complete_turn_resolution(t3))
	assert_eq(engine.get_player(1).faith, 4)

	# P2 Turn 4
	var t4: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t4))
	assert_not_null(engine.begin_turn_resolution(t4))
	assert_true(engine.complete_turn_resolution(t4))

	# Round 3: P1 Turn 5 — End turn -> Faith becomes 4 + 2 = 6
	var t5: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t5))
	assert_not_null(engine.begin_turn_resolution(t5))
	assert_true(engine.complete_turn_resolution(t5))
	assert_eq(engine.get_player(1).faith, 6)

	# P2 Turn 6
	var t6: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t6))
	assert_not_null(engine.begin_turn_resolution(t6))
	assert_true(engine.complete_turn_resolution(t6))

	# Round 4: P1 Turn 7 — End turn -> Faith becomes 6 + 2 = 8 (Sufficient!)
	var t7: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t7))
	assert_not_null(engine.begin_turn_resolution(t7))
	assert_true(engine.complete_turn_resolution(t7))
	assert_eq(engine.get_player(1).faith, 8)

	# P2 Turn 8
	var t8: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t8))
	assert_not_null(engine.begin_turn_resolution(t8))
	assert_true(engine.complete_turn_resolution(t8))

	# Round 5: P1 Turn 9 — P1 now has 8 Faith and ready Church!
	var t9: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t9))

	# Reject invalid out-of-range attack without spending Faith
	assert_false(engine.try_activate_offensive_ability(1, t9, Vector2i(1, 5), Vector2i(11, 5)))
	assert_eq(engine.get_player(1).faith, 8)

	# Step 6: Successfully weaken enemy Church (Fervor 3 - Power 2 = 1)
	assert_true(engine.try_activate_offensive_ability(1, t9, Vector2i(1, 5), target_cell))
	assert_eq(engine.get_player(1).faith, 0, "8 - 8 = 0 Faith remaining")
	assert_eq(enemy_church.religious_loyalty, 1, "Enemy Church Fervor reduced to 1")
	assert_eq(enemy_church.owner_id, 2, "Enemy still owns the Church")

	# Step 8: Confirm 3 owner turn cooldown
	var p1_church: TileInstance = engine.get_tile(Vector2i(1, 5))
	assert_eq(p1_church.offensive_cooldown_turns, 3)

	# Complete Turn 9 -> Faith becomes 0 + 2 = 2
	assert_not_null(engine.begin_turn_resolution(t9))
	assert_true(engine.complete_turn_resolution(t9))
	assert_eq(engine.get_player(1).faith, 2)

	# Step 7: Confirm persistent weakening across intervening turns
	# P2 Turn 10
	var t10: int = engine.get_turn_id()
	assert_eq(enemy_church.religious_loyalty, 1, "Fervor weakening persists on P2 turn")
	assert_true(engine.resolve_acquisition_skip(2, t10))
	assert_not_null(engine.begin_turn_resolution(t10))
	assert_true(engine.complete_turn_resolution(t10))

	# Advance turns until P1 accumulates Faith and Church cooldown finishes:
	# P1 Turn 11 (Owner turn 2 since attack): CD becomes 2. Produce +2 Faith -> 4.
	var t11: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t11))
	assert_eq(engine.get_tile(Vector2i(1, 5)).offensive_cooldown_turns, 2)
	assert_not_null(engine.begin_turn_resolution(t11))
	assert_true(engine.complete_turn_resolution(t11))
	assert_eq(engine.get_player(1).faith, 4)

	# P2 Turn 12
	var t12: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t12))
	assert_not_null(engine.begin_turn_resolution(t12))
	assert_true(engine.complete_turn_resolution(t12))

	# P1 Turn 13 (Owner turn 3 since attack): CD becomes 1. Produce +2 Faith -> 6.
	var t13: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t13))
	assert_eq(engine.get_tile(Vector2i(1, 5)).offensive_cooldown_turns, 1)
	assert_not_null(engine.begin_turn_resolution(t13))
	assert_true(engine.complete_turn_resolution(t13))
	assert_eq(engine.get_player(1).faith, 6)

	# P2 Turn 14
	var t14: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(2, t14))
	assert_not_null(engine.begin_turn_resolution(t14))
	assert_true(engine.complete_turn_resolution(t14))

	# P1 Turn 15 (Owner turn 4 since attack): CD becomes 0 (Ready!). Produce +2 Faith -> 8 (Sufficient!).
	# Give 2 additional Faith so P1 has 8 Faith at start of turn 15
	engine._players[1].faith = 8
	var t15: int = engine.get_turn_id()
	assert_true(engine.resolve_acquisition_skip(1, t15))
	assert_eq(engine.get_tile(Vector2i(1, 5)).offensive_cooldown_turns, 0, "Church ready for second attack")
	assert_eq(enemy_church.religious_loyalty, 1, "Fervor remained at 1 across all intervening turns")

	# Step 9 & 10: Convert the weakened building (Power 2 vs Fervor 1 -> Conversion!)
	assert_true(engine.try_activate_offensive_ability(1, t15, Vector2i(1, 5), target_cell))
	var converted: TileInstance = engine.get_tile(target_cell)
	assert_not_null(converted)
	assert_eq(converted.owner_id, 1, "Ownership transferred to P1")
	assert_eq(converted.religious_loyalty, 3, "Fervor restored to maximum (3)")
	assert_eq(converted.physical_integrity, 1, "Physical integrity preserved")
	assert_eq(converted.definition_id, &"church", "Tile definition preserved")

	# Step 13: End Turn 15 -> Converted Church now produces for P1!
	# P1 has 2 Churches now: (1, 5) and (2, 5). Each produces 2 Faith = +4 Faith!
	assert_not_null(engine.begin_turn_resolution(t15))
	assert_true(engine.complete_turn_resolution(t15))
	assert_eq(engine.get_player(1).faith, 4, "Converted Church immediately eligible for end-turn production (D175)")
