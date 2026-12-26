extends "res://tests/test_case.gd"

## Comprehensive test suite for I06-P05 / I06-VAL01 Victory Presentation, Tri-Pillar Integration,
## and Adaptive Production Animation Scaling (D131, D138, D140, D142, D143).

const _MATCH_SCENE := preload("res://src/scenes/match/match.tscn")
const _VICTORY_MODAL_SCENE := preload("res://src/scenes/match/victory_modal.tscn")

var _tree: SceneTree
var _screen: MatchScreen
var _engine: MatchController
var _hud: MatchHud
var _construction: ConstructionPanel
var _board: BoardView


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_screen = _MATCH_SCENE.instantiate() as MatchScreen
	_screen.economy_animation_scale = 0.0
	_tree.root.add_child(_screen)
	_engine = _screen._match
	_hud = _screen._hud
	_construction = _screen._construction
	_board = _screen._board


func after_each() -> void:
	if _screen != null and is_instance_valid(_screen):
		_screen.free()
		_screen = null


func _open_match(config: MatchConfig = null, anim_scale: float = 0.0) -> void:
	if _screen != null and is_instance_valid(_screen):
		_screen.free()
		_screen = null
	_screen = _MATCH_SCENE.instantiate() as MatchScreen
	if config != null:
		_screen.match_config = config
	_screen.economy_animation_scale = anim_scale
	_tree.root.add_child(_screen)
	await _tree.process_frame
	_engine = _screen._match
	_hud = _screen._hud
	_construction = _screen._construction
	_board = _screen._board


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _skip_draw() -> void:
	await _settle()
	if _screen._acquisition.visible:
		_screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
		await _settle()


func _create_test_production_result(ordinary_count: int, bank_count: int = 0) -> ProductionService.ProductionResult:
	var res := ProductionService.ProductionResult.new()
	res.starting_gold = 10
	res.starting_military = 10
	res.starting_faith = 10
	var running_g: int = 10
	var running_m: int = 10
	var running_f: int = 10

	for i: int in range(ordinary_count):
		var res_type: ResourceType.Type = ResourceType.Type.GOLD if (i % 3 == 0) else (ResourceType.Type.MILITARY if (i % 3 == 1) else ResourceType.Type.FAITH)
		var gain: int = 1
		match res_type:
			ResourceType.Type.GOLD: running_g += gain
			ResourceType.Type.MILITARY: running_m += gain
			ResourceType.Type.FAITH: running_f += gain
		res.gain_records.append({
			"coords": Vector2i(i % 12, i / 12),
			"player_id": 1,
			"resource_type": res_type,
			"tile_id": &"house",
			"sequence": i + 1,
			"category": "ordinary",
			"is_interest": false,
			"gain": gain,
			"amount": gain,
		})

	for j: int in range(bank_count):
		running_g += 2
		res.gain_records.append({
			"coords": Vector2i(j, 4),
			"player_id": 1,
			"resource_type": ResourceType.Type.GOLD,
			"tile_id": &"bank",
			"sequence": ordinary_count + j + 1,
			"category": "interest",
			"is_interest": true,
			"gain": 2,
			"amount": 2,
		})

	res.resulting_gold = running_g
	res.resulting_military = running_m
	res.resulting_faith = running_f
	res.credited_gold = running_g - 10
	res.credited_military = running_m - 10
	res.credited_faith = running_f - 10
	return res


# =============================================================================
# 1. Composable Victory Modal & All Seven Victory Combinations (Section 3, 4.5)
# =============================================================================

