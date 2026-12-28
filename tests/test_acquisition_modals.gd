extends "res://tests/test_case.gd"

const _SCENE := preload("res://src/scenes/match/match.tscn")

var _tree: SceneTree
var _screen: MatchScreen
var _engine: MatchController
var _acquisition: AcquisitionModal
var _replacement: ReplacementModal
var _previous_locale: String


func before_each() -> void:
	_previous_locale = TranslationServer.get_locale()
	_tree = Engine.get_main_loop() as SceneTree
	_screen = _SCENE.instantiate() as MatchScreen
	_screen.economy_animation_scale = 0.0
	_screen._match.set_rng(_seeded_rng())
	_tree.root.add_child(_screen)
	_engine = _screen._match
	_acquisition = _screen._acquisition
	_replacement = _screen._replacement


func after_each() -> void:
	_screen.free()
	TranslationServer.set_locale(_previous_locale)


func test_initial_offers_match_domain_and_only_buttons_acquire() -> void:
	await _settle()
	assert_true(_acquisition.visible)
	assert_false(_replacement.visible)
	assert_eq(_acquisition.get_node("%Player").text, "Joueur 1")
	assert_eq(_acquisition.get_node("%Capacity").text, "Réserve (0/6)")
	var offers: Array[StringName] = _engine.get_acquisition_proposals()
	assert_eq(offers.size(), 3)
	assert_eq(_acquisition._offers.get_child_count(), 3)
	for index: int in range(offers.size()):
		_assert_offer(index, offers[index])
	var first_card: TileInformation = _offer_info(0)
	for relative_path: String in ["%Illustration", "%TileName", "%Category"]:
		_click(first_card.get_node(relative_path))
	assert_eq(_engine.get_player_reserve(1), [])
	assert_eq(_engine.get_acquisition_proposals(), offers)

	var button: Button = _offer_button(0)
	var button_point: Vector2 = button.get_global_rect().get_center()
	_click(button)
	_click_at(button_point, true)
	await _settle()
	_click_at(button_point, true)
	assert_false(_acquisition.visible)
	assert_eq(_engine.get_player_reserve(1), [offers[0]])
	assert_eq(_engine.get_reserve_revision(1), 1)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(_engine.get_player_tiles(1).size(), 1)


func test_incompatible_offer_remains_acquirable_and_empty_draft_can_be_skipped() -> void:
	# Two occupied cells make both draft options incompatible.
	_engine._config.board_width = 2
	_engine._config.board_height = 1
	_engine._config.proposal_count = 2
	assert_true(_engine.restart_match())
	await _settle()
	var offers: Array[StringName] = _engine.get_acquisition_proposals()
	assert_eq(_acquisition._offers.get_child_count(), 2)
	for index: int in range(offers.size()):
		_assert_offer(index, offers[index])
		assert_eq(_offer_outline(index), BoardView.PLACEMENT_INVALID)
	assert_false(_offer_button(0).disabled)
	_click(_offer_button(0))
	await _settle()
	assert_eq(_engine.get_player_reserve(1), [offers[0]])
	assert_eq(_engine.get_state(), MatchController.State.PLAYER_TURN)

	# Catalog exhaustion is covered at the domain boundary. Exercise its empty scene snapshot.
	assert_true(_engine.restart_match())
	_engine._current_proposals.clear()
	await _settle()
	assert_eq(_acquisition._offers.get_child_count(), 0)
	assert_true(_acquisition.get_node("%Empty").visible)
	_click(_acquisition.get_node("%Skip"))
	await _settle()
	assert_false(_acquisition.visible)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(_engine.get_player_reserve(1), [])


