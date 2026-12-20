extends "res://tests/test_case.gd"

## Test suite for I06-P04 Resource Presentation, Multi-Resource HUD, and Feedback.

const _MATCH_SCENE := preload("res://src/scenes/match/match.tscn")
const _TILE_INFO_SCENE := preload("res://src/scenes/match/tile_information.tscn")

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


# -----------------------------------------------------------------------------
# 1. Multi-Resource HUD & Independent Thresholds
# -----------------------------------------------------------------------------

func test_hud_six_resource_trackers_and_independent_thresholds() -> void:
	var custom_config := MatchConfig.new()
	custom_config.starting_gold = 10
	custom_config.starting_military = 20
	custom_config.starting_faith = 30
	custom_config.victory_threshold_gold = 50
	custom_config.victory_threshold_military = 60
	custom_config.victory_threshold_faith = 70

	await _open_match(custom_config)

	# Verify six trackers exist (3 for P1, 3 for P2)
	for pid: int in [1, 2]:
		for type: ResourceType.Type in ResourceType.ALL:
			var tracker: ResourceTracker = _hud.get_tracker(pid, type)
			assert_not_null(tracker, "Player %d must have tracker for %s" % [pid, ResourceType.to_string_name(type)])
			assert_eq(tracker.resource_type, type)
			assert_not_null(tracker.get_icon().texture, "Tracker must have an icon texture")

	# Check P1 starting values and thresholds
	var p1_gold_tr := _hud.get_tracker(1, ResourceType.Type.GOLD)
	var p1_mil_tr := _hud.get_tracker(1, ResourceType.Type.MILITARY)
	var p1_faith_tr := _hud.get_tracker(1, ResourceType.Type.FAITH)

	assert_eq(p1_gold_tr.current_value, 10)
	assert_eq(p1_gold_tr.target_threshold, 50)
	assert_eq(p1_mil_tr.current_value, 20)
	assert_eq(p1_mil_tr.target_threshold, 60)
	assert_eq(p1_faith_tr.current_value, 30)
	assert_eq(p1_faith_tr.target_threshold, 70)

	# Progress bar clamping: when value exceeds threshold, bar is clamped to max_value
	p1_mil_tr.set_values(80, 60, 0)
	assert_eq(p1_mil_tr.get_balance_label().text, "80 / 60", "Label must display actual balance")
	assert_eq(p1_mil_tr.get_progress_bar().value, 60.0, "Progress fill must be visually clamped at threshold")


func test_multi_resource_forecast_display_and_progress_extension() -> void:
	await _skip_draw()

	# Inactive Player 2 should not show forecasts
	for type: ResourceType.Type in ResourceType.ALL:
		var p2_tr := _hud.get_tracker(2, type)
		assert_false(p2_tr.get_forecast_progress_bar().visible, "P2 must not show forecast")

	# Active Player 1: starting House yields +1 Gold forecast
	var p1_gold_tr := _hud.get_tracker(1, ResourceType.Type.GOLD)
	var p1_mil_tr := _hud.get_tracker(1, ResourceType.Type.MILITARY)
	var p1_faith_tr := _hud.get_tracker(1, ResourceType.Type.FAITH)

	assert_eq(p1_gold_tr.forecast_gain, 1)
	assert_true(p1_gold_tr.get_forecast_progress_bar().visible)
	assert_eq(p1_mil_tr.forecast_gain, 0)
	assert_false(p1_mil_tr.get_forecast_progress_bar().visible, "Zero gain forecast must be hidden")
	assert_eq(p1_faith_tr.forecast_gain, 0)
	assert_false(p1_faith_tr.get_forecast_progress_bar().visible)

	# Place Barracks (+2 military) -> forecast dynamically reflects +2 military
	var barracks_tile := TileInstance.new(&"barracks", 1, Vector2i(1, 5))
	barracks_tile.placement_sequence = 2
	_engine._board.place_tile(barracks_tile)
	_screen._queue_refresh()
	await _tree.process_frame
	await _tree.process_frame

	assert_eq(p1_mil_tr.forecast_gain, 2)
	assert_true(p1_mil_tr.get_forecast_progress_bar().visible)


# -----------------------------------------------------------------------------
# 2. Tile Information & Affordability Formatting
# -----------------------------------------------------------------------------