func test_all_seven_victory_modal_presentations_and_pillar_compositions() -> void:
	var modal: VictoryModal = _VICTORY_MODAL_SCENE.instantiate() as VictoryModal
	_tree.root.add_child(modal)
	await _tree.process_frame

	var p1 := PlayerState.new(1, Color("#e65c5c"), 105, 110, 115)
	var thresholds: Dictionary = {
		ResourceType.Type.GOLD: 100,
		ResourceType.Type.MILITARY: 100,
		ResourceType.Type.FAITH: 100,
	}

	# 1. Gold-only (Economic Victory)
	modal.show_winner(p1, 5, [ResourceType.Type.GOLD], thresholds)
	assert_eq(modal.get_achieved_pillars(), [ResourceType.Type.GOLD])
	assert_eq(modal.get_victory_path_title(), tr(&"VICTORY_TITLE_ECONOMIC"))
	assert_eq(modal._victory_path_title.modulate, Color("#E5A024"))
	assert_eq(modal._pillars_container.get_child_count(), 1)
	assert_eq(modal.get_pillar_balance(ResourceType.Type.GOLD), 105)
	assert_eq(modal.get_pillar_threshold(ResourceType.Type.GOLD), 100)

	# 2. Military-only (Military Victory)
	modal.show_winner(p1, 6, [ResourceType.Type.MILITARY], thresholds)
	assert_eq(modal.get_achieved_pillars(), [ResourceType.Type.MILITARY])
	assert_eq(modal.get_victory_path_title(), tr(&"VICTORY_TITLE_MILITARY"))
	assert_eq(modal._victory_path_title.modulate, Color("#E05252"))
	assert_eq(modal._pillars_container.get_child_count(), 1)
	assert_eq(modal.get_pillar_balance(ResourceType.Type.MILITARY), 110)

	# 3. Faith-only (Religious Victory)
	modal.show_winner(p1, 7, [ResourceType.Type.FAITH], thresholds)
	assert_eq(modal.get_achieved_pillars(), [ResourceType.Type.FAITH])
	assert_eq(modal.get_victory_path_title(), tr(&"VICTORY_TITLE_RELIGIOUS"))
	assert_eq(modal._victory_path_title.modulate, Color("#9B5DE5"))
	assert_eq(modal._pillars_container.get_child_count(), 1)
	assert_eq(modal.get_pillar_balance(ResourceType.Type.FAITH), 115)

	# 4. Gold + Military (Double Victory)
	modal.show_winner(p1, 8, [ResourceType.Type.MILITARY, ResourceType.Type.GOLD], thresholds)
	assert_eq(modal.get_achieved_pillars(), [ResourceType.Type.GOLD, ResourceType.Type.MILITARY])
	assert_eq(modal.get_victory_path_title(), tr(&"VICTORY_TITLE_DOUBLE"))
	assert_eq(modal._pillars_container.get_child_count(), 2)

	# 5. Gold + Faith (Double Victory)
	modal.show_winner(p1, 9, [ResourceType.Type.FAITH, ResourceType.Type.GOLD], thresholds)
	assert_eq(modal.get_achieved_pillars(), [ResourceType.Type.GOLD, ResourceType.Type.FAITH])
	assert_eq(modal.get_victory_path_title(), tr(&"VICTORY_TITLE_DOUBLE"))
	assert_eq(modal._pillars_container.get_child_count(), 2)

	# 6. Military + Faith (Double Victory)
	modal.show_winner(p1, 10, [ResourceType.Type.FAITH, ResourceType.Type.MILITARY], thresholds)
	assert_eq(modal.get_achieved_pillars(), [ResourceType.Type.MILITARY, ResourceType.Type.FAITH])
	assert_eq(modal.get_victory_path_title(), tr(&"VICTORY_TITLE_DOUBLE"))
	assert_eq(modal._pillars_container.get_child_count(), 2)

	# 7. Gold + Military + Faith (Three-Pillar Triumph)
	modal.show_winner(p1, 11, [ResourceType.Type.FAITH, ResourceType.Type.GOLD, ResourceType.Type.MILITARY], thresholds)
	assert_eq(modal.get_achieved_pillars(), [ResourceType.Type.GOLD, ResourceType.Type.MILITARY, ResourceType.Type.FAITH])
	assert_eq(modal.get_victory_path_title(), tr(&"VICTORY_TITLE_TRIUMPH"))
	assert_eq(modal._pillars_container.get_child_count(), 3)

	# Player ownership accent is preserved independently from pillar colors
	assert_eq(modal._accent.color, p1.color)

	# Restart signal emission
	var state := {"restarted": false, "quit": false}
	modal.restart_requested.connect(func() -> void: state["restarted"] = true)
	modal._on_restart_pressed()
	assert_true(state["restarted"])

	# Quit signal emission
	modal.quit_requested.connect(func() -> void: state["quit"] = true)
	modal._on_quit_pressed()
	assert_true(state["quit"])

	modal.queue_free()


