extends "res://tests/test_case.gd"

const MATCH_SCENE := preload("res://src/scenes/match/match.tscn")

var _tree: SceneTree
var _screen: MatchScreen
var _match: MatchController
var _board: BoardView
var _viewport: BoardViewport
var _hud: MatchHud
var _panel: ConstructionPanel
var _rng: RandomNumberGenerator


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree


func after_each() -> void:
	_screen.free()


func _open(config: MatchConfig = MatchConfig.new()) -> void:
	_screen = MATCH_SCENE.instantiate()
	_screen.match_config = config
	_screen.economy_animation_scale = 0.0
	_match = _screen._match
	_rng = RandomNumberGenerator.new()
	_rng.seed = 734
	_match.set_rng(_rng)
	_tree.root.add_child(_screen)
	_viewport = _screen.get_node("%BoardViewport")
	_board = _viewport.get_board_view()
	_hud = _screen.get_node("%MatchHud")
	_panel = _screen.get_node("%ConstructionPanel")
	await _settle()


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _skip_draw() -> void:
	assert_true(_match.resolve_draw_skip(_match.get_active_player_id(), _match.get_turn_id()))
	await _settle()


func _press_v(echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_V
	event.pressed = true
	event.echo = echo
	_tree.root.push_input(event, true)


func _click(control: Control) -> void:
	_click_at(control.get_global_transform_with_canvas() * (control.size * 0.5))


func _click_cell(cell: Vector2i) -> void:
	var point: Vector2 = _board.get_global_transform_with_canvas() * ((Vector2(cell) + Vector2(0.5, 0.5)) * BoardView.CELL_SIZE)
	_click_at(_viewport.get_global_transform_with_canvas() * point)


func _click_at(point: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		_tree.root.push_input(event, true)


func _inspection() -> ProvinceInformation:
	return _panel.get_node("Sidebar/Card/CardContent/ProvinceInspection")


func _snapshot() -> Array:
	var player: PlayerState = _match.get_player(_match.get_active_player_id())
	return [_rng.state, _match.get_turn_id(), _match.get_turn_phase(), _match.get_match_generation(),
		player.gold, player.military, player.faith, player.placement_allowance,
		player.reserve_revision, player.reserve.duplicate(),
		_match.get_recent_province_activations(),
		_match.get_player_tiles(1).size(), _match.get_player_tiles(2).size()]


func test_selector_and_shortcut_preserve_camera_and_authority() -> void:
	await _open()
	assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.CAMPAIGN)
	assert_true(_hud.get_node("%ViewSelector").visible)
	assert_true(_hud.get_node("%CampaignView").button_pressed)
	assert_true(_hud.get_node("%ProvinceView").disabled)
	_press_v()
	_click(_hud.get_node("%ProvinceView"))
	assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.CAMPAIGN)
	await _skip_draw()

	var camera: CameraController = _viewport.get_node("Viewport/Camera")
	camera.zoom_at(Vector2(400, 400), 2)
	var camera_position: Vector2 = camera.position
	var camera_zoom: Vector2 = camera.zoom
	var before: Array = _snapshot()
	_click(_hud.get_node("%ProvinceView"))
	await _settle()
	assert_true(_hud.get_node("%ProvinceView").button_pressed)
	assert_false(_hud.get_node("%CampaignView").button_pressed)
	assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.PROVINCE)
	_press_v(true)
	assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.PROVINCE)
	_press_v()
	await _settle()
	assert_true(_hud.get_node("%CampaignView").button_pressed)
	assert_false(_hud.get_node("%ProvinceView").button_pressed)
	assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.CAMPAIGN)
	assert_eq(camera.position, camera_position)
	assert_eq(camera.zoom, camera_zoom)
	assert_eq(_snapshot(), before)


func test_modal_guards_keep_view_selection_locked() -> void:
	await _open()
	for modal_name: String in ["%ReplacementModal", "%MerchantModal", "%VictoryModal"]:
		if _match.get_turn_phase() == MatchController.TurnPhase.DRAW:
			await _skip_draw()
		var modal: Control = _screen.get_node(modal_name)
		modal.show()
		_press_v()
		# Also exercise the guarded callback before the next deferred layout refresh.
		_hud.get_node("%ProvinceView").pressed.emit()
		assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.CAMPAIGN, modal_name)
		assert_true(_hud.get_node("%ProvinceView").disabled, modal_name)
		modal.hide()


