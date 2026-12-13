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
var _selection: Button
var _end_turn: Button
var _restart: Button
var _panel_quit: Button
var _modal_quit: Button


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_screen = _SCENE.instantiate() as MatchScreen
	_tree.root.add_child(_screen)
	_engine = _screen._match
	_viewport = _screen.get_node("%BoardViewport")
	_board = _viewport.get_board_view()
	_hud = _screen.get_node("%MatchHud")
	_panel = _screen.get_node("%ConstructionPanel")
	_modal = _screen.get_node("%VictoryModal")
	_selection = _panel.get_node("%Selection")
	_end_turn = _panel.get_node("%EndTurn")
	_restart = _modal.get_node("%Restart")
	_panel_quit = _panel.get_node("%QuitButton")
	_modal_quit = _modal.get_node("%QuitButton")


func after_each() -> void:
	_screen.free()


func test_hud_and_card_use_authoritative_initial_state() -> void:
	await _tree.process_frame
	_assert_hud(1, "Tour du joueur 1", 1, 0)
	var definition: TileDefinition = _engine.get_tile_definition(TileCatalog.HOUSE_ID)
	assert_eq(_panel.get_building_id(), definition.id)
	assert_eq(_panel.get_node("%BuildingName").text, definition.display_name)
	assert_eq(_panel.get_node("%Portrait").texture.resource_path, definition.texture_path)
	assert_eq(_panel.get_node("%Portrait").texture.get_size(), Vector2(128, 128))
	assert_eq(_panel.get_node("%Production").text, "Production  +%d or / tour" % definition.base_gold_production)
	assert_eq(definition.placement_cost, 0)
	assert_eq(_panel.get_node("%Cost").text, "Coût  Gratuit")
	assert_eq(_hud.get_node("%PlayerOne/Content/Row/Color").color, _engine.get_player(1).color)
	assert_eq(_hud.get_node("%PlayerTwo/Content/Row/Color").color, _engine.get_player(2).color)
	assert_ne(_hud.get_node("%PlayerOne").get_theme_stylebox(&"panel").border_color,
		_hud.get_node("%PlayerTwo").get_theme_stylebox(&"panel").border_color)
	assert_true(_selection.disabled)
	assert_true(_end_turn.disabled)
	assert_true(_panel_quit.disabled)
	assert_eq(_panel_quit.text, "Quitter le jeu")
	assert_eq(_modal_quit.text, "Quitter le jeu")
	assert_false(_modal.visible)
	assert_ne(_board.get_viewport(), _hud.get_viewport())
	assert_eq(_hud.get_viewport(), _panel.get_viewport())


func test_catalog_uses_all_definitions_and_switches_active_preview() -> void:
	await _prepare_construction_fixture()
	var definitions: Array[TileDefinition] = _engine.get_all_tile_definitions()
	var catalog: VBoxContainer = _panel.get_node("%Catalog")
	assert_eq(catalog.get_child_count(), 4)
	assert_eq(_panel.get_building_id(), TileCatalog.HOUSE_ID)
	assert_true(_panel._catalog_buttons[TileCatalog.HOUSE_ID].button_pressed)
	assert_false(_board.is_constructing())
	for index: int in range(definitions.size()):
		var definition: TileDefinition = definitions[index]
		var entry: Button = catalog.get_child(index)
		assert_eq(entry, _panel._catalog_buttons[definition.id])
		assert_eq(entry.icon.resource_path, definition.texture_path)
		assert_true(entry.text.begins_with(definition.display_name + "\n"))
		var production: String = "Aucune production" if definition.base_gold_production == 0 else (
			"Production  +%d or / tour" % definition.base_gold_production)
		assert_true(entry.text.ends_with(production))
		_click_control(entry)
		await _tree.process_frame
		assert_eq(_panel.get_building_id(), definition.id)
		assert_eq(_panel.get_node("%Portrait").texture.resource_path, definition.texture_path)
		assert_eq(_panel.get_node("%BuildingName").text, definition.display_name)
		assert_eq(_panel.get_node("%Production").text, production)
		assert_eq(_panel.get_node("%Cost").text, "Coût  Gratuit")
		assert_true(entry.button_pressed)
		assert_false(_board.is_constructing())

	_click_control(_selection)
	var initial_turn: int = _engine.get_turn_id()
	_click_control(_panel._catalog_buttons[&"road_curve"])
	await _tree.process_frame
	assert_true(_board.is_constructing())
	assert_eq(_board._selected_id, &"road_curve")
	assert_eq(_board._selected_turn_id, initial_turn)
	assert_eq(_board._selected_player_id, 1)
	assert_true(_board._eligible.has(Vector2i(1, 5)))
	assert_eq(_engine.get_player(1).placement_allowance, 1)
	_click_board(Vector2i(1, 5), MOUSE_BUTTON_RIGHT)
	await _tree.process_frame
	assert_false(_board.is_constructing())
	assert_eq(_panel.get_building_id(), &"road_curve")
	assert_eq(_engine.get_player(1).placement_allowance, 1)