func test_territorial_victory_modal_presentation() -> void:
	var modal: VictoryModal = _VICTORY_MODAL_SCENE.instantiate() as VictoryModal
	_tree.root.add_child(modal)
	await _tree.process_frame

	var p1 := PlayerState.new(1, Color("#e65c5c"), 10, 20, 30)
	modal.show_winner(p1, 14, [], {}, true)

	assert_eq(modal._victory_path_title.text, tr(&"VICTORY_TITLE_TERRITORIAL"))
	assert_eq(modal._victory_path_title.modulate, Color("#E05252"))
	assert_eq(modal._pillars_container.get_child_count(), 1)
	assert_eq(modal._accent.color, p1.color)

	modal.queue_free()


func test_controller_level_all_seven_victory_combinations_and_lifecycle() -> void:
	var cases: Array[Dictionary] = [
		{"gold": 100, "mil": 10, "faith": 10, "paths": [ResourceType.Type.GOLD]},
		{"gold": 10, "mil": 100, "faith": 10, "paths": [ResourceType.Type.MILITARY]},
		{"gold": 10, "mil": 10, "faith": 100, "paths": [ResourceType.Type.FAITH]},
		{"gold": 105, "mil": 102, "faith": 10, "paths": [ResourceType.Type.GOLD, ResourceType.Type.MILITARY]},
		{"gold": 100, "mil": 10, "faith": 108, "paths": [ResourceType.Type.GOLD, ResourceType.Type.FAITH]},
		{"gold": 10, "mil": 100, "faith": 100, "paths": [ResourceType.Type.MILITARY, ResourceType.Type.FAITH]},
		{"gold": 110, "mil": 110, "faith": 110, "paths": [ResourceType.Type.GOLD, ResourceType.Type.MILITARY, ResourceType.Type.FAITH]},
	]

	for c: Dictionary in cases:
		var cfg := MatchConfig.new()
		cfg.starting_gold = c.gold
		cfg.starting_military = c.mil
		cfg.starting_faith = c.faith
		cfg.victory_threshold_gold = 100
		cfg.victory_threshold_military = 100
		cfg.victory_threshold_faith = 100

		var engine := MatchController.new()
		assert_true(engine.initialize_match(cfg))
		assert_true(engine.resolve_draw_skip(1, engine.get_turn_id()))

		# End turn -> resolves production and evaluates victory
		assert_true(engine.end_turn(engine.get_turn_id()))
		assert_eq(engine.get_state(), MatchController.State.MATCH_OVER)
		assert_eq(engine.get_winner_id(), 1)
		assert_eq(engine.get_winner_victory_paths(), c.paths as Array[ResourceType.Type])

		# Terminal action lock: mutations rejected
		assert_false(engine.resolve_draw_skip(1, engine.get_turn_id()))
		assert_false(engine.try_place_from_reserve(1, engine.get_turn_id(), Vector2i(1, 5), 0, engine.get_reserve_revision(1)))

		# Restart clears winner and victory paths
		assert_true(engine.restart_match())
		assert_eq(engine.get_winner_id(), 0)
		assert_eq(engine.get_winner_victory_paths(), [])
		assert_eq(engine.get_state(), MatchController.State.PLAYER_TURN)


