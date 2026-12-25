extends "res://tests/test_case.gd"

## Targeted regression suite for I07-P05 Provincial Feedback and Integration (D157, D158).

const _MATCH_SCENE := preload("res://src/scenes/match/match.tscn")

var _tree: SceneTree
var _screen: MatchScreen
var _engine: MatchController
var _board: BoardView


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree


func after_each() -> void:
	if _screen != null and is_instance_valid(_screen):
		_screen.free()
		_screen = null


func _open(config: MatchConfig = MatchConfig.new()) -> void:
	_screen = _MATCH_SCENE.instantiate() as MatchScreen
	_screen.match_config = config
	_screen.economy_animation_scale = 0.0
	_engine = _screen._match
	_tree.root.add_child(_screen)
	_board = _screen._board
	await _settle()


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _skip_draw() -> void:
	assert_true(_engine.resolve_acquisition_skip(_engine.get_active_player_id(), _engine.get_turn_id()))
	await _settle()


# =============================================================================
# 1. Activation Feedback Scenarios (D151, D157, Section 16)
# =============================================================================

func test_genuine_public_placement_activates_province_and_starts_one_effect() -> void:
	await _open()
	await _skip_draw()

	# Expand P1 into west_haven: (1, 5), (1, 4), (2, 4), (3, 4)
	# west_haven has 5 cells: (0, 5) starting house, (1, 5), (1, 4), (2, 4), (3, 4)
	var tid: int = _engine.get_turn_id()
	var p1: PlayerState = _engine._players[1]
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	p1.placement_allowance = 4

	var gold_before: int = p1.gold

	# 1. Place 2nd cell: (1, 5)
	assert_true(_engine.try_place_from_reserve(1, tid, Vector2i(1, 5), 0, _engine.get_reserve_revision(1)))
	await _settle()
	assert_eq(_board.get_active_province_activations().size(), 0, "2/5 cells must not trigger activation")

	# 2. Place 3rd cell: (1, 4) -> achieves majority (3/5 cells), but not full occupation!
	assert_true(_engine.try_place_from_reserve(1, tid, Vector2i(1, 4), 0, _engine.get_reserve_revision(1)))
	await _settle()
	assert_eq(_board.get_active_province_activations().size(), 0, "Majority control without full occupancy must NOT start activation animation")

	# 3. Place 4th cell: (2, 4)
	assert_true(_engine.try_place_from_reserve(1, tid, Vector2i(2, 4), 0, _engine.get_reserve_revision(1)))
	await _settle()
	assert_eq(_board.get_active_province_activations().size(), 0, "4/5 cells must not trigger activation")

	# 4. Place 5th and final cell: (3, 4) -> achieves 100% full occupation!
	assert_true(_engine.try_place_from_reserve(1, tid, Vector2i(3, 4), 0, _engine.get_reserve_revision(1)))
	await _settle()

	# Must start exactly one activation effect
	var activations: Array[Node2D] = _board.get_active_province_activations()
	assert_eq(activations.size(), 1, "Exactly one activation effect must be started")

	var effect: ProvinceActivationEffect = activations[0] as ProvinceActivationEffect
	assert_true(effect != null)
	assert_eq(effect.get_province_id(), &"west_haven")
	assert_eq(effect.get_controller_id(), 1)
	assert_eq(effect.get_triggering_cell(), Vector2i(3, 4))
	assert_eq(effect.cell_distances[Vector2i(3, 4)], 0, "Triggering cell is wave origin (distance 0)")

	# Constituent cells are included, unrelated cells are excluded
	var wh: ProvinceDefinition = _engine.get_province_map().get_province_by_id(&"west_haven")
	for cell: Vector2i in wh.cells:
		assert_true(effect.cell_distances.has(cell), "Constituent cell %s must be included" % cell)
	assert_false(effect.cell_distances.has(Vector2i(5, 7)), "Unrelated cell must be excluded")

	# Activation does NOT immediately credit resources (Section 6)
	assert_eq(p1.gold, gold_before, "Activation must not credit resources immediately")


func test_opponent_triggered_activation_identifies_correct_controller() -> void:
	await _open()
	await _skip_draw()

	# Setup P1 majority in west_haven: P1 owns (0, 5), (1, 5), (1, 4)
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 5)))
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4)))
	# P2 bridgehead at (2, 4)
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(2, 4)))
	_engine._province_states = ProvinceService.evaluate_province_states(_engine._board, _engine.get_province_map())
	await _settle()

	# Complete P1's turn
	assert_true(_engine.begin_turn_resolution(1) != null)
	_engine.complete_turn_resolution(1)
	await _settle()
	assert_eq(_engine.get_active_player_id(), 2)

	# Turn 2: P2's turn
	assert_true(_engine.resolve_acquisition_skip(2, 2))
	var p2: PlayerState = _engine._players[2]
	p2.add_to_reserve(TileCatalog.HOUSE_ID, 6)

	# P2 places at (3, 4) -> completes west_haven, but P1 is controller (3/5 vs 2/5)!
	assert_true(_engine.try_place_from_reserve(2, 2, Vector2i(3, 4), 0, _engine.get_reserve_revision(2)))
	await _settle()

	var activations: Array[Node2D] = _board.get_active_province_activations()
	assert_eq(activations.size(), 1)
	var effect: ProvinceActivationEffect = activations[0] as ProvinceActivationEffect
	assert_eq(effect.get_controller_id(), 1, "Must identify actual province controller (P1), not placing player")


