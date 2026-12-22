extends "res://tests/test_case.gd"

## Test suite for I06-P04 / I06-P05 Resource Presentation, Multi-Resource HUD, and Feedback.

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
	assert_eq(info._cost_amounts.get_displayed_resource_types(), [ResourceType.Type.GOLD])
	assert_eq(info._cost_amounts.get_amount(ResourceType.Type.GOLD), 3)
	assert_false(info._cost_amounts.is_resource_insufficient(ResourceType.Type.GOLD))
	assert_eq(info._production.text, "Production : +2 puissance militaire / tour" if TranslationServer.get_locale().begins_with("fr") else "Production: +2 military power / turn")
	assert_eq(info._production_amounts.get_displayed_resource_types(), [ResourceType.Type.MILITARY])
	assert_eq(info._production_amounts.get_amount(ResourceType.Type.MILITARY), 2)

	# Church: cost 3 gold, prod +2 faith
	info.show_tile(church, 0, false, 5, 0, 0)
	assert_eq(info._production.text, "Production : +2 foi / tour" if TranslationServer.get_locale().begins_with("fr") else "Production: +2 faith / turn")
	assert_eq(info._production_amounts.get_displayed_resource_types(), [ResourceType.Type.FAITH])
	assert_eq(info._production_amounts.get_amount(ResourceType.Type.FAITH), 2)

	# Synthetic mixed tile: cost 5 gold, 3 military, 2 faith; prod 2 gold, 1 faith (zero military)
	var mixed := TileDefinition.new()
	mixed.id = &"synth_info"
	mixed.display_name = "Synth"
	mixed.texture_path = "res://assets/tiles/house.png"
	mixed.placement_cost_gold = 5
	mixed.placement_cost_military = 3
	mixed.placement_cost_faith = 2
	mixed.production_gold = 2
	mixed.production_faith = 1

	# Sufficient resources: cost color is normal, no insufficient entries
	info.show_tile(mixed, 0, false, 5, 3, 2)
	assert_eq(info._cost.modulate, Color("#d9cbaa"))
	assert_eq(info._cost_amounts.get_displayed_resource_types(), [ResourceType.Type.GOLD, ResourceType.Type.MILITARY, ResourceType.Type.FAITH])
	assert_eq(info._cost_amounts.get_amount(ResourceType.Type.GOLD), 5)
	assert_eq(info._cost_amounts.get_amount(ResourceType.Type.MILITARY), 3)
	assert_eq(info._cost_amounts.get_amount(ResourceType.Type.FAITH), 2)
	assert_false(info._cost_amounts.has_insufficient_resources())

	# Zero-entry omission in production amounts: only GOLD and FAITH present, MILITARY omitted
	assert_eq(info._production_amounts.get_displayed_resource_types(), [ResourceType.Type.GOLD, ResourceType.Type.FAITH])
	assert_eq(info._production_amounts.get_amount(ResourceType.Type.GOLD), 2)
	assert_eq(info._production_amounts.get_amount(ResourceType.Type.FAITH), 1)

	# Missing military only (has 5 gold, 1 military, 2 faith):
	# Only military is flagged as insufficient in red! Gold and Faith are sufficient!
	info.show_tile(mixed, 0, false, 5, 1, 2)
	assert_eq(info._cost.modulate, Color("#ff847e"))
	assert_true(info._cost_amounts.has_insufficient_resources())
	assert_false(info._cost_amounts.is_resource_insufficient(ResourceType.Type.GOLD))
	assert_true(info._cost_amounts.is_resource_insufficient(ResourceType.Type.MILITARY))
	assert_false(info._cost_amounts.is_resource_insufficient(ResourceType.Type.FAITH))

	# Verify French and English translation catalog keys exist and work
	var old_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	info.show_tile(mixed, 0, false, 5, 3, 2)
	assert_eq(info._cost.text, "Construction:")
	assert_eq(info._production.text, "Production:")

	TranslationServer.set_locale("fr")
	info.show_tile(mixed, 0, false, 5, 3, 2)
	assert_eq(info._cost.text, "Construction :")
	assert_eq(info._production.text, "Production :")
	TranslationServer.set_locale(old_locale)

	info.queue_free()