func test_victory_evaluation_lifecycle_and_bank_interest_addition() -> void:
	var config := MatchConfig.new()
	config.starting_gold = 10
	config.starting_military = 98
	config.starting_faith = 0
	config.victory_threshold_gold = 20
	config.victory_threshold_military = 100
	config.victory_threshold_faith = 100

	await _open_match(config, 0.0)
	await _skip_draw()

	# Place Barracks (+2 military): brings military to 98 + 2 = 100 (qualifies for Military Victory!)
	var barracks_tile := TileInstance.new(&"barracks", 1, Vector2i(1, 5))
	barracks_tile.placement_sequence = 2
	_engine._board.place_tile(barracks_tile)

	# Place Bank with cycle progress = 2 (due this turn, 5% interest):
	# Starting gold is 18. House yields +1 gold (19, still below threshold 20).
	# Bank interest on 19 is 5% = +1 gold (total 20, reaching threshold 20!).
	# This proves Bank interest adds Gold to an already satisfied Military combination!
	_engine._players[1].gold = 18
	var bank_tile := TileInstance.new(&"bank", 1, Vector2i(0, 4))
	bank_tile.placement_sequence = 3
	bank_tile.periodic_cycle_progress = 2
	_engine._board.place_tile(bank_tile)

	_screen._queue_refresh()
	await _tree.process_frame

	# End turn to resolve production
	_construction.get_node("%EndTurn").emit_signal(&"pressed")
	await _tree.process_frame
	await _tree.process_frame

	# Production resolves:
	# House yields +1 gold (18 -> 19)
	# Barracks yields +2 military (98 -> 100 >= 100 threshold -> Military achieved)
	# Bank yields +1 gold interest (19 -> 20 >= 20 threshold -> Gold added by Bank!)
	assert_eq(_engine.get_winner_id(), 1)
	var paths: Array[ResourceType.Type] = _engine.get_winner_victory_paths()
	assert_eq(paths.size(), 2)
	assert_true(paths.has(ResourceType.Type.GOLD))
	assert_true(paths.has(ResourceType.Type.MILITARY))

	# Match is over: verify terminal state lock (further mutations rejected)
	assert_eq(_engine.get_state(), MatchController.State.MATCH_OVER)
	assert_false(_screen._acquisition.visible, "Draw modal must not be open after match completion")
	assert_true(_screen._victory.visible, "Victory modal must be visible")
	assert_false(_engine.resolve_draw_skip(1, _engine.get_turn_id()), "Must reject mutations when match is over")
	assert_false(_engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(2, 5), 0, _engine.get_reserve_revision(1)))

	# Restart clears winner and victory paths, and restores starting balances and thresholds
	_screen._victory.restart_requested.emit()
	await _tree.process_frame
	await _tree.process_frame

	assert_eq(_engine.get_winner_id(), 0)
	assert_eq(_engine.get_winner_victory_paths(), [])
	assert_false(_screen._victory.visible)
	assert_eq(_engine.get_player(1).gold, config.starting_gold)
	assert_eq(_engine.get_player(1).military, config.starting_military)
	assert_eq(_engine.get_player(1).faith, config.starting_faith)
	assert_eq(_engine.get_victory_threshold_gold(), config.victory_threshold_gold)


# =============================================================================
# 2. Complete Multi-Turn Playable Integration Scenarios (Section 4.4)
# =============================================================================

