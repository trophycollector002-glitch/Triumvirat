extends "res://tests/test_case.gd"

const _SCENE := preload("res://src/scenes/match/match.tscn")

var _tree: SceneTree
var _screen: MatchScreen
var _engine: MatchController
var _board: BoardView
var _viewport: BoardViewport
var _hud: MatchHud
var _panel: ConstructionPanel
var _modal: VictoryModal
var _acquisition: AcquisitionModal


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_screen = _SCENE.instantiate() as MatchScreen
	_screen.economy_animation_scale = 0.0
	_tree.root.add_child(_screen)
	_engine = _screen._match
	_viewport = _screen.get_node("%BoardViewport")
	_board = _viewport.get_board_view()
	_hud = _screen.get_node("%MatchHud")
	_panel = _screen.get_node("%ConstructionPanel")
	_modal = _screen.get_node("%VictoryModal")
	_acquisition = _screen.get_node("%AcquisitionModal")


func after_each() -> void:
	_screen.free()


func test_po_regression_trading_post_affordability_and_explicit_feedback() -> void:
	# Product Owner scenario:
	# Player 2 has 2 gold. Trading Post costs 4 gold.
	# A compatible vertical road exists.
	# Player 2 selects Trading Post from reserve.
	await _tree.process_frame

	# Advance to Player 2
	_click_control(_acquisition.get_node("%Skip"))
	await _tree.process_frame
	_click_control(_panel.get_node("%EndTurn"))
	await _tree.process_frame
	assert_eq(_engine.get_active_player_id(), 2)

	# Configure board: Place a vertical road East of P2 starting House at (10, 5)
	# South of (10, 4) is (10, 5). Road at (10, 5) has North road edge.
	var road_vert := TileInstance.new(&"straight_road", 2, Vector2i(10, 5), 1)
	assert_true(_engine._board.place_tile(road_vert))

	# Player 2 has 2 gold
	var p2: PlayerState = _engine._players[2]
	p2.gold = 2
	p2.clear_reserve()
	p2.add_to_reserve(&"trading_post", 6)
	_screen._refresh()
	await _tree.process_frame

	# Skip draw phase to enter ACTIONS
	_click_control(_acquisition.get_node("%Skip"))
	await _tree.process_frame
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)

	# Player 2 selects Trading Post from reserve slot 0
	var tp_btn: Button = _panel.get_slot_button(0)
	_click_control(tp_btn)
	await _tree.process_frame

	# 1. Trading Post remains selected and inspectable
	assert_eq(_panel.get_selected_slot(), 0)
	assert_eq(_panel.get_building_id(), &"trading_post")
	assert_true(_panel.get_node("%SelectedTileInfo").visible)

	# 2. Construction cost displayed as 4 gold in red (D087, D098, D108)
	var cost_label: Label = _panel.get_node("%SelectedTileInfo/%Cost")
	assert_true(cost_label.visible)
	assert_eq(cost_label.text, tr(&"CARD_CONSTRUCTION"))
	assert_eq(_panel.get_node("%SelectedTileInfo/%CostAmounts").get_amount(ResourceType.Type.GOLD), 4)
	assert_eq(cost_label.modulate, Color("#ff847e"), "Cost must be red when unaffordable")

	# 3. Feedback explicitly states that 2 additional gold is required (D108)
	var feedback: Label = _panel.get_node("%Feedback")
	assert_eq(feedback.text, "Or insuffisant pour construire (il vous manque 2 or).")
	assert_eq(feedback.modulate, Color("#ffb59c"))

	# 4. No ghost preview or placement highlights
	assert_false(_board.is_constructing(), "Must not activate construction mode when unaffordable")
	assert_eq(_board._preview_cell, BoardView.NO_CELL)

	# 5. No misleading placement instruction
	var help: Label = _panel.get_node("%Help")
	assert_eq(help.text, "", "Help must not show normal placement instructions when unaffordable")

	# 6. No mutation of treasury, board or reserve
	assert_eq(p2.gold, 2)
	assert_eq(p2.reserve, [&"trading_post"])
	assert_eq(p2.placement_allowance, 1)
	assert_null(_engine.get_tile(Vector2i(10, 4)))

	# --- Now give Player 2 exactly 4 gold and verify successful placement ---
	p2.gold = 4
	_screen._refresh()
	await _tree.process_frame

	# Select slot 0 again with 4 gold: now affordable!
	_click_control(tp_btn)
	await _tree.process_frame

	assert_true(_board.is_constructing(), "Must activate construction mode when affordable")
	assert_eq(cost_label.modulate, Color("#d9cbaa"), "Cost must be normal muted color when affordable")
	assert_eq(feedback.text, "", "Feedback must be cleared when affordable")
	assert_ne(help.text, "", "Help instructions must be visible when placement is permitted")

	# Confirm placement at (10, 4): South edge of Trading Post touches North edge of road at (10, 5)
	_click_board(Vector2i(10, 4))
	await _tree.process_frame

	assert_not_null(_engine.get_tile(Vector2i(10, 4)), "Trading post must be placed")
	assert_eq(p2.gold, 0, "4 gold deducted atomically (4 - 4 = 0)")
	assert_eq(p2.placement_allowance, 0)
	assert_eq(p2.reserve.size(), 0)
	assert_false(_board.is_constructing())