func test_construction_panel_multi_resource_affordability_diagnostics() -> void:
	await _skip_draw()

	_engine._players[1].gold = 1
	_engine._players[1].military = 0
	_engine._players[1].faith = 0
	_engine._players[1].reserve = [&"bank"]
	_screen._refresh()
	await _tree.process_frame

	# Select slot 0 (Bank costs 8 gold, player has 1 gold)
	_construction.select_slot(0)
	await _tree.process_frame

	assert_true(_construction._feedback.text.contains("7"), "Feedback must report 7 missing gold for Bank")
	assert_false(_board.is_constructing(), "Construction mode must not activate for unaffordable Bank")

	# Multi-resource restriction diagnostic with multiple missing amounts (3 gold, 2 military, 1 faith)
	_construction.set_restriction(ConstructionPanel.PlacementRestriction.INSUFFICIENT_RESOURCES, 3, 2, 1)
	var fb_text: String = _construction._feedback.text
	assert_true(fb_text.contains("3") and fb_text.contains("2") and fb_text.contains("1"),
		"Feedback must explicitly mention all missing amounts (3 gold, 2 military, 1 faith)")
	assert_false(_board.is_constructing(), "Construction mode must NOT activate when unaffordable")

	# Rotation cannot bypass affordability restriction (Section 5, Section 9)
	var rot_result: bool = _screen._on_rotation_requested(1)
	await _tree.process_frame
	assert_false(_board.is_constructing(), "Rotation must not enable construction mode when unaffordable")
	assert_true(_construction._feedback.text.contains("3") and _construction._feedback.text.contains("2"),
		"Affordability restriction must persist through rotation attempts")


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

	# Place House (+1 gold), Barracks (+2 military), Church (+2 faith), and Bank (+5% interest)
	var house_tile := TileInstance.new(&"house", 1, Vector2i(0, 5))
	house_tile.placement_sequence = 1
	_engine._board.place_tile(house_tile)

	var barracks_tile := TileInstance.new(&"barracks", 1, Vector2i(1, 5))
	barracks_tile.placement_sequence = 2
	_engine._board.place_tile(barracks_tile)

	var church_tile := TileInstance.new(&"church", 1, Vector2i(2, 5))
	church_tile.placement_sequence = 3
	_engine._board.place_tile(church_tile)

	var bank_tile := TileInstance.new(&"bank", 1, Vector2i(0, 4))
	bank_tile.placement_sequence = 4
	bank_tile.periodic_cycle_progress = 2 # Due this turn!
	_engine._board.place_tile(bank_tile)

	_screen._queue_refresh()
	await _tree.process_frame

	# End turn to trigger resolution animation cascade
	_construction.get_node("%EndTurn").emit_signal(&"pressed")
	await _tree.process_frame

	assert_not_null(_screen._economy_tween, "Resolution animation must be active")

	# Advance tween partially
	if _screen._economy_tween != null:
		_screen._economy_tween.custom_step(0.1)

	# Intermediate balances progress monotonically
	assert_true(_screen._displayed_gold >= 10, "Gold must not decrease")
	assert_true(_screen._displayed_military >= 0, "Military must not decrease")
	assert_true(_screen._displayed_faith >= 0, "Faith must not decrease")

	# Step tween to completion
	if _screen._economy_tween != null:
		_screen._economy_tween.custom_step(5.0)
	await _tree.process_frame
	await _tree.process_frame

	# Expected:
	# House produces +1 gold (10 -> 11)
	# Bank interest: 5% on 11 gold = round(0.55) = +1 gold (11 -> 12)
	# Barracks produces +2 military (0 -> 2)
	# Church produces +2 faith (0 -> 2)
	assert_eq(_screen._displayed_gold, 12, "Gold must be 10 + 1 (House) + 1 (Bank interest) = 12")
	assert_eq(_screen._displayed_military, 2, "Military must be 2")
	assert_eq(_screen._displayed_faith, 2, "Faith must be 2")