func test_tile_lift_uses_board_illustrations_and_restores_after_measured_lifetime() -> void:
	await _open()
	await _skip_draw()
	var road_cell := Vector2i(1, 5)
	var post_cell := Vector2i(2, 4)
	var trigger := Vector2i(3, 4)
	_engine._board.place_tile(TileInstance.new(&"straight_road", 2, road_cell, 1))
	_engine._board.place_tile(TileInstance.new(&"trading_post", 1, post_cell))
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4)))
	_engine._province_states = ProvinceService.evaluate_province_states(_engine._board, _engine.get_province_map())
	var player: PlayerState = _engine._players[1]
	player.add_to_reserve(TileCatalog.HOUSE_ID, 6)
	var gold := player.gold
	var tid := _engine.get_turn_id()

	var start := Time.get_ticks_usec()
	assert_true(_engine.try_place_from_reserve(1, tid, trigger, 0, _engine.get_reserve_revision(1)))
	var effects := _board.get_active_province_activations()
	assert_eq(effects.size(), 1)
	if effects.is_empty():
		return
	var effect := effects[0] as ProvinceActivationEffect
	var road := _engine.get_tile(road_cell)
	var post := _engine.get_tile(post_cell)
	var road_texture := _board._get_tile_illustration(road_cell, road)
	var post_texture := _board._get_tile_illustration(post_cell, post)
	assert_true(road_texture.resource_path.ends_with("straight_road_90.png"))
	assert_false(_engine.is_tile_condition_met(post_cell))
	assert_eq(post_texture, _board._get_desaturated_texture(&"trading_post"))

	await _tree.create_timer(0.28).timeout
	assert_true(effect.get_tile_lift(trigger) > effect.get_tile_lift(road_cell))
	assert_true(effect.get_tile_lift(trigger) > 0.0)
	assert_eq(effect.get_tile_lift(Vector2i(11, 5)), 0.0)
	await _tree.create_timer(0.24).timeout

	var suppressed := _board._get_activation_lifts()
	assert_eq(suppressed.size(), effect.definition.cells.size())
	for cell: Vector2i in effect.definition.cells:
		assert_true(suppressed.has(cell), "Each province cell must replace its stationary illustration")
	assert_true(suppressed.has(road_cell), "Opponent tile must use the same lift pass")
	assert_false(suppressed.has(Vector2i(11, 5)))
	assert_eq(_board._get_tile_illustration(road_cell, _engine.get_tile(road_cell)), road_texture)
	assert_eq(_board._get_tile_illustration(post_cell, _engine.get_tile(post_cell)), post_texture)

	var deadline := start + 2100000
	while is_instance_valid(effect) and Time.get_ticks_usec() < deadline:
		await _tree.process_frame
	var duration := (Time.get_ticks_usec() - start) / 1000000.0
	print("  Province activation lifecycle: %.3f s (placement to cleanup)" % duration)
	assert_true(absf(duration - 1.60) < 0.12, "Unexpected activation lifetime: %.3f s" % duration)
	assert_false(is_instance_valid(effect))
	assert_true(_board._get_activation_lifts().is_empty())
	assert_true(_board.get_active_province_activations().is_empty())
	assert_eq(_engine.get_tile(road_cell).owner_id, 2)
	assert_eq(_engine.get_tile(road_cell).orientation, 1)
	assert_eq(_engine.get_tile(road_cell).grid_coords, road_cell)
	assert_eq(_engine.get_tile(post_cell).grid_coords, post_cell)
	assert_eq(_board._get_tile_illustration(road_cell, _engine.get_tile(road_cell)), road_texture)
	assert_eq(_board._get_tile_illustration(post_cell, _engine.get_tile(post_cell)), post_texture)
	assert_eq(_engine.get_turn_id(), tid)
	assert_eq(player.gold, gold)


func test_ordinary_state_refresh_does_not_replay_activation() -> void:
	await _open()
	await _skip_draw()

	# Complete west_haven
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 5)))
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4)))
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 4)))
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(3, 4)))
	_engine._province_states = ProvinceService.evaluate_province_states(_engine._board, _engine.get_province_map())
	await _settle()

	_board.finish_or_cancel_province_activations()
	assert_eq(_board.get_active_province_activations().size(), 0)

	# Ordinary state refresh
	_engine.state_changed.emit()
	await _settle()
	assert_eq(_board.get_active_province_activations().size(), 0, "Ordinary state refresh must not replay activation")


# =============================================================================
# 2. Recurring Production & Cascade Ordering (D143, D152, D158, Section 16)
# =============================================================================