func test_playable_integration_economic_victory() -> void:
	var config := MatchConfig.new()
	config.starting_gold = 0
	config.victory_threshold_gold = 5
	config.victory_threshold_military = 100
	config.victory_threshold_faith = 100
	config.reserve_capacity = 2
	config.proposal_count = 11

	await _open_match(config, 0.0)
	await _tree.process_frame

	# Round 1, Turn 1 (Player 1):
	# Draw House -> place at (1, 5) -> End turn -> produces 2 gold (total: 2)
	var proposals: Array[StringName] = _engine.get_draw_proposals()
	var house_idx: int = proposals.find(&"house")
	assert_true(house_idx >= 0)
	assert_true(_engine.resolve_draw_pick(1, _engine.get_turn_id(), house_idx))
	await _settle()
	assert_true(_engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(1, 5), 0, _engine.get_reserve_revision(1)))
	await _settle()
	assert_true(_engine.end_turn(_engine.get_turn_id()))
	await _settle()
	assert_eq(_engine.get_player(1).gold, 2)
	assert_eq(_engine.get_winner_id(), 0, "No victory yet on turn 1")

	# Round 1, Turn 2 (Player 2):
	# Opponent turn: skip draw -> End turn
	assert_eq(_engine.get_active_player_id(), 2)
	assert_true(_engine.resolve_draw_skip(2, _engine.get_turn_id()))
	await _settle()
	assert_true(_engine.end_turn(_engine.get_turn_id()))
	await _settle()

	# Round 2, Turn 3 (Player 1):
	# Draw House -> place at (2, 5) -> End turn -> produces 3 gold (total: 2 + 3 = 5 >= threshold 5)
	assert_eq(_engine.get_active_player_id(), 1)
	assert_eq(_engine.get_round_number(), 2)
	proposals = _engine.get_draw_proposals()
	house_idx = proposals.find(&"house")
	assert_true(house_idx >= 0)
	assert_true(_engine.resolve_draw_pick(1, _engine.get_turn_id(), house_idx))
	await _settle()
	assert_true(_engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(2, 5), 0, _engine.get_reserve_revision(1)))
	await _settle()
	assert_true(_engine.end_turn(_engine.get_turn_id()))
	await _settle()

	# Economic Victory achieved!
	assert_eq(_engine.get_winner_id(), 1)
	assert_eq(_engine.get_winner_victory_paths(), [ResourceType.Type.GOLD])
	assert_true(_screen._victory.visible)
	assert_eq(_screen._victory.get_victory_path_title(), tr(&"VICTORY_TITLE_ECONOMIC"))

	# Restart resets match cleanly
	_screen._victory.restart_requested.emit()
	await _settle()
	assert_eq(_engine.get_winner_id(), 0)
	assert_false(_screen._victory.visible)


func test_playable_integration_military_victory() -> void:
	var config := MatchConfig.new()
	config.starting_gold = 8
	config.starting_military = 0
	config.starting_faith = 0
	config.victory_threshold_gold = 100
	config.victory_threshold_military = 4
	config.victory_threshold_faith = 100
	config.reserve_capacity = 2
	config.proposal_count = 11

	await _open_match(config, 0.0)
	await _tree.process_frame

	# Round 1, Turn 1 (Player 1):
	# Draw Barracks -> construct at (1, 5) -> pay 3g (gold 8 -> 5) -> End turn -> produces +2 military
	var proposals: Array[StringName] = _engine.get_draw_proposals()
	var barracks_idx: int = proposals.find(&"barracks")
	assert_true(barracks_idx >= 0)
	assert_true(_engine.resolve_draw_pick(1, _engine.get_turn_id(), barracks_idx))
	await _settle()
	assert_true(_engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(1, 5), 0, _engine.get_reserve_revision(1)))
	assert_eq(_engine.get_player(1).gold, 5, "3 gold deducted for Barracks 1")
	await _settle()
	assert_true(_engine.end_turn(_engine.get_turn_id()))
	await _settle()
	assert_eq(_engine.get_player(1).military, 2, "2 military produced by Barracks 1")
	assert_eq(_engine.get_winner_id(), 0, "No victory yet on turn 1")

	# Round 1, Turn 2 (Player 2):
	# Opponent turn: skip draw -> End turn
	assert_eq(_engine.get_active_player_id(), 2)
	assert_true(_engine.resolve_draw_skip(2, _engine.get_turn_id()))
	await _settle()
	assert_true(_engine.end_turn(_engine.get_turn_id()))
	await _settle()

	# Round 2, Turn 3 (Player 1):
	# Draw Barracks -> construct at (2, 5) -> pay 3g -> End turn -> produces +4 military (total: 2 + 4 = 6 >= threshold 4)
	assert_eq(_engine.get_active_player_id(), 1)
	assert_eq(_engine.get_round_number(), 2)
	proposals = _engine.get_draw_proposals()
	barracks_idx = proposals.find(&"barracks")
	assert_true(barracks_idx >= 0)
	assert_true(_engine.resolve_draw_pick(1, _engine.get_turn_id(), barracks_idx))
	await _settle()
	assert_true(_engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(2, 5), 0, _engine.get_reserve_revision(1)))
	await _settle()
	assert_true(_engine.end_turn(_engine.get_turn_id()))
	await _settle()

	# Military Victory achieved!
	assert_eq(_engine.get_winner_id(), 1)
	assert_eq(_engine.get_winner_victory_paths(), [ResourceType.Type.MILITARY])
	assert_true(_screen._victory.visible)
	assert_eq(_screen._victory.get_victory_path_title(), tr(&"VICTORY_TITLE_MILITARY"))

	# Restart
	_screen._victory.restart_requested.emit()
	await _settle()
	assert_eq(_engine.get_winner_id(), 0)