func test_cards_show_mixed_rewards_and_segmented_occupation() -> void:
	await _open()
	await _skip_draw()
	_press_v()
	await _settle()

	# Finding 2 (Section 3): No floating cards when no province is hovered
	assert_false(_board.is_hover_card_visible(), "No floating card must be visible without hover")
	assert_eq(_board.get_hovered_province(), &"")
	assert_true(_board._province_cards.is_empty())

	# Hover over central_crossing representative anchor (5, 7)
	_board.update_hover_province(Vector2i(5, 7))
	await _settle()
	assert_true(_board.is_hover_card_visible(), "Floating card must be visible when province is hovered")
	assert_eq(_board.get_hovered_province(), &"central_crossing")
	assert_eq(_board._province_cards.size(), 1, "Exactly one hover card must be present")

	var card: ProvinceInformation = _board.get_hover_card_info()
	assert_true(card != null)
	var rewards: ResourceAmountsBar = card.get_node("Rewards")
	assert_eq(rewards.get_displayed_resource_types(), ResourceType.ALL)
	for id: ResourceType.Type in ResourceType.ALL:
		var entry: Control = rewards.get_node("Res_%s" % ResourceType.to_string_name(id))
		assert_eq(entry.get_node("Amount").text, "+2")
		assert_eq(entry.get_node("Icon").texture.resource_path, ResourceType.get_icon_path(id))
	assert_true(rewards.modulate.a < 1.0)
	assert_eq(card.get_node("Production").text, card.tr(&"PROVINCE_INACTIVE_SHORT"))

	# Moving between cells of the SAME province must not recreate the card (Section 4)
	_board.update_hover_province(Vector2i(5, 6))
	assert_eq(_board.get_hover_card_info(), card, "Card must not be recreated when moving within same province")

	# Fixed screen-space positioning and mouse transparency (I07-P04-F02 Section 2, 7)
	var card_panel: Control = card.get_parent()
	assert_eq(card_panel.position.y, 20.0, "Hover card must be positioned near top of board viewport")
	assert_true(card_panel.custom_minimum_size.x >= 420.0 and card_panel.custom_minimum_size.x <= 480.0, "Card target width")
	assert_eq(card_panel.mouse_filter, Control.MOUSE_FILTER_IGNORE, "Card container must never intercept mouse input")
	assert_eq(card.mouse_filter, Control.MOUSE_FILTER_IGNORE, "Card contents must never intercept mouse input")

	# Zoom independence: zooming camera does NOT change card size
	var camera: CameraController = _viewport.get_node("Viewport/Camera")
	var size_before: Vector2 = card_panel.size
	camera.zoom = Vector2(0.5, 0.5)
	await _settle()
	assert_eq(card_panel.size, size_before, "Card size must be independent of camera zoom")
	camera.zoom = Vector2.ONE
	await _settle()

	# Hover over west_haven at (0, 5) (single-resource province)
	_board.update_hover_province(Vector2i(0, 5))
	await _settle()
	assert_eq(_board.get_hovered_province(), &"west_haven")
	var west: ProvinceInformation = _board.get_hover_card_info()
	var west_panel: Control = west.get_parent()
	assert_eq(west_panel, card_panel, "Must reuse same single presentation instance")
	assert_eq(west_panel.position.y, 20.0, "Maintains stable screen-space position across provinces")
	var bar: SegmentedOccupationBar = west.get_node("OccupationRow/OccupationBar")
	var segments: Array[Rect2] = bar.get_segment_rects()
	assert_true(is_equal_approx(segments[0].size.x, bar.size.x / 5.0))
	assert_eq(segments[1].size.x, 0.0)
	assert_true(is_equal_approx(segments[2].size.x, bar.size.x * 0.8))
	assert_eq(west.get_node("OccupationRow/Occupation").text, "1/5")

	# Clearing hover hides the card and leaves board uncluttered
	_board.clear_hover_province()
	assert_false(_board.is_hover_card_visible())
	assert_true(_board._province_cards.is_empty())

	_press_v()
	await _settle()
	assert_false(_board.is_hover_card_visible())
	assert_eq(_board.get_ownership_boundary_segments(1).size(), 4)


func test_hover_independent_from_click_inspection_and_modal_cleanup() -> void:
	await _open()
	await _skip_draw()
	_press_v()
	await _settle()

	# 1. Click west_haven to inspect it in the sidebar
	_click_cell(Vector2i(0, 5))
	assert_eq(_board.get_inspected_province(), &"west_haven")
	assert_true(_inspection().visible)

	# 2. Hover over central_crossing -> hover card and hover state refer to central_crossing
	_board.update_hover_province(Vector2i(5, 7))
	assert_eq(_board.get_hovered_province(), &"central_crossing")
	assert_true(_board.is_hover_card_visible())
	# Sidebar inspection remains west_haven! (Independent lifecycle, Section 5)
	assert_eq(_board.get_inspected_province(), &"west_haven")

	# 3. Clear hover -> sidebar inspection still remains west_haven!
	_board.clear_hover_province()
	assert_false(_board.is_hover_card_visible())
	assert_eq(_board.get_inspected_province(), &"west_haven")