func test_full_reserve_can_cancel_or_confirm_an_individual_duplicate_slot() -> void:
	_seed_full_reserve()
	await _settle()
	var offers: Array[StringName] = _engine.get_acquisition_proposals()
	var original: Array[StringName] = _engine.get_player_reserve(1)
	var gold: int = _engine.get_player(1).gold
	var revision: int = _engine.get_reserve_revision(1)
	var index: int = _non_house_offer(offers)
	var original_button: Button = _offer_button(index)
	assert_eq(original_button.text, "BTN_REPLACE")
	_click(original_button)
	await _settle()
	assert_false(_acquisition.visible)
	assert_true(_replacement.visible)
	assert_eq(_replacement._information._definition.id, offers[index])
	assert_eq(_replacement._slots.get_child_count(), original.size())
	assert_eq(_replacement._slots.columns, 3)
	assert_eq(_replacement.get_node("%Capacity").text, "Réserve (6/6)")
	assert_true(_replacement._confirm.disabled)
	assert_eq(_engine.get_player_reserve(1), original)

	for slot: int in range(original.size()):
		assert_eq(_replacement._reserve[slot].id, original[slot])
		var slot_button: Button = _replacement._slots.get_child(slot)
		assert_eq(slot_button.icon.resource_path, _engine.get_tile_definition(original[slot]).texture_path)
	var first: Button = _replacement._slots.get_child(0)
	var second: Button = _replacement._slots.get_child(1)
	assert_ne(first.text, second.text)
	_click(first)
	assert_true(first.button_pressed)
	assert_false(_replacement._confirm.disabled)
	_click(second)
	assert_true(second.button_pressed)
	assert_false(first.button_pressed)
	assert_eq(_engine.get_reserve_revision(1), revision)

	_click(_replacement._cancel)
	await _settle()
	assert_true(_acquisition.visible)
	assert_false(_replacement.visible)
	assert_eq(_offer_button(index), original_button)
	assert_eq(_engine.get_acquisition_proposals(), offers)
	assert_eq(_engine.get_player_reserve(1), original)
	assert_eq(_engine.get_reserve_revision(1), revision)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACQUISITION)
	var original_size: Vector2 = _screen.size
	_screen.size = original_size - Vector2(48, 32)
	await _settle()
	assert_eq(_engine.get_acquisition_proposals(), offers)
	_screen.size = original_size
	_screen._queue_refresh()
	await _settle()
	assert_eq(_offer_button(index), original_button)

	_click(original_button)
	await _settle()
	assert_true(_replacement._confirm.disabled)
	_key(&"ui_cancel")
	await _settle()
	assert_true(_acquisition.visible)
	assert_false(_replacement.visible)
	assert_eq(_engine.get_acquisition_proposals(), offers)

	_click(original_button)
	await _settle()
	_click(_replacement._slots.get_child(1))
	_click(_replacement._confirm)
	await _settle()
	var expected: Array[StringName] = original.duplicate()
	expected[1] = offers[index]
	assert_eq(_engine.get_player_reserve(1), expected)
	assert_eq(_engine.get_player(1).gold, gold)
	assert_eq(_engine.get_reserve_revision(1), revision + 1)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_false(_replacement.visible)
	assert_false(_acquisition.visible)


func test_replacement_grid_tracks_non_default_capacity() -> void:
	_engine._config.reserve_capacity = 8
	assert_true(_engine.restart_match())
	var player: PlayerState = _engine._players[1]
	for index: int in range(_engine.get_reserve_capacity()):
		assert_true(player.add_to_reserve(&"house", _engine.get_reserve_capacity()))
	await _settle()
	var proposals: Array[StringName] = _engine.get_acquisition_proposals()
	var index: int = _non_house_offer(proposals)
	_click(_offer_button(index))
	await _settle()
	assert_eq(_replacement._slots.get_child_count(), 8)
	var last: Button = _replacement._slots.get_child(7)
	last.grab_focus()
	await _settle()
	_key(&"ui_accept")
	assert_true(last.button_pressed)
	assert_false(_replacement._confirm.disabled)
	_click(_replacement._confirm)
	await _settle()
	assert_eq(player.reserve.size(), 8)
	assert_eq(player.reserve[7], proposals[index])
	assert_eq(player.reserve.count(&"house"), 7)