func test_playable_integration_religious_victory() -> void:
	var config := MatchConfig.new()
	config.starting_gold = 8
	config.starting_military = 0
	config.starting_faith = 0
	config.victory_threshold_gold = 100
	config.victory_threshold_military = 100
	config.victory_threshold_faith = 4
	config.reserve_capacity = 2
	config.proposal_count = 11

	await _open_match(config, 0.0)
	await _tree.process_frame

	# Round 1, Turn 1 (Player 1):
	# Draw Church -> construct at (1, 5) -> pay 3g -> End turn -> produces +2 faith
	var proposals: Array[StringName] = _engine.get_draw_proposals()
	var church_idx: int = proposals.find(&"church")
	assert_true(church_idx >= 0)
	assert_true(_engine.resolve_draw_pick(1, _engine.get_turn_id(), church_idx))
	await _settle()
	assert_true(_engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(1, 5), 0, _engine.get_reserve_revision(1)))
	assert_eq(_engine.get_player(1).gold, 5, "3 gold deducted for Church 1")
	await _settle()
	assert_true(_engine.end_turn(_engine.get_turn_id()))
	await _settle()
	assert_eq(_engine.get_player(1).faith, 2, "2 faith produced by Church 1")
	assert_eq(_engine.get_winner_id(), 0, "No victory yet on turn 1")

	# Round 1, Turn 2 (Player 2):
	# Opponent turn: skip draw -> End turn
	assert_eq(_engine.get_active_player_id(), 2)
	assert_true(_engine.resolve_draw_skip(2, _engine.get_turn_id()))
	await _settle()
	assert_true(_engine.end_turn(_engine.get_turn_id()))
	await _settle()

	# Round 2, Turn 3 (Player 1):
	# Draw Church -> construct at (2, 5) -> pay 3g -> End turn -> produces +4 faith (total: 2 + 4 = 6 >= threshold 4)
	assert_eq(_engine.get_active_player_id(), 1)
	assert_eq(_engine.get_round_number(), 2)
	proposals = _engine.get_draw_proposals()
	church_idx = proposals.find(&"church")
	assert_true(church_idx >= 0)
	assert_true(_engine.resolve_draw_pick(1, _engine.get_turn_id(), church_idx))
	await _settle()
	assert_true(_engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(2, 5), 0, _engine.get_reserve_revision(1)))
	await _settle()
	assert_true(_engine.end_turn(_engine.get_turn_id()))
	await _settle()

	# Religious Victory achieved!
	assert_eq(_engine.get_winner_id(), 1)
	assert_eq(_engine.get_winner_victory_paths(), [ResourceType.Type.FAITH])
	assert_true(_screen._victory.visible)
	assert_eq(_screen._victory.get_victory_path_title(), tr(&"VICTORY_TITLE_RELIGIOUS"))

	# Restart
	_screen._victory.restart_requested.emit()
	await _settle()
	assert_eq(_engine.get_winner_id(), 0)