func test_view_transition_and_rapid_toggle_settles_correctly() -> void:
	await _open()
	await _skip_draw()

	# Start in Campaign: progress is 0.0
	assert_eq(_board.get_view_transition_progress(), 0.0)
	assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.CAMPAIGN)

	# Switch to Province View: logical mode changes immediately
	_board.set_visualization_mode(BoardView.VisualizationMode.PROVINCE)
	assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.PROVINCE)
	assert_false(_board.is_constructing(), "Construction must be disabled immediately during transition")

	# Rapid toggles (Section 7)
	_board.set_visualization_mode(BoardView.VisualizationMode.CAMPAIGN)
	_board.set_visualization_mode(BoardView.VisualizationMode.PROVINCE)
	_board.set_visualization_mode(BoardView.VisualizationMode.CAMPAIGN)
	await _settle()

	# Must settle in the latest requested mode
	assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.CAMPAIGN)


func test_strategic_wheel_fits_the_board_and_campaign_inherits_the_framing() -> void:
	await _open()
	await _skip_draw()
	_press_v()
	var local_point := Vector2(700, 400)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.position = _viewport.get_global_transform_with_canvas() * local_point
	wheel.global_position = wheel.position
	wheel.pressed = true
	for step: int in range(10):
		_tree.root.push_input(wheel, true)
	await _settle()
	var camera: CameraController = _viewport.get_node("Viewport/Camera")
	var size: Vector2 = Vector2(_board.get_board_pixel_size())
	assert_true(camera.zoom.x < 1.0)
	assert_true(size.x * camera.zoom.x <= _viewport.size.x + 0.01)
	assert_true(size.y * camera.zoom.y <= _viewport.size.y + 0.01)
	var framing: Transform2D = _board.get_global_transform_with_canvas()
	_press_v()
	await _settle()
	assert_eq(_board.get_global_transform_with_canvas(), framing)


func test_occupied_and_empty_cells_inspect_province_and_survive_view_switch() -> void:
	await _open()
	await _skip_draw()
	_press_v()
	_click_cell(Vector2i(0, 5))
	assert_eq(_board.get_inspected_province(), &"west_haven")
	assert_eq(_board.get_inspected_cell(), BoardView.NO_CELL)
	assert_true(_inspection().visible)
	assert_eq(_inspection().get_node("ProvinceName").text, _screen.tr(&"PROVINCE_WEST_HAVEN"))
	assert_eq(_inspection().get_node("Controller").text, _screen.tr(&"PROVINCE_NEUTRAL"))
	assert_eq(_inspection().get_node("Breakdown").text,
		_screen.tr(&"PROVINCE_BREAKDOWN").format({"p1": 1, "p2": 0, "empty": 4}))
	assert_eq(_inspection().get_node("Majority").text,
		_screen.tr(&"PROVINCE_MAJORITY").format({"majority": 3, "total": 5}))
	_click_cell(Vector2i(0, 6))
	assert_eq(_board.get_inspected_province(), &"southwest_valley")
	assert_eq(_inspection().get_node("ProvinceName").text, _screen.tr(&"PROVINCE_SOUTHWEST_VALLEY"))
	_press_v()
	assert_eq(_board.get_inspected_province(), &"southwest_valley")
	assert_true(_inspection().visible)
	_click_cell(Vector2i(0, 5))
	assert_eq(_board.get_inspected_province(), &"")
	assert_false(_inspection().visible)
	assert_eq(_board.get_inspected_cell(), Vector2i(0, 5))
	assert_true(_panel.get_node("%SelectedTileInfo").visible)


func test_construction_preview_is_cancelled_and_board_clicks_only_consult() -> void:
	await _open()
	await _skip_draw()
	_match._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	_match.state_changed.emit()
	await _settle()
	var slot: Button = _panel.get_slot_button(0)
	_click(slot)
	assert_true(_board.is_constructing())
	var before: Array = _snapshot()
	var target := Vector2i(1, 5)
	_board.update_preview(_board.get_global_transform_with_canvas() * Vector2(192, 704))
	assert_not_null(_board._preview_diagnostics)
	_press_v()
	assert_eq(_panel.get_selected_slot(), -1)
	assert_false(_board.is_constructing())
	assert_false(_board.has_eligible_cells())
	assert_null(_board._preview_diagnostics)
	_click(slot)
	assert_eq(_panel.get_selected_slot(), 0)
	assert_true(_panel.get_node("%SelectedTileInfo").visible)
	assert_false(_board.is_constructing())
	_click_cell(target)
	assert_eq(_snapshot(), before)
	assert_eq(_board.get_inspected_province(), &"west_haven")
	assert_null(_match.get_tile(target))
	_press_v()
	assert_false(_board.is_constructing())
	_click(slot)
	assert_true(_board.is_constructing())
	assert_false(_inspection().visible)
	_click_cell(target)
	assert_not_null(_match.get_tile(target))
	assert_true(_match.get_player_reserve(1).is_empty())