func test_tile_information_multi_resource_costs_and_production() -> void:
	var info := _TILE_INFO_SCENE.instantiate() as TileInformation
	_tree.root.add_child(info)
	await _tree.process_frame

	var catalog := TileCatalog.new()
	var barracks := catalog.get_definition(&"barracks")
	var church := catalog.get_definition(&"church")

	# Barracks: cost 3 gold, prod +2 military
	info.show_tile(barracks, 0, false, 5, 0, 0)
	assert_eq(info._cost.text, "Construction : 3 or" if TranslationServer.get_locale().begins_with("fr") else "Construction: 3 gold")
	assert_eq(info._production.text, "Production : +2 puissance militaire / tour" if TranslationServer.get_locale().begins_with("fr") else "Production: +2 military power / turn")

	# Church: cost 3 gold, prod +2 faith
	info.show_tile(church, 0, false, 5, 0, 0)
	assert_eq(info._production.text, "Production : +2 foi / tour" if TranslationServer.get_locale().begins_with("fr") else "Production: +2 faith / turn")

	# Synthetic mixed tile: cost 5 gold, 3 military, 2 faith; prod 2 gold, 1 faith
	var mixed := TileDefinition.new()
	mixed.id = &"synth_info"
	mixed.display_name = "Synth"
	mixed.texture_path = "res://assets/tiles/house.png"
	mixed.placement_cost_gold = 5
	mixed.placement_cost_military = 3
	mixed.placement_cost_faith = 2
	mixed.production_gold = 2
	mixed.production_faith = 1

	# Sufficient resources: cost color is normal
	info.show_tile(mixed, 0, false, 5, 3, 2)
	assert_eq(info._cost.modulate, Color("#d9cbaa"))

	# Missing military (has 5 gold, 1 military, 2 faith): cost color is red (#ff847e)
	info.show_tile(mixed, 0, false, 5, 1, 2)
	assert_eq(info._cost.modulate, Color("#ff847e"), "Cost must highlight red when missing resources")

	info.queue_free()


func test_construction_panel_multi_resource_affordability_diagnostics() -> void:
	await _skip_draw()

	var p1: PlayerState = _engine.get_player(1)
	_engine._players[1].gold = 2 # Barracks costs 3 gold

	# Set up Barracks in reserve slot 0
	_engine._players[1].reserve = [&"barracks"]
	_screen._queue_refresh()
	await _tree.process_frame
	await _tree.process_frame

	_construction.select_slot(0)
	await _settle()

	# Priority 1: Insufficient resources diagnostic with exact missing amount
	assert_true(_construction._feedback.text.contains("1 or") or _construction._feedback.text.contains("1 gold"))
	assert_false(_board.is_constructing(), "Construction mode must NOT activate when unaffordable")


# -----------------------------------------------------------------------------
# 3. Resource-Specific Production Animations & Defect Resolution
# -----------------------------------------------------------------------------

func test_resource_specific_production_animations_do_not_leak_into_gold() -> void:
	await _open_match(null, 1.0)
	await _skip_draw()

	var p1: PlayerState = _engine._players[1]
	p1.gold = 10
	p1.military = 0
	p1.faith = 0

	# Place Barracks (+2 military) at (1, 5)
	var barracks_tile := TileInstance.new(&"barracks", 1, Vector2i(1, 5))
	barracks_tile.placement_sequence = 2
	_engine._board.place_tile(barracks_tile)
	_screen._queue_refresh()
	await _tree.process_frame

	# End turn to trigger resolution animation
	_construction.get_node("%EndTurn").emit_signal(&"pressed")
	await _tree.process_frame

	assert_not_null(_screen._economy_tween, "Resolution animation must be active")

	# Advance tween partially
	if _screen._economy_tween != null:
		_screen._economy_tween.custom_step(0.1)

	# Step tween to completion
	if _screen._economy_tween != null:
		_screen._economy_tween.custom_step(5.0)
	await _tree.process_frame
	await _tree.process_frame

	# In I06-P02, Barracks military gain leaked into displayed gold (+2 gold).
	# Now, Barracks increments ONLY military, while House increments Gold!
	assert_eq(_screen._displayed_gold, 11, "Gold must be 10 + 1 (House only), not 13")
	assert_eq(_screen._displayed_military, 2, "Military must be 2")
	assert_eq(_screen._displayed_faith, 0, "Faith must be 0")


func test_multi_resource_construction_spending_animation() -> void:
	await _open_match(null, 1.0)
	await _skip_draw()

	var p1: PlayerState = _engine._players[1]
	p1.gold = 10
	p1.military = 10
	p1.faith = 10

	# Register synthetic definition requiring 3 gold, 2 military
	var def := TileDefinition.new()
	def.id = &"synth_spend"
	def.display_name = "Synth"
	def.texture_path = "res://assets/tiles/house.png"
	def.placement_cost_gold = 3
	def.placement_cost_military = 2
	_engine._catalog._register_definition(def)

	p1.reserve = [&"synth_spend"]

	# Emit construction_paid with multi-resource deductions
	_board.construction_paid.emit(Vector2i(1, 5), 1, 10, 7, {
		ResourceType.Type.GOLD: 3,
		ResourceType.Type.MILITARY: 2,
	})
	await _tree.process_frame

	assert_not_null(_screen._economy_tween, "Spending tween must animate deductions")

	if _screen._economy_tween != null:
		_screen._economy_tween.custom_step(2.0)
	await _tree.process_frame

	assert_null(_screen._economy_tween, "Tween must clean up after completion")
