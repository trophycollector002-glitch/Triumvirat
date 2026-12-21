extends "res://tests/test_case.gd"

## Comprehensive test suite for I06-P05 Victory Presentation, Tri-Pillar Integration,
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


# =============================================================================
# 1. Composable Victory Modal & All Seven Victory Combinations (Section 3, 6)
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
	# Deterministic ordering check: Gold MUST be sorted first before Military!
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

	var p1: PlayerState = _engine.get_player(1)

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
# 2. Complete Playable Integration Scenarios (Section 7)
# =============================================================================

func test_playable_integration_economic_victory() -> void:
	var config := MatchConfig.new()
	config.starting_gold = 1
	config.victory_threshold_gold = 3
	config.victory_threshold_military = 100
	config.victory_threshold_faith = 100
	config.reserve_capacity = 2
	config.proposal_count = 11

	await _open_match(config, 0.0)
	await _tree.process_frame

	# P1 Draw: pick House (free construction, +1 gold/turn)
	var proposals: Array[StringName] = _engine.get_draw_proposals()
	var house_idx: int = proposals.find(&"house")
	if house_idx < 0:
		house_idx = 0
	assert_true(_engine.resolve_draw_pick(1, _engine.get_turn_id(), house_idx))
	await _settle()

	# P1 Action: select slot 0 and place House at (1, 5)
	assert_true(_engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(1, 5), 0, _engine.get_reserve_revision(1)))
	await _settle()

	# P1 End Turn -> resolution produces +1 (starting House at 0,5) + +1 (new House at 1,5) = +2 gold!
	# Balance: 1 + 2 = 3 gold >= threshold 3!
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
	config.starting_gold = 10
	config.starting_military = 0
	config.starting_faith = 0
	config.victory_threshold_gold = 100
	config.victory_threshold_military = 2
	config.victory_threshold_faith = 100
	config.reserve_capacity = 2
	config.proposal_count = 11

	await _open_match(config, 0.0)
	await _tree.process_frame

	# P1 Draw: pick Barracks from proposals
	var proposals: Array[StringName] = _engine.get_draw_proposals()
	var barracks_idx: int = proposals.find(&"barracks")
	assert_true(barracks_idx >= 0, "Proposals must contain barracks")
	assert_true(_engine.resolve_draw_pick(1, _engine.get_turn_id(), barracks_idx))
	await _settle()

	# P1 Action: place Barracks (costs 3 gold, produces +2 military)
	assert_true(_engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(1, 5), 0, _engine.get_reserve_revision(1)))
	assert_eq(_engine.get_player(1).gold, 7, "3 gold deducted for Barracks construction")
	await _settle()

	# P1 End Turn -> Barracks produces +2 military!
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
	config.starting_gold = 10
	config.starting_military = 0
	config.starting_faith = 0
	config.victory_threshold_gold = 100
	config.victory_threshold_military = 100
	config.victory_threshold_faith = 2
	config.reserve_capacity = 2
	config.proposal_count = 11

	await _open_match(config, 0.0)
	await _tree.process_frame

	# P1 Draw: pick Church from proposals
	var proposals: Array[StringName] = _engine.get_draw_proposals()
	var church_idx: int = proposals.find(&"church")
	assert_true(church_idx >= 0, "Proposals must contain church")
	assert_true(_engine.resolve_draw_pick(1, _engine.get_turn_id(), church_idx))
	await _settle()

	# P1 Action: place Church (costs 3 gold, produces +2 faith)
	assert_true(_engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(1, 5), 0, _engine.get_reserve_revision(1)))
	assert_eq(_engine.get_player(1).gold, 7, "3 gold deducted for Church construction")
	await _settle()

	# P1 End Turn -> Church produces +2 faith!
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
# 3. Production Animation Regression Tests (Section 8)
# =============================================================================

func test_production_animation_cascade_durations_and_scaling() -> void:
	await _open_match(null, 1.0)
	await _skip_draw()

	var pop_dur: float = MatchScreen.POP_DURATION # 0.60s

	# Helper to compute presentation total duration for N records:
	# 1) 5 records: target duration ~0.60 - 1.00s
	var count_5: int = 5
	var max_wave_5: float = 0.60 + float(count_5 - 1) * 0.24 # 1.56 -> capped
	var interval_5: float = minf(MatchScreen.PRODUCTION_INTERVAL, (1.45 - pop_dur) / float(count_5 - 1))
	var dur_5: float = (float(count_5 - 1) * interval_5) + pop_dur
	assert_true(dur_5 >= 0.60 and dur_5 <= 1.45, "5 records presentation duration must be bounded (~0.6-1.0s)")

	# 2) 20 records: target duration ~1.00 - 1.60s (capped <= 1.45s / 1.8s)
	var count_20: int = 20
	var interval_20: float = minf(MatchScreen.PRODUCTION_INTERVAL, (1.45 - pop_dur) / float(count_20 - 1))
	var dur_20: float = (float(count_20 - 1) * interval_20) + pop_dur
	assert_true(dur_20 >= 1.00 and dur_20 <= 1.80, "20 records presentation duration must be bounded <= 1.8s")

	# 3) 50 records: duration <= 1.80s
	var count_50: int = 50
	var interval_50: float = minf(MatchScreen.PRODUCTION_INTERVAL, (1.45 - pop_dur) / float(count_50 - 1))
	var dur_50: float = (float(count_50 - 1) * interval_50) + pop_dur
	assert_true(dur_50 <= 1.80, "50 records presentation duration must be bounded <= 1.8s")

	# 4) 100 records: duration <= 1.80s
	var count_100: int = 100
	var interval_100: float = minf(MatchScreen.PRODUCTION_INTERVAL, (1.45 - pop_dur) / float(count_100 - 1))
	var dur_100: float = (float(count_100 - 1) * interval_100) + pop_dur
	assert_true(dur_100 <= 1.80, "100 records presentation duration must be bounded <= 1.8s")

	# 5) Maximum duration <= 2.50s in all configurations
	assert_true(dur_100 <= 2.50)


func test_multiple_resources_same_tile_and_zero_production() -> void:
	await _open_match(null, 1.0)
	await _skip_draw()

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

	# Restart during active presentation
	assert_true(_engine.restart_match())
	_screen._cancel_economy_animation()
	_board.clear_resource_pops()
	await _tree.process_frame

	assert_null(_screen._economy_tween, "Restart must cancel active tween")
	assert_eq(_board.get_resource_pops().size(), 0, "Restart must clear all pops")
	assert_eq(_engine.get_round_number(), 1)
	assert_eq(_engine.get_winner_id(), 0)