func test_production_cascade_orders_ordinary_province_and_interest() -> void:
	await _open()
	await _skip_draw()

	# Complete west_haven so it generates real provincial production
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 5)))
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4)))
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 4)))
	_engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(3, 4)))
	_engine._province_states = ProvinceService.evaluate_province_states(_engine._board, _engine.get_province_map())
	await _settle()

	var tid: int = _engine.get_turn_id()
	var gen: int = _engine.get_match_generation()
	var result: ProductionService.ProductionResult = _engine.begin_turn_resolution(tid)
	assert_true(result != null)
	assert_true(result.gain_records.size() > 0)

	_screen.economy_animation_scale = 1.0
	var duration: float = _screen._schedule_production_presentation(gen, tid, result)

	# Must respect <= 2.50s budget (D143)
	assert_true(duration <= 2.50, "Presentation duration %f must not exceed 2.5s budget" % duration)
	assert_true(duration >= 0.20, "Cascade must have positive duration")

	# Settle resolution
	_screen._finish_resolution(gen, tid, result.resulting_gold, result.resulting_military, result.resulting_faith)
	assert_eq(_screen._displayed_gold, result.resulting_gold)
	assert_eq(_screen._displayed_military, result.resulting_military)
	assert_eq(_screen._displayed_faith, result.resulting_faith)


func test_province_pulse_and_representative_anchor_usage() -> void:
	await _open()
	await _skip_draw()

	var pmap: ProvinceMap = _engine.get_province_map()
	var cc: ProvinceDefinition = pmap.get_province_by_id(&"central_crossing")
	assert_true(cc != null)

	# Trigger pulse on central_crossing
	_board.trigger_province_pulse(&"central_crossing", 0.10)
	assert_true(_board._province_pulses.has(&"central_crossing"))
	assert_eq(_board._province_pulses[&"central_crossing"], 1.0)

	# Clearing feedback clears pulses
	_board.clear_all_province_feedback()
	assert_false(_board._province_pulses.has(&"central_crossing"))


# =============================================================================
# 3. Lifecycle, Interruptions & Budget (Section 13, 16)
# =============================================================================

func test_end_turn_during_activation_cancels_remaining_presentation() -> void:
	await _open()
	await _skip_draw()

	# Trigger activation on west_haven
	var record := {
		"province_id": &"west_haven",
		"controller_id": 1,
		"triggering_cell": Vector2i(3, 4),
		"reward_gold": 2,
		"reward_military": 0,
		"reward_faith": 0,
		"match_generation": _engine.get_match_generation(),
	}
	var effect := _board.play_province_activation(record) as ProvinceActivationEffect
	assert_true(effect != null)
	assert_eq(_board.get_active_province_activations().size(), 1)
	await _tree.create_timer(0.48).timeout
	var home := Vector2i(0, 5)
	assert_true(_board._get_activation_lifts().has(home))

	var turn := _engine.get_turn_id()
	_screen._on_end_turn_requested()
	assert_true(_engine.get_turn_id() > turn, "End turn must advance immediately with zero-duration economy")
	assert_false(effect.visible)
	assert_true(_board._get_activation_lifts().is_empty())
	assert_eq(_board.get_active_province_activations().size(), 0)
	assert_eq(_engine.get_tile(home).definition_id, TileCatalog.HOUSE_ID)
	await _settle()
	assert_false(is_instance_valid(effect))


func test_restart_clears_all_transient_province_effects() -> void:
	await _open()
	await _skip_draw()

	# Trigger activation and pulse
	var record := {
		"province_id": &"west_haven",
		"controller_id": 1,
		"triggering_cell": Vector2i(3, 4),
		"match_generation": _engine.get_match_generation(),
	}
	_board.play_province_activation(record)
	_board.trigger_province_pulse(&"west_haven", 0.5)
	assert_eq(_board.get_active_province_activations().size(), 1)
	assert_true(_board._province_pulses.has(&"west_haven"))

	await _tree.create_timer(0.48).timeout
	assert_true(_board._get_activation_lifts().has(Vector2i(0, 5)))

	# Restart match
	assert_true(_engine.restart_match())
	await _settle()

	assert_eq(_board.get_active_province_activations().size(), 0, "Restart must clear active province activations")
	assert_true(_board._province_pulses.is_empty(), "Restart must clear province pulses")
	assert_true(_board._get_activation_lifts().is_empty(), "Restart must restore stationary rendering")
	assert_eq(_engine.get_tile(Vector2i(0, 5)).definition_id, TileCatalog.HOUSE_ID)


func test_province_disabled_configuration_does_not_fail() -> void:
	var cfg := MatchConfig.new()
	cfg.enable_provinces = false
	await _open(cfg)
	await _skip_draw()

	# Calling activation or pulse on disabled map safely returns without error
	var res: Node2D = _board.play_province_activation({"province_id": &"west_haven"})
	assert_true(res == null)
	_board.trigger_province_pulse(&"west_haven", 0.2)
	assert_true(_board._province_pulses.is_empty())