func test_multi_resource_construction_spending_animation() -> void:
	await _open_match(null, 1.0)
	await _skip_draw()

	var p1: PlayerState = _engine._players[1]
	p1.gold = 10
	p1.military = 10
	p1.faith = 10

	# Register synthetic definition requiring 4 gold, 2 military, 1 faith (Section 4.3)
	var def := TileDefinition.new()
	def.id = &"synth_spend"
	def.display_name = "SynthSpend"
	def.texture_path = "res://assets/tiles/house.png"
	def.edge_north = TileDefinition.EDGE_GRASS
	def.edge_east = TileDefinition.EDGE_GRASS
	def.edge_south = TileDefinition.EDGE_GRASS
	def.edge_west = TileDefinition.EDGE_GRASS
	def.placement_cost_gold = 4
	def.placement_cost_military = 2
	def.placement_cost_faith = 1
	_engine._catalog.register_definition(def)

	p1.reserve = [&"synth_spend"]
	_screen._refresh()
	await _tree.process_frame

	# 1. Rejected construction: try to place at (5, 5) without friendly neighbors
	var rejected: bool = _engine.try_place_from_reserve(1, _engine.get_turn_id(), Vector2i(5, 5), 0, _engine.get_reserve_revision(1))
	assert_false(rejected, "Placement without friendly neighbor must be rejected")
	assert_eq(p1.gold, 10, "Gold must not be deducted on rejected placement")
	assert_eq(p1.military, 10, "Military must not be deducted on rejected placement")
	assert_eq(p1.faith, 10, "Faith must not be deducted on rejected placement")
	assert_eq(p1.placement_allowance, 1, "Allowance must remain 1")
	assert_eq(p1.reserve, [&"synth_spend"], "Reserve must remain unchanged")
	assert_null(_engine.get_tile(Vector2i(5, 5)))

	# 2. Genuine successful construction transaction through BoardView (Section 4.3)
	_construction.select_slot(0)
	await _tree.process_frame
	assert_true(_board.is_constructing(), "Board must enter construction mode")

	var cell := Vector2i(1, 5)
	assert_true(_board.confirm_placement_at_cell(cell), "Placement at (1, 5) must succeed")
	await _tree.process_frame

	# Verify authoritative state mutations
	assert_eq(p1.gold, 6, "10 - 4 = 6 gold")
	assert_eq(p1.military, 8, "10 - 2 = 8 military")
	assert_eq(p1.faith, 9, "10 - 1 = 9 faith")
	assert_eq(p1.placement_allowance, 0, "Allowance must be consumed")
	assert_eq(p1.reserve.size(), 0, "Slot must be removed from reserve")
	assert_not_null(_engine.get_tile(cell), "Tile must be placed on board")
	assert_eq(_engine.get_tile(cell).owner_id, 1)

	# Verify negative resource pops exist on board
	assert_not_null(_screen._economy_tween, "Spending tween must animate deductions")
	var pops: Array = _board.get_resource_pops()
	assert_true(pops.size() >= 3, "Must show spending pops for Gold, Military, and Faith")

	# Step partially
	_screen._economy_tween.custom_step(0.1)

	# 3. Interrupt with a legitimate merchant purchase (Section 4.3)
	p1.gold = 4
	_screen._on_merchant_purchase_completed(1, cell, &"house", 2)
	await _tree.process_frame

	# Unaffected Military and Faith counters immediately synchronize to authoritative values
	assert_eq(_screen._displayed_military, 8, "Military must synchronize to authoritative value")
	assert_eq(_screen._displayed_faith, 9, "Faith must synchronize to authoritative value")
	assert_eq(_hud.get_tracker(1, ResourceType.Type.MILITARY).current_value, 8)
	assert_eq(_hud.get_tracker(1, ResourceType.Type.FAITH).current_value, 9)

	# Step tween to completion
	if _screen._economy_tween != null:
		_screen._economy_tween.custom_step(2.0)
	await _tree.process_frame

	assert_null(_screen._economy_tween, "Tween must be null after completion")
	assert_eq(_screen._displayed_gold, 4)
	assert_eq(_screen._displayed_military, 8)
	assert_eq(_screen._displayed_faith, 9)
	assert_eq(_hud.get_tracker(1, ResourceType.Type.GOLD).current_value, 4)
	assert_eq(_hud.get_tracker(1, ResourceType.Type.GOLD).get_progress_bar().value, 4.0)

	# Clean up synthetic definition from catalog
	_engine._catalog._definitions.erase(&"synth_spend")


func test_interrupted_spending_animation_synchronizes_all_resources() -> void:
	await _open_match(null, 1.0)
	await _skip_draw()

	var p1: PlayerState = _engine._players[1]
	p1.gold = 10
	p1.military = 10
	p1.faith = 10

	# Start a military spending animation (e.g. 5 military spent, balance becomes 5)
	p1.military = 5
	_board.construction_paid.emit(Vector2i(1, 5), 1, 10, 10, {
		ResourceType.Type.MILITARY: 5,
	})
	await _tree.process_frame
	assert_not_null(_screen._economy_tween)

	# Step partially so military is mid-animation
	_screen._economy_tween.custom_step(0.1)

	# Interrupt with a merchant purchase (which animates Gold)
	p1.gold = 8
	_screen._on_merchant_purchase_completed(1, Vector2i(1, 5), &"house", 2)
	await _tree.process_frame

	# Unaffected Military counter must immediately synchronize to authoritative value (5), NOT remain stale!
	assert_eq(_screen._displayed_military, 5, "Military counter must be synchronized to authoritative value when interrupted")
	assert_eq(_hud.get_tracker(1, ResourceType.Type.MILITARY).current_value, 5)

	# Finish merchant purchase animation
	if _screen._economy_tween != null:
		_screen._economy_tween.custom_step(2.0)
	await _tree.process_frame

	assert_eq(_screen._displayed_gold, 8)
	assert_eq(_screen._displayed_military, 5)
	assert_eq(_screen._displayed_faith, 10)