func test_road_network_and_economic_victory_through_production_ui() -> void:
	await _prepare_construction_fixture()
	var rejected_cell := Vector2i(1, 5)
	_click_control(_panel._catalog_buttons[&"straight_road"])
	_click_control(_selection)
	_click_board(rejected_cell)
	var rejection: PlacementDiagnostics = _board._preview_diagnostics
	assert_not_null(rejection)
	if rejection != null:
		assert_eq(rejection.mismatched_directions, [TileDefinition.Direction.WEST])
	await _tree.process_frame
	assert_null(_engine.get_tile(rejected_cell))
	assert_eq(_engine.get_player(1).placement_allowance, 1)
	assert_eq(_panel.get_node("%Feedback").text, "Placement impossible sur cette case.")
	assert_true(_board.is_constructing())

	var sequence: Array[StringName] = [&"road_curve", &"straight_road", &"road_end", &"house"]
	for index: int in range(sequence.size()):
		var id: StringName = sequence[index]
		var target := Vector2i(index + 1, 5)
		_click_control(_panel._catalog_buttons[id])
		if index > 0:
			_click_control(_selection)
		assert_true(_board.is_constructing())
		assert_eq(_board._selected_id, id)
		assert_eq(_engine.get_player(1).placement_allowance, 1)
		_assert_hud(index + 1, "Tour du joueur 1", index + 1, index)
		_click_board(target)
		await _tree.process_frame
		var tile: TileInstance = _engine.get_tile(target)
		assert_not_null(tile, str(target))
		if tile != null:
			assert_eq(tile.definition_id, id)
			assert_eq(tile.owner_id, 1)
		assert_true(_selection.disabled)
		assert_eq(_engine.get_player(1).placement_allowance, 0)
		assert_eq(_panel.get_node("%Feedback").text, "Tuile placée.")
		assert_false(_board.is_constructing())
		_click_control(_end_turn)
		await _tree.process_frame
		_assert_hud(index + 1, "Tour du joueur 2", index + 1, index + 1)
		assert_eq(_panel.get_building_id(), id)
		await _prepare_construction_fixture()
		_click_control(_end_turn)
		await _prepare_construction_fixture()

	_assert_hud(5, "Tour du joueur 1", 6, 4)
	_click_control(_panel._catalog_buttons[&"road_end"])
	for cycle: int in range(7):
		_click_control(_end_turn)
		await _prepare_construction_fixture()
		_click_control(_end_turn)
		await _prepare_construction_fixture()
	_assert_hud(12, "Partie terminée", 20, 11)
	assert_eq(_engine.get_winner_id(), 1)
	assert_true(_modal.visible)
	assert_true(_selection.disabled)
	assert_true(_panel._catalog_buttons[&"road_end"].disabled)
	assert_eq(_panel.get_building_id(), &"road_end")
	_click_control(_restart)
	await _tree.process_frame
	assert_eq(_panel.get_building_id(), TileCatalog.HOUSE_ID)
	assert_true(_panel._catalog_buttons[TileCatalog.HOUSE_ID].button_pressed)
	assert_false(_panel._catalog_buttons[&"road_end"].button_pressed)
	assert_true(_panel._catalog_buttons[&"road_end"].disabled)
	_assert_hud(1, "Tour du joueur 1", 1, 0)
	assert_eq(_engine.get_player_tiles(1).size(), 1)
	assert_false(_modal.visible)