func test_same_turn_updates_selected_province_from_inactive_to_productive() -> void:
	var config := MatchConfig.new()
	config.max_placements_per_turn = 5
	await _open(config)
	await _skip_draw()
	var cells: Array[Vector2i] = [Vector2i(1, 5), Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4)]
	for cell: Vector2i in cells:
		_match._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	_press_v()
	_click_cell(Vector2i(0, 5))
	for i: int in range(cells.size()):
		assert_true(_match.try_place_from_reserve(1, _match.get_turn_id(), cells[i], 0, _match.get_reserve_revision(1)))
		await _settle()
		assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.PROVINCE)
		_board.update_hover_province(Vector2i(0, 5))
		var card: ProvinceInformation = _board.get_hover_card_info()
		assert_eq(card.get_node("OccupationRow/Occupation").text, "%d/5" % (i + 2))
		if i == 1:
			assert_eq(_inspection().get_node("Controller").text,
				_screen.tr(&"PROVINCE_CONTROLLED").format({"player": 1}))
			assert_eq(_inspection().get_node("Condition").text,
				_screen.tr(&"PROVINCE_NEEDS_CELLS").format({"empty": 2}))
			assert_eq(card.get_node("Production").text, card.tr(&"PROVINCE_INACTIVE_SHORT"))
		elif i == 3:
			assert_eq(card.get_node("Production").text, card.tr(&"PROVINCE_ACTIVE_SHORT"))
			assert_eq(card.get_node("Rewards").modulate.a, 1.0)
			assert_false(_inspection().get_node("Condition").visible)
			assert_eq(_inspection().get_node("Production").text, card.tr(&"PROVINCE_ACTIVE"))


func test_exact_half_is_neutral_in_inspector() -> void:
	var config := MatchConfig.new()
	config.board_width = 4
	config.board_height = 2
	var province := ProvinceDefinition.new()
	province.id = &"test_even"
	province.name_key = &"PROVINCE_WEST_HAVEN"
	province.cells = [Vector2i(0, 0), Vector2i(0, 1)]
	var other := ProvinceDefinition.new()
	other.id = &"test_other"
	other.name_key = &"PROVINCE_EAST_MARCH"
	other.cells = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)]
	config.province_map = ProvinceMap.new()
	config.province_map.provinces = [province, other]
	await _open(config)
	await _skip_draw()
	_press_v()
	await _settle()
	_click_cell(Vector2i(0, 0))
	assert_eq(_board.get_inspected_province(), &"test_even")
	assert_eq(_inspection().get_node("Controller").text, _screen.tr(&"PROVINCE_NEUTRAL"))
	assert_eq(_inspection().get_node("Production").text, _screen.tr(&"PROVINCE_INACTIVE"))
	var bar: SegmentedOccupationBar = _inspection().get_node("OccupationRow/OccupationBar")
	await _settle()
	assert_eq(bar.get_segment_rects()[0].size.x, bar.size.x / 2.0)


func test_end_turn_and_restart_clear_strategic_presentation() -> void:
	await _open()
	await _skip_draw()
	var end_turn: Button = _panel.get_node("%EndTurn")
	_press_v()
	_click_cell(Vector2i(0, 5))
	assert_true(_inspection().visible)
	assert_false(end_turn.disabled)
	_click(end_turn)
	await _settle()
	assert_eq(_match.get_active_player_id(), 2)
	assert_true(_hud.get_node("%CampaignView").button_pressed)
	assert_eq(_board.get_inspected_province(), &"")
	assert_false(_inspection().visible)
	await _skip_draw()
	_press_v()
	_click_cell(Vector2i(0, 5))
	assert_true(_inspection().visible)
	_match.restart_match()
	await _settle()
	assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.CAMPAIGN)
	assert_eq(_board.get_inspected_province(), &"")
	assert_true(_board._province_cards.is_empty())
	assert_false(_inspection().visible)


func test_province_disabled_hides_selector_and_ignores_shortcut() -> void:
	var config := MatchConfig.new()
	config.enable_provinces = false
	await _open(config)
	await _skip_draw()
	assert_false(_hud.get_node("%ViewSelector").visible)
	_press_v()
	assert_eq(_board.get_visualization_mode(), BoardView.VisualizationMode.CAMPAIGN)
	_click_cell(Vector2i(0, 5))
	assert_eq(_board.get_inspected_cell(), Vector2i(0, 5))