func test_placement_restrictions_exhausted_allowance_and_rotation_feedback() -> void:
	await _prepare_construction_fixture()
	var player: PlayerState = _engine._players[1]
	player.gold = 10
	player.clear_reserve()
	player.add_to_reserve(&"straight_road", 6)
	_screen._refresh()
	await _tree.process_frame

	# 1. Allowance exhausted feedback (D108 Priority 2)
	player.placement_allowance = 0
	_screen._refresh()
	await _tree.process_frame

	var slot_btn: Button = _panel.get_slot_button(0)
	_click_control(slot_btn)
	await _tree.process_frame

	assert_eq(_panel.get_selected_slot(), 0)
	assert_false(_board.is_constructing())
	assert_eq(_panel.get_node("%Feedback").text, "Quota de placement épuisé.")
	assert_eq(_panel.get_node("%Help").text, "Quota de placement épuisé. Vous pouvez consulter les tuiles de votre réserve.")

	# 2. No compatible cell in selected orientation (D108 Priority 3)
	player.placement_allowance = 1
	# Surround target cell (1, 1) such that orientation 0 mismatches all 4 directions,
	# while orientation 1 matches cleanly (D108 Priority 3)
	_engine._board._tiles.clear()
	assert_true(_engine._board.place_tile(TileInstance.new(&"trading_post", 1, Vector2i(1, 0))))
	assert_true(_engine._board.place_tile(TileInstance.new(&"house", 2, Vector2i(2, 1))))
	assert_true(_engine._board.place_tile(TileInstance.new(&"straight_road", 2, Vector2i(1, 2), 1)))
	assert_true(_engine._board.place_tile(TileInstance.new(&"straight_road", 2, Vector2i(0, 1), 1)))
	_screen._refresh()
	await _tree.process_frame

	# At (1, 1), Straight Road at 0 deg mismatches all 4 occupied neighbors.
	# So in orientation 0 deg, straight_road has NO compatible cell on the board!
	_click_control(slot_btn)
	await _tree.process_frame

	assert_eq(_board.get_selected_orientation(), 0)
	assert_false(_board.has_eligible_cells(), "Straight road at 0 deg has no legal cells next to house")
	assert_eq(_panel.get_node("%Feedback").text, "")
	var info: TileInformation = _panel.get_node("%SelectedTileInfo")
	assert_eq(info.get_illustration_outline_color(), BoardView.PLACEMENT_INVALID)
	assert_ne((_panel.get_node("Sidebar/Card").get_theme_stylebox(&"panel") as StyleBoxFlat).border_color,
		BoardView.PLACEMENT_INVALID)
	assert_eq(_panel.get_node("%Help").text, "")
	# Rotation controls remain visible and functional!
	assert_true(_panel.get_node("%SelectedTileInfo/%RotateClockwise").visible)

	# Rotate to vertical orientation (90° / index 1): matches target cell (1, 1)!
	_press_rotation_key()
	await _tree.process_frame

	assert_eq(_board.get_selected_orientation(), 1)
	assert_true(_board.has_eligible_cells(), "Straight road at 90 deg is compatible with surrounding tiles")
	assert_eq(info.get_illustration_outline_color(), BoardView.PLACEMENT_VALID)
	assert_ne((_panel.get_node("Sidebar/Card").get_theme_stylebox(&"panel") as StyleBoxFlat).border_color,
		BoardView.PLACEMENT_VALID)
	assert_eq(_panel.get_node("%Feedback").text, "", "Feedback cleared when orientation becomes compatible")
	assert_ne(_panel.get_node("%Help").text, "")
	assert_true(_board.is_constructing())