func test_gui_selection_placement_and_end_turn() -> void:
	await _prepare_construction_fixture()
	_click_control(_selection)
	await _tree.process_frame
	assert_true(_board.is_constructing())
	assert_true(_selection.button_pressed)
	assert_eq(_engine.get_player_tiles(1).size(), 1)
	_click_control(_panel.get_node("%Portrait"))
	_click_control(_hud.get_node("%TurnLabel"))
	assert_eq(_engine.get_player_tiles(1).size(), 1)
	assert_true(_board.is_constructing())

	_click_board(Vector2i(1, 4))
	await _tree.process_frame
	assert_true(_board.is_constructing())
	assert_false(_selection.disabled)
	assert_eq(_panel.get_node("%Feedback").text, "Placement impossible sur cette case.")
	assert_null(_engine.get_tile(Vector2i(1, 4)))
	_assert_hud(1, "Tour du joueur 1", 1, 0)

	_click_board(Vector2i(1, 5))
	await _tree.process_frame
	assert_not_null(_engine.get_tile(Vector2i(1, 5)))
	assert_eq(_engine.get_player_tiles(1).size(), 2)
	assert_false(_board.is_constructing())
	assert_true(_selection.disabled)
	assert_false(_end_turn.disabled)
	_click_control(_end_turn)
	await _tree.process_frame
	_assert_hud(1, "Tour du joueur 2", 1, 1)
	assert_true(_selection.disabled)
	await _prepare_construction_fixture()
	assert_false(_selection.disabled)
	assert_eq(_panel.get_node("%Feedback").text, "")


func test_escape_and_double_click_do_not_leave_stale_selection_or_skip_turn() -> void:
	await _prepare_construction_fixture()
	_click_control(_selection)
	await _tree.process_frame
	assert_true(_board.is_constructing())
	var reserve: Array[StringName] = _engine.get_player_reserve(1)
	var cancel_event := InputEventAction.new()
	cancel_event.action = &"ui_cancel"
	cancel_event.pressed = true
	_tree.root.push_input(cancel_event, true)
	await _tree.process_frame
	assert_false(_board.is_constructing())
	assert_false(_selection.button_pressed)
	assert_eq(_engine.get_player_reserve(1), reserve)
	assert_eq(_engine.get_player(1).placement_allowance, 1)

	_click_control(_selection)
	_click_control(_end_turn)
	await _tree.process_frame
	_click_control(_end_turn, true)
	await _tree.process_frame
	_assert_hud(1, "Tour du joueur 2", 1, 1)
	assert_false(_board.is_constructing())
	assert_false(_selection.button_pressed)
	await _prepare_construction_fixture()
	_click_control(_end_turn)
	await _tree.process_frame
	_assert_hud(2, "Tour du joueur 1", 2, 1)


func test_complete_matches_and_restart_through_production_controls() -> void:
	await _tree.process_frame
	await _advance_five_rounds(true)
	_assert_victory(1, 21, 15, 6, 6)
	var terminal_token: int = _engine.get_turn_id()
	_click_control(_end_turn)
	_click_board(Vector2i(5, 4))
	await _tree.process_frame
	assert_eq(_engine.get_turn_id(), terminal_token)
	assert_null(_engine.get_tile(Vector2i(5, 4)))

	_click_control(_restart)
	await _tree.process_frame
	_assert_restart(terminal_token)

	await _advance_five_rounds(false)
	await _prepare_construction_fixture()
	_click_control(_end_turn)
	await _tree.process_frame
	_assert_victory(2, 6, 21, 1, 6)
	terminal_token = _engine.get_turn_id()
	_click_control(_restart)
	await _tree.process_frame
	_assert_restart(terminal_token)


func test_quit_game_controls_and_input_isolation() -> void:
	await _prepare_construction_fixture()
	var quit_count: Array[int] = [0]
	_screen.quit_handler = func() -> void: quit_count[0] += 1

	var initial_turn: int = _engine.get_turn_id()
	_click_control(_panel_quit)
	await _tree.process_frame
	assert_eq(quit_count[0], 1, "Clicking panel quit button must invoke quit handler")
	assert_eq(_engine.get_turn_id(), initial_turn, "Quitting must not advance or alter turn")
	assert_eq(_engine.get_player_tiles(1).size(), 1, "Quitting must not place tiles")

	# Escape must cancel construction selection, NOT invoke quit
	_click_control(_selection)
	await _tree.process_frame
	assert_true(_board.is_constructing())
	var cancel_event := InputEventAction.new()
	cancel_event.action = &"ui_cancel"
	cancel_event.pressed = true
	_tree.root.push_input(cancel_event, true)
	await _tree.process_frame
	assert_false(_board.is_constructing())
	assert_eq(quit_count[0], 1, "Escape must not invoke quit handler")

	# Pressing Escape when not constructing also does not invoke quit
	_tree.root.push_input(cancel_event, true)
	await _tree.process_frame
	assert_eq(quit_count[0], 1, "Escape outside construction must not invoke quit handler")

	# Victory modal quit button
	await _advance_five_rounds(true)
	_assert_victory(1, 21, 15, 6, 6)
	assert_true(_modal.visible)
	_click_control(_modal_quit)
	await _tree.process_frame
	assert_eq(quit_count[0], 2, "Clicking modal quit button must invoke quit handler")
	assert_true(_modal.visible, "Quitting must not close or restart modal")
	assert_eq(_engine.get_winner_id(), 1, "Quitting must not reset winner")