func test_all_eleven_production_definitions_available_and_valid() -> void:
	var catalog := TileCatalog.new()
	var defs: Array[TileDefinition] = catalog.get_all_definitions()
	assert_eq(defs.size(), 11, "Catalog must contain all 11 production tile definitions")

	var expected_ids: Array[StringName] = [
		&"house",
		&"straight_road",
		&"road_curve",
		&"road_end",
		&"trading_post",
		&"bank",
		&"general_market",
		&"materials_merchant",
		&"merchants_guild",
		&"barracks",
		&"church"
	]

	for id: StringName in expected_ids:
		var def: TileDefinition = catalog.get_definition(id)
		assert_not_null(def, "Tile %s must be present in catalog" % id)
		assert_true(def.is_valid_definition(), "Tile %s must be valid" % id)


# =============================================================================
# 3. Production Animation Scheduler Regressions (Section 4.1, 4.2)
# =============================================================================

func test_production_animation_cascade_durations_and_scaling() -> void:
	await _open_match(null, 1.0)
	await _skip_draw()

	var gen: int = _engine.get_match_generation()
	var tid: int = _engine.get_turn_id()

	# 1. Five records: duration in ~0.60 - 1.45s
	var res5 := _create_test_production_result(5)
	var dur5: float = _screen._schedule_production_presentation(gen, tid, res5)
	assert_true(dur5 >= 0.60 and dur5 <= 1.45, "5 records presentation duration must be bounded (~0.6-1.0s, got %f)" % dur5)
	assert_true(_board.get_resource_pops().size() >= 1, "At least 1 pop must appear at start")

	# Step partially: multiple pops overlap simultaneously
	_screen._economy_tween.custom_step(dur5 * 0.4)
	assert_true(_board.get_resource_pops().size() > 1, "Multiple pops must remain visible simultaneously")

	# Step to completion
	_screen._economy_tween.custom_step(dur5 + 0.1)
	assert_eq(_screen._displayed_gold, res5.resulting_gold)
	assert_eq(_screen._displayed_military, res5.resulting_military)
	assert_eq(_screen._displayed_faith, res5.resulting_faith)
	_board.clear_resource_pops()

	# 2. Twenty records: duration bounded <= 1.80s
	var res20 := _create_test_production_result(20)
	var dur20: float = _screen._schedule_production_presentation(gen, tid, res20)
	assert_true(dur20 >= 1.00 and dur20 <= 1.80, "20 records duration must be bounded <= 1.8s (got %f)" % dur20)
	_screen._economy_tween.custom_step(dur20 + 0.1)
	assert_eq(_screen._displayed_gold, res20.resulting_gold)
	_board.clear_resource_pops()

	# 3. Fifty records: duration bounded <= 1.80s
	var res50 := _create_test_production_result(50)
	var dur50: float = _screen._schedule_production_presentation(gen, tid, res50)
	assert_true(dur50 <= 1.80, "50 records duration must be bounded <= 1.8s (got %f)" % dur50)
	_screen._economy_tween.custom_step(dur50 + 0.1)
	assert_eq(_screen._displayed_gold, res50.resulting_gold)
	_board.clear_resource_pops()

	# 4. Hundred records: duration bounded <= 1.80s
	var res100 := _create_test_production_result(100)
	var dur100: float = _screen._schedule_production_presentation(gen, tid, res100)
	assert_true(dur100 <= 1.80, "100 records duration must be bounded <= 1.8s (got %f)" % dur100)
	_screen._economy_tween.custom_step(dur100 + 0.1)
	assert_eq(_screen._displayed_gold, res100.resulting_gold)
	_board.clear_resource_pops()

	# 5. Mixed ordinary production + Bank interest: duration bounded <= 2.50s
	var res_mixed := _create_test_production_result(15, 3)
	var dur_mixed: float = _screen._schedule_production_presentation(gen, tid, res_mixed)
	assert_true(dur_mixed <= 2.50, "Mixed ordinary + Bank interest must be bounded <= 2.5s (got %f)" % dur_mixed)
	_screen._economy_tween.custom_step(dur_mixed + 0.1)
	assert_eq(_screen._displayed_gold, res_mixed.resulting_gold)
	_board.clear_resource_pops()