func test_restriction_priority_and_orientation_metadata_in_both_languages() -> void:
	await _prepare_construction_fixture()
	var player: PlayerState = _engine._players[1]
	player.clear_reserve()
	player.add_to_reserve(&"bank", 6)
	player.add_to_reserve(&"straight_road", 6)
	_engine._board._tiles.clear()
	for tile: TileInstance in [
		TileInstance.new(&"trading_post", 1, Vector2i(1, 0)),
		TileInstance.new(&"house", 2, Vector2i(0, 0)),
		TileInstance.new(&"house", 2, Vector2i(2, 0)),
		TileInstance.new(&"house", 2, Vector2i(2, 1)),
		TileInstance.new(&"straight_road", 2, Vector2i(1, 2), 1),
		TileInstance.new(&"straight_road", 2, Vector2i(0, 1), 1),
	]:
		assert_true(_engine._board.place_tile(tile))
	var feedback: Label = _panel.get_node("%Feedback")
	var help: Label = _panel.get_node("%Help")
	var previous_locale: String = TranslationServer.get_locale()
	var expected := {
		"fr": ["Or insuffisant pour construire (il vous manque 7 or).", "Quota de placement épuisé."],
		"en": ["Insufficient gold to construct (need 7 more gold).", "Placement allowance exhausted."],
	}
	var surface: PanelContainer = _panel.get_node("Sidebar/Card")
	for locale: String in expected:
		TranslationServer.set_locale(locale)
		player.gold = 1
		player.placement_allowance = 0
		_screen._refresh()
		_click_control(_panel.get_slot_button(0))
		assert_eq(feedback.text, expected[locale][0])
		assert_eq(help.text, "")
		player.gold = 8
		_screen._refresh()
		assert_eq(feedback.text, expected[locale][1])
		assert_ne(help.text, tr(&"CARD_PLACEMENT_HELP"))
		player.placement_allowance = 1
		_screen._refresh()
		_click_control(_panel.get_slot_button(0))
		var info: TileInformation = _panel.get_node("%SelectedTileInfo")
		assert_false(_board.has_eligible_cells())
		assert_eq(feedback.text, "")
		assert_eq(info.get_illustration_outline_color(), BoardView.PLACEMENT_INVALID)
		assert_ne((surface.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color, BoardView.PLACEMENT_INVALID)
		assert_eq(help.text, "")
		assert_false(_panel.get_node("%SelectedTileInfo/%RotateClockwise").visible)
		_click_control(_panel.get_slot_button(1))
		assert_eq(feedback.text, "")
		assert_eq(info.get_illustration_outline_color(), BoardView.PLACEMENT_INVALID)
		assert_ne((surface.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color, BoardView.PLACEMENT_INVALID)
		assert_eq(help.text, "")
		_press_rotation_key()
		assert_eq(feedback.text, "")
		assert_eq(info.get_illustration_outline_color(), BoardView.PLACEMENT_VALID)
		assert_eq(help.text, tr(&"CARD_PLACEMENT_HELP"))
	TranslationServer.set_locale(previous_locale)


func test_draw_cards_construction_cost_and_affordability() -> void:
	await _tree.process_frame
	assert_true(_acquisition.visible)
	var player: PlayerState = _engine._players[1]
	assert_eq(player.gold, 0) # Player starts with 0 gold

	# Check the 3 offer cards
	var offers_box: HBoxContainer = _acquisition.get_node("%Offers")
	assert_eq(offers_box.get_child_count(), 3)

	for i: int in range(3):
		var card: PanelContainer = offers_box.get_child(i)
		var column: VBoxContainer = card.get_child(0)
		var info: TileInformation = column.get_child(0)
		assert_not_null(info)
		var cost_lbl: Label = info.get_node("%Cost")
		assert_true(cost_lbl.visible)

		var def: TileDefinition = info._definition
		if def.placement_cost == 0:
			assert_eq(info.get_node("%FreeCost").text, tr(&"CARD_FREE"))
			assert_eq(cost_lbl.modulate, Color("#d9cbaa"))
		else:
			assert_eq(info._cost_amounts.get_amount(ResourceType.Type.GOLD), def.placement_cost_gold)
			# Unaffordable at 0 gold -> red cost text (D098)
			assert_eq(cost_lbl.modulate, Color("#ff847e"))

		# Choose button remains enabled and clickable (D076, D098)
		var btn: Button = column.get_child(1)
		assert_not_null(btn)
		assert_false(btn.disabled)


func test_hud_income_forecast_display_and_progress_extension() -> void:
	await _tree.process_frame
	# Turn 1: Player 1 has 1 starting House -> forecasts +1 gold at end of turn (D096)
	var p1_bal: Label = _hud.get_node("%PlayerOne/Content/Row/Balance")
	assert_eq(p1_bal.text, "0 / 100 or (+1)")

	var forecast_prog_1: ProgressBar = _hud.get_node("%PlayerOne/Content/Progress/ForecastProgress")
	assert_not_null(forecast_prog_1)
	assert_true(forecast_prog_1.visible)
	assert_eq(forecast_prog_1.value, 1.0, "Forecast progress bar value must be gold + forecast (0 + 1 = 1)")

	# Player 2 is inactive -> no forecast shown on Player 2 card
	var p2_bal: Label = _hud.get_node("%PlayerTwo/Content/Row/Balance")
	assert_eq(p2_bal.text, "0 / 100 or")
	var forecast_prog_2: ProgressBar = _hud.get_node("%PlayerTwo/Content/Progress/ForecastProgress")
	assert_false(forecast_prog_2.visible)

	# Enter actions, give P1 a second House and place it at (1, 5)
	_click_control(_acquisition.get_node("%Skip"))
	await _tree.process_frame
	var p1: PlayerState = _engine._players[1]
	p1.add_to_reserve(&"house", 6)
	_screen._refresh()
	await _tree.process_frame

	_click_control(_panel.get_slot_button(0))
	await _tree.process_frame
	_click_board(Vector2i(1, 5))
	await _tree.process_frame

	# Now P1 has 2 Houses -> forecast dynamically updates to (+2)!
	assert_eq(p1_bal.text, "0 / 100 or (+2)")
	assert_eq(forecast_prog_1.value, 2.0)

	# Forecast is strictly read-only: player gold is still 0
	assert_eq(p1.gold, 0)


func test_board_tile_inspection_friendly_and_opposing() -> void:
	await _prepare_construction_fixture()

	# Click friendly starting House at (0, 5)
	_click_board(Vector2i(0, 5))
	await _tree.process_frame

	assert_true(_panel.is_inspecting_board())
	assert_eq(_panel.get_selected_slot(), -1, "Selecting board tile clears reserve selection")
	assert_true(_panel.get_node("%SelectedTileInfo").visible)

	var info: TileInformation = _panel.get_node("%SelectedTileInfo")
	assert_eq(info.get_node("%TileName").text, "TILE_HOUSE_NAME")
	assert_true(info.get_node("%Owner").visible)
	assert_true(info.get_node("%Owner").text.contains("Joueur 1"))
	assert_eq(info._production_amounts.get_amount(ResourceType.Type.GOLD), 1)
	assert_false(info.get_node("%Cost").visible, "Cost must be hidden for placed tiles")
	assert_false(info.get_node("%Orientation").visible, "Rotation controls hidden for placed tiles")
	assert_false(info.get_node("%Status").visible, "Houses have no condition status")

	# Inspect opposing starting House at (11, 5)
	assert_true(_board.inspect_cell(Vector2i(11, 5)))
	await _tree.process_frame

	assert_true(_panel.is_inspecting_board())
	assert_true(info.get_node("%Owner").text.contains("Joueur 2"))
	assert_eq(info.get_node("%Owner").modulate, _engine.get_player(2).color.lightened(0.35))

	# Selecting a reserve tile replaces board inspection
	_click_control(_panel.get_slot_button(0))
	await _tree.process_frame
	assert_false(_panel.is_inspecting_board(), "Reserve selection must replace board inspection")
	assert_eq(_board.get_inspected_cell(), BoardView.NO_CELL)


func test_disconnected_trading_post_desaturation_and_recovery() -> void:
	await _prepare_construction_fixture()
	var p1: PlayerState = _engine._players[1]
	p1.gold = 10

	# Place disconnected Trading Post at (1, 5)
	var post := TileInstance.new(&"trading_post", 1, Vector2i(1, 5))
	assert_true(_engine._board.place_tile(post))
	_screen._refresh()
	await _tree.process_frame

	# South of (1, 5) is (1, 6) which is empty -> Condition not met!
	assert_false(_engine.is_tile_condition_met(Vector2i(1, 5)))

	# Desaturated texture is used in BoardView
	var desat_tex: Texture2D = _board._get_desaturated_texture(&"trading_post", 0)
	assert_not_null(desat_tex)
	assert_ne(desat_tex, _board._get_texture(&"trading_post", 0))

	# Inspect disconnected Trading Post
	_click_board(Vector2i(1, 5))
	await _tree.process_frame

	var status_lbl: Label = _panel.get_node("%SelectedTileInfo/%Status")
	assert_true(status_lbl.visible)
	assert_eq(status_lbl.text, tr(&"CARD_PRODUCTION_INACTIVE"))
	assert_eq(_panel.get_node("%SelectedTileInfo/%ProductionAmounts").get_entry_count(), 0)
	assert_eq(status_lbl.modulate, Color("#ffbf7d"))

	# Place road at (1, 6) with North road edge to connect South road of Trading Post
	_board.cancel_construction()
	var road_connecting := TileInstance.new(&"straight_road", 1, Vector2i(1, 6), 1) # Orientation 1 is vertical (North/South road)
	assert_true(_engine._board.place_tile(road_connecting))
	_screen._refresh()
	await _tree.process_frame

	# Now condition is met!
	assert_true(_engine.is_tile_condition_met(Vector2i(1, 5)))

	# Inspect connected Trading Post
	_click_board(Vector2i(1, 5))
	await _tree.process_frame

	assert_eq(status_lbl.text, tr(&"CARD_PRODUCTION_ACTIVE"))
	assert_eq(_panel.get_node("%SelectedTileInfo/%ProductionAmounts").get_amount(ResourceType.Type.GOLD), 3)
	assert_eq(status_lbl.modulate, BoardView.PLACEMENT_VALID)


func test_bank_cycle_inspection_and_pips() -> void:
	await _prepare_construction_fixture()

	# Place Bank at (1, 5)
	var bank := TileInstance.new(&"bank", 1, Vector2i(1, 5))
	bank.periodic_cycle_progress = 1
	assert_true(_engine._board.place_tile(bank))
	_screen._refresh()
	await _tree.process_frame

	_click_board(Vector2i(1, 5))
	await _tree.process_frame

	var status_lbl: Label = _panel.get_node("%SelectedTileInfo/%Status")
	assert_true(status_lbl.visible)
	assert_true(status_lbl.text.contains("1/3"))
	assert_eq(_panel.get_node("%SelectedTileInfo/%BankYield").text, "5%")
	assert_eq(status_lbl.modulate, Color("#d9cbaa"))

	# Set progress to 2 (due turn)
	bank.periodic_cycle_progress = 2
	_screen._refresh()
	await _tree.process_frame

	_click_board(Vector2i(1, 5))
	await _tree.process_frame

	assert_true(status_lbl.text.contains(tr(&"CARD_DUE")))
	assert_eq(status_lbl.modulate, BoardView.PLACEMENT_VALID)


func test_safe_interest_arithmetic_and_bounds() -> void:
	var def := TileDefinition.new()
	def.id = &"test_overflow_bank"
	def.display_name = "Banque Test"
	def.texture_path = "res://assets/tiles/house.png"
	def.is_periodic = true
	def.periodic_cycle_turns = 1

	# Invalid rate > 1000% rejected in is_valid_definition
	def.periodic_interest_rate_percent = 1001
	assert_false(def.is_valid_definition())

	# Valid rate <= 1000%
	def.periodic_interest_rate_percent = 500
	assert_true(def.is_valid_definition())

	# Calculation with large treasury saturates safely at MAX_TREASURY
	var board := BoardState.new(Vector2i(2, 2))
	var catalog := TileCatalog.new()
	catalog.register_definition(def)

	var bank_tile := TileInstance.new(&"test_overflow_bank", 1, Vector2i(0, 0))
	bank_tile.periodic_cycle_progress = 0
	assert_true(board.place_tile(bank_tile))

	var res: ProductionService.ProductionResult = ProductionService.calculate_turn_production(
		board, 1, ProductionService.MAX_TREASURY - 10, ProductionService.MAX_TREASURY, catalog
	)
	assert_eq(res.resulting_gold, ProductionService.MAX_TREASURY, "Must saturate cleanly at MAX_TREASURY")
	assert_eq(res.credited_gold, 10)


func _click_control(control: Control, double_click: bool = false) -> void:
	_click_at(control.get_global_transform_with_canvas() * (control.size * 0.5), double_click)


func _click_board(grid_cell: Vector2i, mouse_button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var local_cell: Vector2 = (Vector2(grid_cell) + Vector2(0.5, 0.5)) * BoardView.CELL_SIZE
	var viewport_point: Vector2 = _board.get_global_transform_with_canvas() * local_cell
	_click_at(_viewport.get_global_transform_with_canvas() * viewport_point, false, mouse_button)


func _click_at(point: Vector2, double_click: bool = false, mouse_button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = mouse_button
		event.position = point
		event.global_position = point
		event.pressed = pressed
		event.double_click = double_click and pressed
		_tree.root.push_input(event, true)


func _press_rotation_key(shift: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_R
	event.pressed = true
	event.shift_pressed = shift
	_tree.root.push_input(event)


func _prepare_construction_fixture() -> void:
	await _tree.process_frame
	if _engine.get_state() != MatchController.State.PLAYER_TURN \
			or _engine.get_turn_phase() != MatchController.TurnPhase.ACQUISITION:
		return
	var pid: int = _engine.get_active_player_id()
	var player: PlayerState = _engine._players[pid]
	for def_id: StringName in [&"house", &"straight_road", &"road_curve", &"road_end"]:
		if def_id not in player.reserve and player.reserve.size() < _engine.get_reserve_capacity():
			player.add_to_reserve(def_id, _engine.get_reserve_capacity())
	await _tree.process_frame
	_click_control(_acquisition.get_node("%Skip"))
	await _tree.process_frame