func _advance_five_rounds(both_build: bool) -> void:
	var gold: Array[int] = [1, 3, 6, 10, 15]
	for round_index: int in range(5):
		await _prepare_construction_fixture()
		assert_eq(_engine.get_active_player_id(), 1)
		assert_eq(_engine.get_round_number(), round_index + 1)
		assert_eq(_engine.get_player(1).gold, gold[round_index] if both_build else round_index + 1)
		if both_build:
			_click_control(_selection)
			_click_board(Vector2i(round_index + 1, 5))
			await _tree.process_frame
			assert_true(_selection.disabled)
		_click_control(_end_turn)
		await _tree.process_frame
		assert_eq(_engine.get_active_player_id(), 2)
		assert_eq(_engine.get_player(2).gold, gold[round_index])
		await _prepare_construction_fixture()
		_click_control(_selection)
		_click_board(Vector2i(10 - round_index, 5))
		await _tree.process_frame
		assert_true(_selection.disabled)
		_click_control(_end_turn)
		await _tree.process_frame


func _assert_hud(round_number: int, turn: String, p1_gold: int, p2_gold: int) -> void:
	var threshold: int = _engine.get_victory_gold_threshold()
	assert_eq(_hud.get_node("%RoundLabel").text, "Manche %d" % round_number)
	assert_eq(_hud.get_node("%TurnLabel").text, turn)
	assert_eq(_hud.get_node("%PlayerOne/Content/Row/Balance").text, "%d / %d or" % [p1_gold, threshold])
	assert_eq(_hud.get_node("%PlayerTwo/Content/Row/Balance").text, "%d / %d or" % [p2_gold, threshold])


func _assert_victory(winner: int, p1_gold: int, p2_gold: int, p1_tiles: int, p2_tiles: int) -> void:
	_assert_hud(6, "Partie terminée", p1_gold, p2_gold)
	assert_true(_modal.visible)
	assert_eq(_modal.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(_modal.get_node("%WinnerTitle").text, "Victoire du joueur %d" % winner)
	assert_eq(_modal.get_node("%WinnerGold").text, "21 or")
	assert_eq(_modal.get_node("%FinalRound").text, "Manche 6")
	assert_eq(_modal.get_node("%WinnerColor").color, _engine.get_player(winner).color)
	assert_eq(_engine.get_winner_id(), winner)
	assert_eq(_engine.get_player_tiles(1).size(), p1_tiles)
	assert_eq(_engine.get_player_tiles(2).size(), p2_tiles)
	assert_true(_selection.disabled)
	assert_true(_end_turn.disabled)
	var card: String = "%PlayerOne" if winner == 1 else "%PlayerTwo"
	var progress: ProgressBar = _hud.get_node(card + "/Content/Progress")
	assert_eq(progress.value, 20.0)
	assert_eq(progress.max_value, 20.0)


func _assert_restart(old_turn: int) -> void:
	_assert_hud(1, "Tour du joueur 1", 1, 0)
	assert_ne(_engine.get_turn_id(), old_turn)
	assert_eq(_engine.get_winner_id(), 0)
	assert_eq(_engine.get_player_tiles(1).size(), 1)
	assert_eq(_engine.get_player_tiles(2).size(), 1)
	assert_eq(_engine.get_tile(Vector2i(0, 5)).owner_id, 1)
	assert_eq(_engine.get_tile(Vector2i(11, 5)).owner_id, 2)
	assert_false(_modal.visible)
	assert_true(_selection.disabled)
	assert_true(_end_turn.disabled)
	assert_false(_board.is_constructing())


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


func _prepare_construction_fixture() -> void:
	await _tree.process_frame
	if _engine.get_state() != MatchController.State.PLAYER_TURN \
			or _engine.get_turn_phase() != MatchController.TurnPhase.ACQUISITION:
		return
	# Existing construction regressions use a fixed stock so they can play exact road sequences.
	var pid: int = _engine.get_active_player_id()
	var player: PlayerState = _engine._players[pid]
	for def_id: StringName in [&"house", &"straight_road", &"road_curve", &"road_end"]:
		if def_id not in player.reserve:
			player.add_to_reserve(def_id, _engine.get_reserve_capacity())
	await _tree.process_frame
	_click_control(_screen._acquisition.get_node("%Skip"))
	await _tree.process_frame
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