func test_modal_isolation_restart_and_stale_commands() -> void:
	_seed_full_reserve()
	await _settle()
	var viewport: BoardViewport = _screen._viewport
	var end_turn: Button = _screen._construction.get_node("%EndTurn")
	var slot_button: Button = _screen._construction.get_slot_button(0)
	var camera: CameraController = viewport.get_node("Viewport/Camera")
	var turn: int = _engine.get_turn_id()
	var camera_start: Vector2 = camera.position
	var received: Array[int] = [0]
	var probe := _ViewportInputProbe.new()
	probe.received = received
	viewport.get_node("Viewport").add_child(probe)
	_motion(viewport.get_global_rect().end - Vector2(2, 2))
	viewport._process(0.5)
	assert_eq(camera.position, camera_start)
	_click_at(viewport.get_global_rect().position + Vector2(50, 50))
	_click(end_turn)
	_click(slot_button)
	_key(&"ui_cancel")
	assert_true(_acquisition.visible)
	assert_false(viewport.get_board_view().is_constructing())
	assert_eq(_engine.get_player_tiles(1).size(), 1)
	assert_eq(_engine.get_turn_id(), turn)
	assert_eq(received[0], 0)
	assert_eq(end_turn.get_focus_mode_with_override(), Control.FOCUS_NONE)

	_click(_offer_button(0))
	await _settle()
	_click(_replacement._slots.get_child(0))
	_motion(viewport.get_global_rect().end - Vector2(2, 2))
	viewport._process(0.5)
	_click(end_turn)
	_click_at(viewport.get_global_rect().position + Vector2(50, 50))
	assert_eq(received[0], 0)
	assert_eq(camera.position, camera_start)
	assert_eq(_engine.get_turn_id(), turn)
	assert_true(_replacement.visible)

	assert_true(_engine.restart_match())
	_replacement.replacement_requested.emit(1, turn, 0, 0)
	await _settle()
	assert_true(_acquisition.visible)
	assert_false(_replacement.visible)
	var restart_turn: int = _engine.get_turn_id()
	_acquisition.offer_requested.emit(1, turn, 0)
	_acquisition.offer_requested.emit(2, restart_turn, 0)
	assert_true(_acquisition.visible)
	assert_eq(_engine.get_player_reserve(1), [])
	_acquisition.get_node("%Skip").grab_focus()
	_key(&"ui_accept")
	await _settle()
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_false(end_turn.disabled)
	assert_true(slot_button.disabled)
	assert_true(viewport._propagate_input_event(InputEventMouseMotion.new()))
	_click(end_turn)
	await _settle()
	assert_eq(_engine.get_active_player_id(), 2)
	assert_eq(_acquisition.get_node("%Player").text, "Joueur 2")


func test_start_of_turn_victory_suppresses_acquisition_and_restart_reopens_it() -> void:
	_engine._config.victory_gold_threshold = 2
	await _settle()
	var skip: Button = _acquisition.get_node("%Skip")
	var end_turn: Button = _screen._construction.get_node("%EndTurn")
	for ignored: int in range(3):
		_click(skip)
		await _settle()
		_click(end_turn)
		await _settle()
	assert_eq(_engine.get_winner_id(), 1)
	assert_eq(_engine.get_acquisition_proposals(), [])
	assert_true(_screen._victory.visible)
	assert_false(_acquisition.visible)
	assert_false(_replacement.visible)
	_click(_screen._victory.get_node("%Restart"))
	await _settle()
	assert_false(_screen._victory.visible)
	assert_true(_acquisition.visible)
	assert_eq(_engine.get_player_reserve(1), [])
	assert_eq(_engine.get_active_player_id(), 1)