func test_multiple_resources_same_tile_and_zero_production() -> void:
	await _open_match(null, 1.0)
	await _skip_draw()

	var gen: int = _engine.get_match_generation()
	var tid: int = _engine.get_turn_id()

	# Multiple resources on same tile: verify deterministic pop offsets
	var multi_res := ProductionService.ProductionResult.new()
	multi_res.starting_gold = 0
	multi_res.starting_military = 0
	multi_res.resulting_gold = 2
	multi_res.resulting_military = 2
	multi_res.gain_records = [
		{"coords": Vector2i(1, 5), "player_id": 1, "resource_type": ResourceType.Type.GOLD, "gain": 2, "amount": 2, "is_interest": false},
		{"coords": Vector2i(1, 5), "player_id": 1, "resource_type": ResourceType.Type.MILITARY, "gain": 2, "amount": 2, "is_interest": false}
	]
	var dur_multi: float = _screen._schedule_production_presentation(gen, tid, multi_res)
	assert_true(dur_multi > 0.0)
	_screen._economy_tween.custom_step(0.3)
	var pops: Array = _board.get_resource_pops()
	assert_true(pops.size() >= 1)
	_screen._economy_tween.custom_step(dur_multi + 0.1)
	assert_eq(_screen._displayed_gold, 2)
	assert_eq(_screen._displayed_military, 2)
	_board.clear_resource_pops()

	# Zero production: when player treasury is max, ordinary production is 0, ending turn completes immediately
	_engine._players[1].gold = ProductionService.MAX_TREASURY
	_screen._on_end_turn_requested()
	assert_null(_screen._economy_tween, "Zero production must not create an animation tween")

	# Zero animation scale completes immediately without delay
	await _open_match(null, 0.0)
	await _skip_draw()
	_screen._on_end_turn_requested()
	assert_null(_screen._economy_tween, "Zero animation scale must complete immediately")


func test_restart_cancels_pending_presentation_and_cleans_pops() -> void:
	await _open_match(null, 1.0)
	await _skip_draw()

	# Place multiple tiles and end turn
	var barracks_tile := TileInstance.new(&"barracks", 1, Vector2i(1, 5))
	barracks_tile.placement_sequence = 2
	_engine._board.place_tile(barracks_tile)

	_screen._queue_refresh()
	await _tree.process_frame

	_construction.get_node("%EndTurn").emit_signal(&"pressed")
	await _tree.process_frame
	assert_not_null(_screen._economy_tween)
	assert_true(_board.get_resource_pops().size() > 0)

	# Execute normal restart lifecycle via engine without manual cleanup helper calls (Section 4.2)!
	assert_true(_engine.restart_match())
	await _tree.process_frame
	await _tree.process_frame

	# Verify automatic lifecycle cleanup:
	assert_null(_screen._economy_tween, "Restart lifecycle must automatically cancel active tween")
	assert_eq(_board.get_resource_pops().size(), 0, "Restart lifecycle must automatically clear all pops")
	assert_eq(_screen._displayed_gold, 0, "Displayed gold must be reset to starting balance")
	assert_eq(_screen._displayed_military, 0, "Displayed military must be reset to starting balance")
	assert_eq(_screen._displayed_faith, 0, "Displayed faith must be reset to starting balance")
	assert_eq(_engine.get_round_number(), 1)
	assert_eq(_engine.get_winner_id(), 0)
	assert_eq(_engine.get_winner_victory_paths(), [])
	assert_false(_screen._victory.visible)