func test_imported_translations_switch_visible_text_and_fall_back_to_english() -> void:
	await _settle()
	assert_eq(_previous_locale, "fr")
	var translations: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations")
	assert_eq(translations.size(), 2)
	for path: String in translations:
		assert_true(ResourceLoader.exists(path))
	assert_true("fr" in TranslationServer.get_loaded_locales())
	assert_true("en" in TranslationServer.get_loaded_locales())
	assert_eq(ProjectSettings.get_setting("internationalization/locale/fallback"), "en")
	var original: Array[StringName] = _engine.get_acquisition_proposals()
	var csv := FileAccess.open("res://src/i18n/translations.csv", FileAccess.READ)
	csv.get_csv_line()
	while csv.get_position() < csv.get_length():
		var row: PackedStringArray = csv.get_csv_line()
		if row.size() != 3:
			assert_eq(row, PackedStringArray([""]))
			continue
		for locale: String in ["fr", "en", "ja"]:
			TranslationServer.set_locale(locale)
			assert_eq(TranslationServer.translate(row[0]), row[1] if locale == "fr" else row[2],
				"%s in %s" % [row[0], locale])
	for locale: String in ["fr", "en"]:
		TranslationServer.set_locale(locale)
		await _settle()
		assert_eq(_acquisition.get_node("%Player").text, "Joueur 1" if locale == "fr" else "Player 1")
		assert_eq(_acquisition.get_node("%Capacity").text, "Réserve (0/6)" if locale == "fr" else "Reserve (0/6)")
		for definition: TileDefinition in _engine.get_all_tile_definitions():
			assert_ne(TranslationServer.translate(definition.name_key), definition.name_key)
			if definition.has_description():
				assert_ne(TranslationServer.translate(definition.description_key), definition.description_key)
		for index: int in range(original.size()):
			_assert_offer(index, original[index])
	assert_eq(_engine.get_acquisition_proposals(), original)
	assert_eq(_engine.get_tile(Vector2i(0, 5)).definition_id, &"house")
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACQUISITION)


func _assert_offer(index: int, id: StringName) -> void:
	var offer: TileInformation = _offer_info(index)
	var definition: TileDefinition = _engine.get_tile_definition(id)
	assert_eq(offer._definition.id, id)
	assert_eq(offer._tile_name.text, definition.name_key)
	assert_eq(offer._illustration.texture.resource_path, definition.texture_path)
	assert_eq(offer._illustration.texture.get_size(), Vector2(128, 128))
	assert_eq(offer._illustration.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	if definition.production_gold > 0:
		assert_eq(offer._production_amounts.get_amount(ResourceType.Type.GOLD), definition.production_gold)
	var compatible: bool = _engine.is_definition_placeable_on_board(_engine.get_active_player_id(), id)
	assert_eq(_offer_outline(index), TileInformation.compatibility_color(compatible))
	assert_ne(_offer_card_border(index), TileInformation.compatibility_color(compatible))
	assert_false(offer.get_node("%AcquisitionRow").visible)
	assert_false(_offer_button(index).disabled)


func _offer_card_border(index: int) -> Color:
	var surface: PanelContainer = _acquisition._offers.get_child(index)
	return (surface.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color


func _offer_outline(index: int) -> Color:
	return _offer_info(index).get_illustration_outline_color()


func _offer_info(index: int) -> TileInformation:
	return _acquisition._offers.get_child(index).get_child(0).get_child(0)


func _offer_button(index: int) -> Button:
	return _acquisition._offers.get_child(index).get_child(0).get_child(1)


func _seeded_rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	return rng


func _seed_full_reserve() -> void:
	var player: PlayerState = _engine._players[1]
	for id: StringName in [&"house", &"house", &"straight_road", &"road_curve", &"road_end", &"road_end"]:
		player.add_to_reserve(id, _engine.get_reserve_capacity())


func _non_house_offer(offers: Array[StringName]) -> int:
	for index: int in range(offers.size()):
		if offers[index] != &"house":
			return index
	return -1


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _click(control: Control) -> void:
	_click_at(control.get_global_rect().get_center())


func _click_at(point: Vector2, double_click: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		event.double_click = double_click and pressed
		_tree.root.push_input(event, true)


func _motion(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	_tree.root.push_input(event, true)


func _key(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		_tree.root.push_input(event, true)


class _ViewportInputProbe extends Node:
	var received: Array[int]

	func _input(event: InputEvent) -> void:
		if event is InputEventMouse:
			received[0] += 1
