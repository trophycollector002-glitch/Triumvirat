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
var _end_turn: Button
var _restart: Button
var _panel_quit: Button
var _modal_quit: Button


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_open_match(MatchConfig.new(), 0.0)


func _open_match(config: MatchConfig, animation_scale: float, seed_value: int = -1, legacy_catalog: bool = false) -> void:
	_screen = _SCENE.instantiate() as MatchScreen
	_screen.match_config = config
	_screen.economy_animation_scale = animation_scale
	if seed_value >= 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		_screen._match.set_rng(rng)
	if legacy_catalog:
		var cat := TileCatalog.new()
		cat._definitions = {
			&"house": cat._definitions[&"house"],
			&"straight_road": cat._definitions[&"straight_road"],
			&"road_curve": cat._definitions[&"road_curve"],
			&"road_end": cat._definitions[&"road_end"],
			&"trading_post": cat._definitions[&"trading_post"],
			&"bank": cat._definitions[&"bank"],
		}
		cat._ordered_definitions = [
			cat._definitions[&"house"], cat._definitions[&"straight_road"],
			cat._definitions[&"road_curve"], cat._definitions[&"road_end"],
			cat._definitions[&"trading_post"], cat._definitions[&"bank"],
		]
		_screen._match._catalog = cat
	_tree.root.add_child(_screen)
	_engine = _screen._match
	_viewport = _screen.get_node("%BoardViewport")
	_board = _viewport.get_board_view()
	_hud = _screen.get_node("%MatchHud")
	_panel = _screen.get_node("%ConstructionPanel")
	_modal = _screen.get_node("%VictoryModal")
	_end_turn = _panel.get_node("%EndTurn")
	_restart = _modal.get_node("%Restart")
	_panel_quit = _panel.get_node("%QuitButton")
	_modal_quit = _modal.get_node("%QuitButton")


func after_each() -> void:
	if is_instance_valid(_screen):
		_screen.free()


func test_hud_and_reserve_sidebar_use_authoritative_initial_state() -> void:
	await _tree.process_frame
	_assert_hud(1, "Tour du joueur 1", 0, 0)
	assert_eq(_panel.get_building_id(), &"")
	assert_eq(_panel.get_selected_slot(), -1)
	assert_eq(_panel.get_node("%Title").text, "Réserve (0/6)")
	assert_eq(_panel.get_node("%PhaseLabel").text, "Phase d’acquisition")
	assert_true(_panel.get_node("%EmptySelection").visible)
	assert_false(_panel.get_node("%SelectedTileInfo").visible)
	assert_eq(_panel.get_slot_count(), 6)

	for i: int in range(6):
		var slot_btn: Button = _panel.get_slot_button(i)
		assert_not_null(slot_btn)
		assert_true(slot_btn.disabled)
		assert_null(slot_btn.icon)
		assert_true(slot_btn.text.contains("Vide"))

	assert_true(_end_turn.disabled)
	assert_true(_panel_quit.disabled)
	assert_eq(_panel_quit.text, "Quitter le jeu")
	assert_eq(_modal_quit.text, "Quitter le jeu")
	assert_false(_modal.visible)
	assert_true(_screen._acquisition.visible)
	assert_ne(_board.get_viewport(), _hud.get_viewport())
	assert_eq(_hud.get_viewport(), _panel.get_viewport())


func test_reserve_presentation_and_configurable_capacity() -> void:
	await _prepare_construction_fixture()
	assert_eq(_panel.get_node("%PhaseLabel").text, "Phase d’action")
	assert_false(_end_turn.disabled)
	assert_false(_panel_quit.disabled)
	assert_eq(_panel.get_node("%Title").text, "Réserve (4/6)")

	# Slots 0..3 are occupied, 4..5 are empty
	for i: int in range(4):
		var slot_btn: Button = _panel.get_slot_button(i)
		assert_false(slot_btn.disabled)
		assert_not_null(slot_btn.icon)
		assert_eq(slot_btn.text, "")
	for i: int in range(4, 6):
		var slot_btn: Button = _panel.get_slot_button(i)
		assert_true(slot_btn.disabled)
		assert_null(slot_btn.icon)
		assert_true(slot_btn.text.contains("Vide"))

	# Before selecting any slot: empty selection state
	assert_true(_panel.get_node("%EmptySelection").visible)
	assert_false(_panel.get_node("%SelectedTileInfo").visible)
	assert_false(_board.is_constructing())

	# Click slot 0 (House)
	var house_btn: Button = _panel.get_slot_button(0)
	_click_control(house_btn)
	await _tree.process_frame
	assert_eq(_panel.get_selected_slot(), 0)
	assert_eq(_panel.get_building_id(), &"house")
	assert_false(_panel.get_node("%EmptySelection").visible)
	assert_true(_panel.get_node("%SelectedTileInfo").visible)
	assert_eq(_panel.get_node("%SelectedTileInfo/%TileName").text, "TILE_HOUSE_NAME")
	# House has no description: description label must be hidden (D068)
	assert_false(_panel.get_node("%SelectedTileInfo/%Description").visible)
	assert_true(_board.is_constructing())


func test_optional_tile_descriptions_behavior() -> void:
	await _tree.process_frame
	# Verify initial basic tiles have no description, while economic tiles have descriptions (D068, D078)
	for id: StringName in [&"house", &"straight_road", &"road_curve", &"road_end"]:
		var def: TileDefinition = _engine.get_tile_definition(id)
		assert_true(def.is_valid_definition())
		assert_false(def.has_description())
		assert_eq(def.description_key, &"")

	for id: StringName in [&"trading_post", &"bank"]:
		var def: TileDefinition = _engine.get_tile_definition(id)
		assert_true(def.is_valid_definition())
		assert_true(def.has_description())
		assert_ne(def.description_key, &"")

	var info: TileInformation = _panel.get_node("%SelectedTileInfo")
	var desc_label: Label = info.get_node("%Description")

	# 1. Tile without description: hidden, empty text
	var house_def: TileDefinition = _engine.get_tile_definition(&"house")
	info.show_tile(house_def)
	assert_false(desc_label.visible, "Description label must be hidden when definition has no description")
	assert_eq(desc_label.text, "")

	# 2. Economic tile with description: visible, displays text
	var bank_def: TileDefinition = _engine.get_tile_definition(&"bank")
	info.show_tile(bank_def)
	assert_true(desc_label.visible, "Description label must be visible for bank")
	assert_eq(desc_label.text, "TILE_BANK_DESC")

	# 3. Switching back to tile without description does NOT retain previous description
	info.show_tile(house_def)
	assert_false(desc_label.visible, "Switching back to tile without description must hide description label")
	assert_eq(desc_label.text, "", "Switching back must clear description text without retaining stale content")


func test_direct_placement_activation_slot_switching_and_cancellation() -> void:
	await _prepare_construction_fixture()
	var turn: int = _engine.get_turn_id()

	# Click slot 1 (straight_road) -> immediate placement mode
	var slot_road: Button = _panel.get_slot_button(1)
	_click_control(slot_road)
	await _tree.process_frame
	assert_true(_board.is_constructing())
	assert_eq(_board.get_selected_slot(), 1)
	assert_eq(_board.get_selected_building_id(), &"straight_road")
	assert_eq(_board._selected_turn_id, turn)
	assert_eq(_board._selected_player_id, 1)

	# Switch candidate: click slot 2 (road_curve) -> immediate switch
	var slot_curve: Button = _panel.get_slot_button(2)
	_click_control(slot_curve)
	await _tree.process_frame
	assert_true(_board.is_constructing())
	assert_eq(_board.get_selected_slot(), 2)
	assert_eq(_board.get_selected_building_id(), &"road_curve")
	assert_true(_board._eligible.has(Vector2i(1, 5)))

	# Right-click cancels placement mode and clears selection
	_click_board(Vector2i(1, 5), MOUSE_BUTTON_RIGHT)
	await _tree.process_frame
	assert_false(_board.is_constructing())
	assert_eq(_panel.get_selected_slot(), -1)
	assert_true(_panel.get_node("%EmptySelection").visible)

	# Click slot 2 again, then press Escape
	_click_control(slot_curve)
	await _tree.process_frame
	assert_true(_board.is_constructing())
	var cancel_event := InputEventAction.new()
	cancel_event.action = &"ui_cancel"
	cancel_event.pressed = true
	_tree.root.push_input(cancel_event, true)
	await _tree.process_frame
	assert_false(_board.is_constructing())
	assert_eq(_panel.get_selected_slot(), -1)


func test_exact_slot_identity_and_duplicate_definitions() -> void:
	await _prepare_construction_fixture()
	var player: PlayerState = _engine._players[1]
	player.clear_reserve()
	player.add_to_reserve(&"house", 6)
	player.add_to_reserve(&"straight_road", 6)
	player.add_to_reserve(&"house", 6)
	_screen._refresh()
	await _tree.process_frame

	assert_eq(player.reserve, [&"house", &"straight_road", &"house"])
	assert_eq(_panel.get_node("%Title").text, "Réserve (3/6)")

	# Select the second House (slot index 2)
	var second_house_btn: Button = _panel.get_slot_button(2)
	_click_control(second_house_btn)
	await _tree.process_frame
	assert_eq(_panel.get_selected_slot(), 2)
	assert_eq(_board.get_selected_slot(), 2)
	assert_eq(_board.get_selected_building_id(), &"house")

	# Confirm placement at Vector2i(1, 5)
	_click_board(Vector2i(1, 5))
	await _tree.process_frame

	# Placement succeeded!
	assert_not_null(_engine.get_tile(Vector2i(1, 5)))
	# Exactly slot index 2 was removed! The resulting reserve must be [house, straight_road]
	assert_eq(player.reserve, [&"house", &"straight_road"])
	assert_eq(_panel.get_node("%Title").text, "Réserve (2/6)")
	# Consumed selection is cleared, not shifted!
	assert_eq(_panel.get_selected_slot(), -1)
	assert_true(_panel.get_node("%EmptySelection").visible)
	assert_false(_board.is_constructing())
	assert_eq(_panel.get_node("%Feedback").text, "Tuile placée.")


func test_road_network_construction_and_strict_connectivity_through_ui() -> void:
	await _prepare_construction_fixture()
	var player: PlayerState = _engine._players[1]
	player.clear_reserve()
	player.add_to_reserve(&"straight_road", 6) # East=road, West=road, North=grass, South=grass
	player.add_to_reserve(&"house", 6)         # All four edges grass
	player.add_to_reserve(&"road_curve", 6)    # East=road, South=road, North=grass, West=grass
	_screen._refresh()
	await _tree.process_frame

	# House at (0, 5) has Grass on East.
	# Straight road has Road on West. Placing straight_road at (1, 5) contacts Grass with Road -> INVALID!
	_click_control(_panel.get_slot_button(0)) # select straight_road
	await _tree.process_frame
	assert_true(_board.is_constructing())

	_click_board(Vector2i(1, 5))
	await _tree.process_frame
	assert_null(_engine.get_tile(Vector2i(1, 5)), "Incompatible road edge must not be placed")
	assert_eq(_panel.get_node("%Feedback").text, "Placement impossible sur cette case.")
	assert_eq(player.placement_allowance, 1, "Failed placement must preserve allowance")

	# Select house at slot 1 (all edges grass): compatible with House at (0, 5)!
	_click_control(_panel.get_slot_button(1))
	await _tree.process_frame
	_click_board(Vector2i(1, 5))
	await _tree.process_frame
	assert_not_null(_engine.get_tile(Vector2i(1, 5)), "Grass-to-grass house placement must succeed")
	assert_eq(player.placement_allowance, 0)
	assert_eq(_panel.get_node("%Feedback").text, "Tuile placée.")


func test_failed_placement_and_consultation_after_allowance_exhaustion() -> void:
	await _prepare_construction_fixture()
	# Slot 1 is straight_road. Cell (1, 5) is incompatible with straight_road (needs curve).
	var slot_road: Button = _panel.get_slot_button(1)
	_click_control(slot_road)
	await _tree.process_frame
	assert_true(_board.is_constructing())

	# Click invalid cell (1, 5)
	_click_board(Vector2i(1, 5))
	await _tree.process_frame
	# Preserves candidate, reserve, allowance, and board
	assert_null(_engine.get_tile(Vector2i(1, 5)))
	assert_true(_board.is_constructing())
	assert_eq(_panel.get_selected_slot(), 1)
	assert_eq(_engine.get_player(1).placement_allowance, 1)
	assert_eq(_panel.get_node("%Feedback").text, "Placement impossible sur cette case.")

	# Switch to curve (slot 2) and place legally
	var slot_curve: Button = _panel.get_slot_button(2)
	_click_control(slot_curve)
	await _tree.process_frame
	_click_board(Vector2i(1, 5))
	await _tree.process_frame
	assert_not_null(_engine.get_tile(Vector2i(1, 5)))
	assert_eq(_engine.get_player(1).placement_allowance, 0)
	assert_false(_board.is_constructing())
	assert_eq(_panel.get_selected_slot(), -1)

	# Allowance is now 0. Clicking remaining occupied slot 0 (House) enters CONSULTATION
	var slot_house: Button = _panel.get_slot_button(0)
	_click_control(slot_house)
	await _tree.process_frame
	assert_eq(_panel.get_selected_slot(), 0)
	assert_true(_panel.get_node("%SelectedTileInfo").visible)
	assert_false(_board.is_constructing())
	assert_true(_board._eligible.is_empty())
	assert_true(_panel.get_node("%Help").text.contains("épuisé") or _panel.get_node("%Help").text.contains("exhausted"))

	# Clicking board cells during consultation cannot place anything
	_click_board(Vector2i(2, 5))
	await _tree.process_frame
	assert_null(_engine.get_tile(Vector2i(2, 5)))
	assert_eq(_engine.get_player(1).placement_allowance, 0)


func test_double_click_protection_on_end_turn_button() -> void:
	await _prepare_construction_fixture()
	assert_eq(_engine.get_active_player_id(), 1)

	# First press ends turn for Player 1
	_click_control(_end_turn, false)
	await _tree.process_frame
	assert_eq(_engine.get_active_player_id(), 2, "First click must transition to Player 2")

	# Second rapid press with double_click flag is suppressed and must NOT end Player 2's turn
	_click_control(_end_turn, true)
	await _tree.process_frame
	assert_eq(_engine.get_active_player_id(), 2, "Double click must not advance Player 2's turn")


func test_complete_matches_and_restart_through_production_controls() -> void:
	_engine._config.victory_gold_threshold = 20
	await _tree.process_frame
	await _advance_five_rounds(true)
	_assert_victory(1, 20, 14, 6, 5)
	var terminal_token: int = _engine.get_turn_id()
	_click_control(_end_turn)
	_click_board(Vector2i(5, 4))
	await _tree.process_frame
	assert_eq(_engine.get_turn_id(), terminal_token)
	assert_null(_engine.get_tile(Vector2i(5, 4)))

	_click_control(_restart)
	await _tree.process_frame
	_assert_restart(terminal_token)

	_engine._config.victory_gold_threshold = 20
	await _advance_five_rounds(false)
	_assert_victory(2, 5, 20, 1, 6)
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

	# Select a slot and press Escape: must cancel construction, NOT invoke quit
	var slot_btn: Button = _panel.get_slot_button(0)
	_click_control(slot_btn)
	await _tree.process_frame
	assert_true(_board.is_constructing())
	var cancel_event := InputEventAction.new()
	cancel_event.action = &"ui_cancel"
	cancel_event.pressed = true
	_tree.root.push_input(cancel_event, true)
	await _tree.process_frame
	assert_false(_board.is_constructing())
	assert_eq(quit_count[0], 1, "Escape must not invoke quit handler")

	# Pressing Escape outside construction must not invoke quit
	_tree.root.push_input(cancel_event, true)
	await _tree.process_frame
	assert_eq(quit_count[0], 1, "Escape outside construction must not invoke quit handler")

	# Victory modal quit button
	_engine._config.victory_gold_threshold = 20
	await _advance_five_rounds(true)
	_assert_victory(1, 20, 14, 6, 5)
	assert_true(_modal.visible)
	_click_control(_modal_quit)
	await _tree.process_frame
	assert_eq(quit_count[0], 2, "Clicking modal quit button must invoke quit handler")
	assert_true(_modal.visible, "Quitting must not close or restart modal")
	assert_eq(_engine.get_winner_id(), 1, "Quitting must not reset winner")


func test_fresh_selection_required_for_multiple_allowances_and_stale_rejection() -> void:
	await _prepare_construction_fixture()
	var player: PlayerState = _engine._players[1]
	player.placement_allowance = 2
	_screen._refresh()
	await _tree.process_frame

	# Player has allowance 2 and 4 tiles in reserve: [house, straight_road, road_curve, road_end]
	# Select slot 0 (house)
	_click_control(_panel.get_slot_button(0))
	await _tree.process_frame
	assert_true(_board.is_constructing())
	assert_eq(_panel.get_selected_slot(), 0)

	# Place house at (1, 5)
	_click_board(Vector2i(1, 5))
	await _tree.process_frame
	assert_not_null(_engine.get_tile(Vector2i(1, 5)))
	assert_eq(player.placement_allowance, 1)

	# After first placement, selection is cleared and board is NOT constructing
	assert_false(_board.is_constructing())
	assert_eq(_panel.get_selected_slot(), -1)
	assert_true(_panel.get_node("%EmptySelection").visible)

	# Clicking board cells without a fresh selection does NOT place anything
	_click_board(Vector2i(2, 5))
	await _tree.process_frame
	assert_null(_engine.get_tile(Vector2i(2, 5)))
	assert_eq(player.placement_allowance, 1)

	# Make a fresh explicit selection: slot 1 (was road_curve, now at index 1 due to compaction)
	_click_control(_panel.get_slot_button(1))
	await _tree.process_frame
	assert_true(_board.is_constructing())
	assert_eq(_panel.get_selected_slot(), 1)
	var captured_rev: int = _board._selected_reserve_revision

	# Simulate a concurrent/external reserve mutation (increments revision)
	player.reserve_revision += 1

	# Now trying to place with stale revision is rejected
	_click_board(Vector2i(2, 5))
	await _tree.process_frame
	assert_null(_engine.get_tile(Vector2i(2, 5)))
	assert_eq(player.placement_allowance, 1)

	# Reselect slot to refresh revision to valid state
	_click_control(_panel.get_slot_button(1))
	await _tree.process_frame
	assert_true(_board.is_constructing())
	assert_ne(_board._selected_reserve_revision, captured_rev)

	# Now place second tile successfully
	_click_board(Vector2i(2, 5))
	await _tree.process_frame
	assert_not_null(_engine.get_tile(Vector2i(2, 5)))
	assert_eq(player.placement_allowance, 0)
	assert_false(_board.is_constructing())
	assert_eq(_panel.get_selected_slot(), -1)


func test_genuine_end_to_end_user_driven_match() -> void:
	# Start with a House offer so Player 1 can build with zero starting gold using legacy 6-definition fixture.
	_screen.free()
	_open_match(MatchConfig.new(), 0.0, 3, true)
	await _tree.process_frame
	# Turn 1: Player 1 in Acquisition phase via visible modal
	assert_true(_screen._acquisition.visible)
	assert_eq(_engine.get_active_player_id(), 1)
	assert_eq(_engine.get_player_reserve(1).size(), 0)

	# P1 chooses the House through the first visible offer button.
	assert_eq(_engine.get_draw_proposals()[0], &"house")
	var p1_offer_0: Button = _screen._acquisition._offers.get_child(0).get_child(0).get_child(1)
	_click_control(p1_offer_0)
	await _tree.process_frame

	# P1 in ACTIONS phase, tile in slot 0
	assert_false(_screen._acquisition.visible)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(_engine.get_player_reserve(1).size(), 1)
	assert_eq(_panel.get_node("%Title").text, "Réserve (1/6)")

	# P1 clicks slot 0 directly -> placement mode activates
	_click_control(_panel.get_slot_button(0))
	await _tree.process_frame
	assert_eq(_panel.get_selected_slot(), 0)
	assert_true(_board.is_constructing())

	# P1 places the House next to the starting tile through board input.
	assert_true(_board._eligible.has(Vector2i(1, 5)))
	_click_board(Vector2i(1, 5))
	await _tree.process_frame
	assert_false(_board.is_constructing())

	# P1 ends turn
	_click_control(_end_turn)
	await _tree.process_frame

	# Turn 2: Player 2 active in Acquisition phase
	assert_eq(_engine.get_active_player_id(), 2)
	assert_true(_screen._acquisition.visible)
	assert_eq(_engine.get_player_reserve(2).size(), 0)

	# Player 2 acquires first tile and banks it (accumulation without placing)
	var p2_offer_0: Button = _screen._acquisition._offers.get_child(0).get_child(0).get_child(1)
	_click_control(p2_offer_0)
	await _tree.process_frame
	assert_false(_screen._acquisition.visible)
	assert_eq(_engine.get_player_reserve(2).size(), 1)
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 1 turn again (Round 2)
	assert_eq(_engine.get_active_player_id(), 1)
	assert_eq(_engine.get_round_number(), 2)
	assert_true(_screen._acquisition.visible)

	# P1 skips acquisition this turn via %Skip button
	_click_control(_screen._acquisition.get_node("%Skip"))
	await _tree.process_frame
	assert_false(_screen._acquisition.visible)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 2 turn: acquire second tile (accumulation)
	assert_eq(_engine.get_active_player_id(), 2)
	var p2_offer_1: Button = _screen._acquisition._offers.get_child(0).get_child(0).get_child(1)
	_click_control(p2_offer_1)
	await _tree.process_frame
	assert_eq(_engine.get_player_reserve(2).size(), 2)
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 1 skips and ends turn
	_click_control(_screen._acquisition.get_node("%Skip"))
	await _tree.process_frame
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 2 acquires 3rd tile
	var p2_offer_2: Button = _screen._acquisition._offers.get_child(0).get_child(0).get_child(1)
	_click_control(p2_offer_2)
	await _tree.process_frame
	assert_eq(_engine.get_player_reserve(2).size(), 3)
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 1 skips and ends turn
	_click_control(_screen._acquisition.get_node("%Skip"))
	await _tree.process_frame
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 2 acquires 4th tile
	var p2_offer_3: Button = _screen._acquisition._offers.get_child(0).get_child(0).get_child(1)
	_click_control(p2_offer_3)
	await _tree.process_frame
	assert_eq(_engine.get_player_reserve(2).size(), 4)
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 1 skips and ends turn
	_click_control(_screen._acquisition.get_node("%Skip"))
	await _tree.process_frame
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 2 acquires 5th tile
	var p2_offer_4: Button = _screen._acquisition._offers.get_child(0).get_child(0).get_child(1)
	_click_control(p2_offer_4)
	await _tree.process_frame
	assert_eq(_engine.get_player_reserve(2).size(), 5)
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 1 skips and ends turn
	_click_control(_screen._acquisition.get_node("%Skip"))
	await _tree.process_frame
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 2 acquires 6th tile -> reserve reaches FULL capacity (6/6)!
	var p2_offer_5: Button = _screen._acquisition._offers.get_child(0).get_child(0).get_child(1)
	_click_control(p2_offer_5)
	await _tree.process_frame
	assert_eq(_engine.get_player_reserve(2).size(), 6)
	assert_true(_engine.is_reserve_full(2))
	_click_control(_end_turn)
	await _tree.process_frame

	# Player 1 skips and ends turn
	_click_control(_screen._acquisition.get_node("%Skip"))
	await _tree.process_frame
	_click_control(_end_turn)
	await _tree.process_frame

	# Now Player 2 starts turn with a FULL reserve (6/6)!
	assert_eq(_engine.get_active_player_id(), 2)
	assert_true(_screen._acquisition.visible)
	assert_true(_engine.is_reserve_full(2))

	# Player 2 clicks an offer button with full reserve -> opens ReplacementModal!
	var p2_full_offer: Button = _screen._acquisition._offers.get_child(0).get_child(0).get_child(1)
	_click_control(p2_full_offer)
	await _tree.process_frame
	assert_true(_screen._replacement.visible, "ReplacementModal must open when reserve is full")
	assert_false(_screen._acquisition.visible)

	# Click cancel in ReplacementModal -> returns to AcquisitionModal with same offers!
	_click_control(_screen._replacement._cancel)
	await _tree.process_frame
	assert_true(_screen._acquisition.visible)
	assert_false(_screen._replacement.visible)
	assert_eq(_engine.get_player_reserve(2).size(), 6)

	# Re-open ReplacementModal and confirm replacement of slot 0!
	p2_full_offer = _screen._acquisition._offers.get_child(0).get_child(0).get_child(1)
	_click_control(p2_full_offer)
	await _tree.process_frame
	assert_true(_screen._replacement.visible)
	_click_control(_screen._replacement._slots.get_child(0))
	await _tree.process_frame
	assert_false(_screen._replacement._confirm.disabled)
	_click_control(_screen._replacement._confirm)
	await _tree.process_frame

	# Replacement complete! Transition to ACTIONS phase
	assert_false(_screen._replacement.visible)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(_engine.get_player_reserve(2).size(), 6)


func test_complete_animated_economy_match_through_player_input() -> void:
	_screen.free()
	var config := MatchConfig.new()
	assert_eq(config.victory_gold_threshold, 100)
	config.victory_gold_threshold = 20
	config.reserve_capacity = 1
	config.proposal_count = 6
	_open_match(config, 1.0, 428, true)
	await _tree.process_frame
	var house := Vector2i(0, 5)
	var extra_house := Vector2i(1, 5)
	var post := Vector2i(2, 5)
	var road := Vector2i(2, 6)
	var bank := Vector2i(0, 4)
	assert_eq(_engine.get_player(1).gold, 0)
	assert_eq(_engine.get_player(2).gold, 0)
	assert_eq(_engine.get_all_tile_definitions().size(), 6)

	await _choose_economic_offer(&"house")
	_click_control(_panel.get_slot_button(0))
	_click_board(extra_house)
	assert_not_null(_engine.get_tile(extra_house))
	assert_eq(_resource_pops(), [])
	_click_control(_end_turn)
	var production: Tween = _screen._economy_tween
	production.pause()
	_assert_pop(0, house, "+1")
	assert_eq(_engine.get_player(1).gold, 2)
	assert_eq(_screen._displayed_gold, 0)
	await _tree.process_frame
	assert_false(_screen._acquisition.visible)
	assert_false(_modal.visible)
	assert_true(_end_turn.disabled)
	assert_false(_hud.get_node("%PlayerOne/Content/Progress/ForecastProgress").visible)
	production.custom_step(MatchScreen.PRODUCTION_INTERVAL + 0.01)
	assert_eq(_screen._displayed_gold, 1)
	_assert_pop(1, extra_house, "+1")
	_assert_hud(1, "Tour du joueur 1", 1, 0)
	production.custom_step(2.0)
	await _tree.process_frame
	assert_true(_screen._acquisition.visible)
	assert_eq(_engine.get_active_player_id(), 2)

	await _choose_economic_offer(&"house")
	await _end_animated_turn()
	await _skip_economic_draw()
	await _end_animated_turn()
	await _choose_economic_offer(&"road_end", true)
	assert_eq(_engine.get_player_reserve(2), [&"road_end"])
	await _end_animated_turn()

	assert_eq(_engine.get_player(1).gold, 4)
	await _choose_economic_offer(&"trading_post")
	assert_eq(_engine.get_player(1).gold, 4, "Drawing is free")
	_click_control(_panel.get_slot_button(0))
	_click_board(house)
	assert_eq(_resource_pops(), [], "Rejected construction is silent")
	_click_board(post)
	assert_not_null(_engine.get_tile(post))
	assert_false(_engine.is_tile_condition_met(post))
	assert_eq(_engine.get_player(1).gold, 0)
	_assert_pop(0, post, "-4")
	var spending: Tween = _screen._economy_tween
	spending.pause()
	assert_eq(_screen._displayed_gold, 4)
	spending.custom_step(MatchScreen.SPENDING_COUNT_DURATION * 0.5)
	assert_eq(_screen._displayed_gold, 2)
	assert_eq(_hud.get_node("%PlayerOne/Content/Progress").value, 2.0)
	_screen._refresh()
	_assert_hud(3, "Tour du joueur 1", 2, 2)
	spending.custom_step(1.0)
	_assert_hud(3, "Tour du joueur 1", 0, 2)

	_click_control(_end_turn)
	production = _screen._economy_tween
	production.pause()
	assert_eq(_engine.get_resolution_result().gain_records.size(), 2)
	production.custom_step(0.30)
	_assert_pop(0, post, "-4")
	_assert_pop(1, house, "+1")
	_assert_pop(2, extra_house, "+1")
	assert_eq(_resource_pops().size(), 3, "Disconnected Trading Post produces no gain pop")
	production.custom_step(2.0)
	await _tree.process_frame
	await _skip_economic_draw()
	await _end_animated_turn()

	await _choose_economic_offer(&"straight_road")
	_click_control(_panel.get_slot_button(0))
	_click_board(road)
	assert_null(_engine.get_tile(road))
	_click_board(road, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(_board.get_selected_orientation(), 1)
	_click_board(road)
	assert_not_null(_engine.get_tile(road))
	assert_true(_engine.is_tile_condition_met(post))
	assert_eq(_resource_pops(), [])
	_click_control(_end_turn)
	production = _screen._economy_tween
	production.pause()
	production.custom_step(0.49)
	_assert_pop(2, post, "+3")
	production.custom_step(2.0)
	await _tree.process_frame
	await _skip_economic_draw()
	await _end_animated_turn()
	await _skip_economic_draw()
	await _end_animated_turn()
	await _skip_economic_draw()
	await _end_animated_turn()

	assert_eq(_engine.get_player(1).gold, 12)
	await _choose_economic_offer(&"bank")
	_click_control(_panel.get_slot_button(0))
	_click_board(bank)
	_assert_pop(0, bank, "-8")
	assert_eq(_engine.get_player(1).gold, 4)
	var interrupted_spending: Tween = _screen._economy_tween
	_click_control(_end_turn)
	production = _screen._economy_tween
	production.pause()
	assert_false(interrupted_spending.is_valid())
	assert_eq(_screen._displayed_gold, 4, "Resolution starts from the actual post-spend balance")
	_assert_pop(0, bank, "-8")
	assert_eq(_engine.get_tile(bank).periodic_cycle_progress, 1)
	assert_eq(_engine.get_resolution_result().gain_records.size(), 3)
	production.custom_step(2.0)
	await _tree.process_frame
	await _skip_economic_draw()
	await _end_animated_turn()
	await _skip_economic_draw()
	await _end_animated_turn()
	assert_eq(_engine.get_tile(bank).periodic_cycle_progress, 2)
	await _skip_economic_draw()
	await _end_animated_turn()
	await _choose_economic_offer(&"road_curve")
	_click_control(_panel.get_slot_button(0))
	assert_true(_board.is_constructing())

	var winning_turn: int = _engine.get_turn_id()
	_click_control(_end_turn)
	production = _screen._economy_tween
	production.pause()
	var result := _engine.get_resolution_result()
	assert_eq(result.starting_gold, 14)
	assert_eq(result.resulting_gold, 20)
	assert_eq(result.gain_records.back().gain, 1, "Rounded credited interest differs from the rate")
	assert_eq(_engine.get_winner_id(), 1)
	assert_eq(_engine.get_tile(bank).periodic_cycle_progress, 0)
	var rng_state: int = _engine._rng.state
	await _tree.process_frame
	assert_false(_modal.visible)
	assert_false(_screen._acquisition.visible)
	assert_false(_screen._replacement.visible)
	assert_false(_viewport.input_blocked)
	assert_eq(_panel.get_slot_count(), 1)
	assert_true(_panel.get_slot_button(0).disabled)
	assert_not_null(_panel.get_slot_button(0).icon)
	assert_eq(_panel.get_selected_slot(), -1)
	_click_control(_panel.get_slot_button(0))
	assert_eq(_panel.get_selected_slot(), -1)
	_click_board(bank)
	assert_eq(_board.get_inspected_cell(), bank)
	assert_true(_panel.is_inspecting_board())
	assert_eq(_panel._inspected_tile.periodic_cycle_progress, 0)
	_click_board(Vector2i(11, 5))
	assert_eq(_board.get_inspected_cell(), Vector2i(11, 5))
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	_tree.root.push_input(cancel)
	assert_eq(_board.get_inspected_cell(), BoardView.NO_CELL)
	_click_board(house, MOUSE_BUTTON_WHEEL_UP)
	assert_true(_viewport._camera.zoom.x > 1.0)
	var offset_before: Vector2 = _viewport._camera.position
	_viewport._camera.scroll_at(Vector2(_viewport.size.x - 1.0, 100.0), 0.1)
	assert_true(_viewport._camera.position.x > offset_before.x)
	assert_eq(_resource_pops()[0].source_cell, house)
	_click_control(_end_turn)
	_press_rotation_key()
	_screen._on_end_turn_requested()
	assert_false(_panel.select_slot(0))
	assert_false(_board.select_reserve_slot(0))
	assert_false(_board.rotate_selection(1))
	assert_false(_engine.resolve_draw_skip(1, winning_turn))
	assert_false(_engine.resolve_draw_pick(1, winning_turn, 0))
	assert_false(_engine.resolve_acquisition_replace(1, winning_turn, 0, 0))
	assert_false(_engine.try_place_from_reserve(1, winning_turn, Vector2i(3, 5), 0, _engine.get_reserve_revision(1)))
	assert_null(_engine.begin_turn_resolution(winning_turn))
	assert_eq(_engine.get_turn_id(), winning_turn)
	assert_eq(_engine.get_player(1).gold, 20)
	assert_eq(_engine.get_player(2).gold, 7)
	assert_eq(_engine.get_player_reserve(1), [&"road_curve"])
	assert_eq(_engine._rng.state, rng_state)
	production.custom_step(0.73)
	_assert_pop(0, house, "+1")
	_assert_pop(1, extra_house, "+1")
	_assert_pop(2, post, "+3")
	_assert_pop(3, bank, "+1")
	assert_eq(_screen._displayed_gold, 19)
	assert_eq(_hud.get_node("%PlayerOne/Content/Progress").value, 19.0)
	assert_false(_modal.visible)
	production.custom_step(0.30)
	assert_eq(_screen._displayed_gold, 20)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.RESOLUTION)
	production.custom_step(1.0)
	await _tree.process_frame
	_assert_victory(1, 20, 7, 5, 1)
	assert_false(_engine.complete_turn_resolution(winning_turn))
	_click_control(_restart)
	await _tree.process_frame
	_assert_restart(winning_turn)
	assert_eq(_viewport._camera.zoom, Vector2.ONE)
	assert_eq(_resource_pops(), [])
	await _skip_economic_draw()
	var quit_calls: Array[int] = []
	_screen.quit_handler = func() -> void: quit_calls.append(1)
	_click_control(_panel_quit)
	assert_eq(quit_calls, [1])


func test_economy_timeline_is_bounded_and_cancelled_on_match_reset_and_destruction() -> void:
	_screen.economy_animation_scale = 1.0
	await _skip_economic_draw()
	var player: PlayerState = _engine._players[1]
	player.gold = 1000000000
	_engine._config.victory_gold_threshold = ProductionService.MAX_TREASURY
	for index: int in range(1, 80):
		var coords := Vector2i(index % 12, floori(index / 12.0))
		if _engine.get_tile(coords) == null:
			var tile := TileInstance.new(&"house", 1, coords)
			tile.placement_sequence = index + 2
			assert_true(_engine._board.place_tile(tile))
	var bank := TileInstance.new(&"bank", 1, Vector2i(8, 8))
	bank.periodic_cycle_progress = 2
	assert_true(_engine._board.place_tile(bank))
	_click_control(_end_turn)
	var timeline: Tween = _screen._economy_tween
	timeline.pause()
	assert_true(_engine.get_resolution_result().gain_records.size() > 75)
	var previous: int = _screen._displayed_gold
	for _sample: int in range(14):
		timeline.custom_step(0.1)
		assert_true(_screen._displayed_gold >= previous)
		assert_true(_screen._displayed_gold <= _engine.get_player(1).gold)
		previous = _screen._displayed_gold
	assert_true(previous > 1040000000)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.RESOLUTION)
	timeline.custom_step(0.051)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.DRAW)
	assert_eq(_screen._displayed_gold, _engine.get_player(1).gold)
	await _tree.process_frame

	await _skip_economic_draw()
	_click_control(_end_turn)
	timeline = _screen._economy_tween
	timeline.pause()
	assert_true(_engine.restart_match())
	assert_false(timeline.is_valid())
	await _tree.process_frame
	assert_eq(_resource_pops(), [])
	assert_eq(_engine.get_player(1).gold, 0)
	assert_true(_screen._acquisition.visible)
	await _skip_economic_draw()
	_click_control(_end_turn)
	timeline = _screen._economy_tween
	timeline.pause()
	var turn_id: int = _engine.get_turn_id()
	_screen.free()
	assert_false(timeline.is_valid())
	await _tree.process_frame
	assert_eq(_engine.get_turn_id(), turn_id)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.RESOLUTION)


func _pick_draw_offer(definition_id: StringName) -> void:
	await _tree.process_frame
	await _tree.process_frame
	var index: int = _engine.get_draw_proposals().find(definition_id)
	assert_true(index >= 0, "Proposals must contain %s" % definition_id)
	if index < 0:
		return
	var card: PanelContainer = _screen._acquisition._offers.get_child(index)
	var btn: Button = card.get_child(0).get_child(1)
	btn.emit_signal(&"pressed")
	await _tree.process_frame
	await _tree.process_frame
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)


func _skip_draw_turn() -> void:
	await _tree.process_frame
	await _tree.process_frame
	if _screen._acquisition.visible:
		_screen._acquisition._skip.emit_signal(&"pressed")
		await _tree.process_frame
		await _tree.process_frame


func test_complete_user_driven_integration_with_merchants_and_all_nine_definitions() -> void:
	_screen.free()
	var config := MatchConfig.new()
	config.victory_gold_threshold = 20
	config.reserve_capacity = 2
	config.proposal_count = 9
	_open_match(config, 0.0, 777, false)
	await _tree.process_frame

	# 1. Verify all eleven production definitions are registered
	assert_eq(_engine.get_all_tile_definitions().size(), 11)
	for id: StringName in [
		&"house", &"straight_road", &"road_curve", &"road_end",
		&"trading_post", &"bank", &"general_market", &"materials_merchant", &"merchants_guild",
		&"barracks", &"church"
	]:
		assert_true(_engine.has_tile_definition(id), "Must register %s" % id)

	# --- Round 1, Turn 1 (P1): Free draw and free house construction ---
	await _pick_draw_offer(&"house")
	assert_eq(_engine.get_player_reserve(1), [&"house"])
	_click_control(_panel.get_slot_button(0))
	await _tree.process_frame
	_click_board(Vector2i(0, 4))
	await _tree.process_frame
	assert_not_null(_engine.get_tile(Vector2i(0, 4)))
	_click_control(_end_turn)
	await _tree.process_frame

	# --- Round 1, Turn 2 (P2): Skip draw and end turn ---
	await _skip_draw_turn()
	_click_control(_end_turn)
	await _tree.process_frame

	# --- Round 2, Turn 1 (P1): Second house (earn income to afford 4g merchant) ---
	assert_eq(_engine.get_player(1).gold, 2)
	await _pick_draw_offer(&"house")
	_click_control(_panel.get_slot_button(0))
	await _tree.process_frame
	_click_board(Vector2i(0, 6))
	await _tree.process_frame
	assert_not_null(_engine.get_tile(Vector2i(0, 6)))
	_click_control(_end_turn)
	await _tree.process_frame

	# --- Round 2, Turn 2 (P2): Skip draw and end turn ---
	await _skip_draw_turn()
	_click_control(_end_turn)
	await _tree.process_frame

	# --- Round 3, Turn 1 (P1): Road rotation and placement ---
	assert_eq(_engine.get_player(1).gold, 5) # 2 + 3 = 5 gold
	await _pick_draw_offer(&"straight_road")
	_click_control(_panel.get_slot_button(0))
	await _tree.process_frame
	# Rotate road to orientation 1 (North-South)
	_click_control(_panel.get_node("%SelectedTileInfo/%RotateClockwise"))
	await _tree.process_frame
	assert_eq(_board.get_selected_orientation(), 1)
	# Place road at (1, 5) adjacent to starting house (0, 5)
	_click_board(Vector2i(1, 5))
	await _tree.process_frame
	assert_not_null(_engine.get_tile(Vector2i(1, 5)))
	_click_control(_end_turn)
	await _tree.process_frame

	# --- Round 3, Turn 2 (P2): Skip draw and end turn ---
	await _skip_draw_turn()
	_click_control(_end_turn)
	await _tree.process_frame

	# --- Round 4, Turn 1 (P1): Draw and place General Market (paid 4g), then consult offers ---
	assert_eq(_engine.get_player(1).gold, 8) # 5 + 3 = 8 gold (can afford 4g placement!)
	await _pick_draw_offer(&"general_market")
	_click_control(_panel.get_slot_button(0))
	await _tree.process_frame
	# Place General Market at (1, 4) touching North of road at (1, 5)
	_click_board(Vector2i(1, 4))
	await _tree.process_frame
	assert_not_null(_engine.get_tile(Vector2i(1, 4)))
	assert_eq(_engine.get_player(1).gold, 4, "4g deducted for General Market construction")
	assert_true(_engine.is_tile_condition_met(Vector2i(1, 4)), "General Market must be road-connected")
	assert_eq(_board.get_merchant_indicator_state(Vector2i(1, 4)), BoardView.MerchantIndicatorState.READY)

	# Inspect General Market via board click outside construction mode
	_click_board(Vector2i(1, 4))
	await _tree.process_frame
	assert_true(_panel.is_inspecting_board())

	var consult_btn: Button = _panel.get_node("%SelectedTileInfo/%ConsultOffersButton")
	assert_true(consult_btn.visible)
	assert_false(consult_btn.disabled)

	# Open commercial modal
	_click_control(consult_btn)
	await _tree.process_frame
	assert_true(_screen._merchant_modal.visible)
	assert_eq(_screen._merchant_modal.get_node("%Offers").get_child_count(), 3)

	# Purchase first affordable offer if available, or close
	var m_offers: HBoxContainer = _screen._merchant_modal.get_node("%Offers")
	var purchased_something: bool = false
	for card_node: PanelContainer in m_offers.get_children():
		var btn: Button = card_node.get_child(0).get_child(-1)
		if not btn.disabled:
			_click_control(btn)
			await _tree.process_frame
			purchased_something = true
			break

	if not purchased_something:
		_click_control(_screen._merchant_modal.get_node("%CloseButton"))
		await _tree.process_frame

	_click_control(_end_turn)
	await _tree.process_frame

	# --- Round 4, Turn 2 (P2): Skip draw and end turn ---
	await _skip_draw_turn()
	_click_control(_end_turn)
	await _tree.process_frame

	# --- Round 5, Turn 1 (P1): Allowance reset, full-reserve replacement cancel & confirm ---
	assert_eq(_board.get_merchant_indicator_state(Vector2i(1, 4)), BoardView.MerchantIndicatorState.READY)

	# Fill reserve up to capacity (2 items)
	if _engine.get_player_reserve(1).size() < 2:
		await _pick_draw_offer(&"house")
	else:
		await _skip_draw_turn()

	# Inspect General Market and open modal with full reserve
	_click_board(Vector2i(1, 4))
	await _tree.process_frame
	_click_control(_panel.get_node("%SelectedTileInfo/%ConsultOffersButton"))
	await _tree.process_frame

	m_offers = _screen._merchant_modal.get_node("%Offers")
	for card_node: PanelContainer in m_offers.get_children():
		var btn: Button = card_node.get_child(0).get_child(-1)
		if not btn.disabled:
			_click_control(btn)
			await _tree.process_frame
			break

	if _screen._merchant_modal.is_in_replacement_view():
		# Cancel replacement -> returns to offers view without mutation
		_click_control(_screen._merchant_modal.get_node("%CancelReplacement"))
		await _tree.process_frame
		assert_false(_screen._merchant_modal.is_in_replacement_view())
		assert_true(_screen._merchant_modal.visible)

		# Now re-enter and confirm replacement
		for card_node: PanelContainer in m_offers.get_children():
			var btn: Button = card_node.get_child(0).get_child(-1)
			if not btn.disabled:
				_click_control(btn)
				await _tree.process_frame
				break
		if _screen._merchant_modal.is_in_replacement_view():
			var slot_btn: Button = _screen._merchant_modal.get_node("%ReplacementSlots").get_child(0)
			slot_btn.button_pressed = true
			slot_btn.emit_signal(&"pressed")
			await _tree.process_frame
			_click_control(_screen._merchant_modal.get_node("%ConfirmReplacement"))
			await _tree.process_frame
			assert_false(_screen._merchant_modal.visible)
	else:
		_click_control(_screen._merchant_modal.get_node("%CloseButton"))
		await _tree.process_frame

	_click_control(_end_turn)
	await _tree.process_frame

	# P2 skips
	await _skip_draw_turn()
	_click_control(_end_turn)
	await _tree.process_frame

	# Advance rounds until victory threshold is reached
	var safety_turns: int = 20
	while _engine.get_state() == MatchController.State.PLAYER_TURN and safety_turns > 0:
		safety_turns -= 1
		await _skip_draw_turn()
		if _engine.get_state() == MatchController.State.PLAYER_TURN:
			_click_control(_end_turn)
			await _tree.process_frame

	# Assert victory
	assert_eq(_engine.get_state(), MatchController.State.MATCH_OVER)
	assert_true(_modal.visible)
	assert_eq(_engine.get_winner_id(), 1)

	# Test restart from victory screen
	_click_control(_restart)
	await _tree.process_frame
	_assert_restart(1)

	# Test quit handler
	await _skip_draw_turn()
	var quit_called: Array[int] = []
	_screen.quit_handler = func() -> void: quit_called.append(1)
	_click_control(_panel_quit)
	await _tree.process_frame
	assert_eq(quit_called.size(), 1, "Quit button must trigger quit handler")


func test_zero_income_turn_completes_without_feedback_delay() -> void:
	_screen.economy_animation_scale = 1.0
	await _skip_economic_draw()
	_engine._players[1].gold = ProductionService.MAX_TREASURY
	_click_control(_end_turn)
	assert_eq(_engine.get_state(), MatchController.State.MATCH_OVER)
	assert_null(_screen._economy_tween)
	assert_eq(_resource_pops(), [])
	await _tree.process_frame
	assert_true(_modal.visible)


func _choose_economic_offer(definition_id: StringName, replace: bool = false) -> void:
	var index: int = _engine.get_draw_proposals().find(definition_id)
	assert_true(index >= 0, "Round %d must offer %s" % [_engine.get_round_number(), definition_id])
	if index < 0:
		return
	var offer: Button = _screen._acquisition._offers.get_child(index).get_child(0).get_child(1)
	_click_control(offer)
	await _tree.process_frame
	if replace:
		assert_true(_screen._replacement.visible)
		_click_control(_screen._replacement._slots.get_child(0))
		_click_control(_screen._replacement._confirm)
		await _tree.process_frame
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
	assert_eq(_engine.get_player_reserve(_engine.get_active_player_id()), [definition_id])


func _skip_economic_draw() -> void:
	await _tree.process_frame
	_click_control(_screen._acquisition._skip)
	await _tree.process_frame
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)


func _end_animated_turn() -> void:
	_click_control(_end_turn)
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.RESOLUTION)
	var animation: Tween = _screen._economy_tween
	animation.pause()
	animation.custom_step(2.0)
	await _tree.process_frame
	assert_true(_screen._acquisition.visible)


func _resource_pops() -> Array[ResourcePop]:
	var pops: Array[ResourcePop] = []
	for child: Node in _board.get_children():
		if child is ResourcePop and child.visible:
			pops.append(child)
	return pops


func _assert_pop(index: int, cell: Vector2i, amount: String) -> void:
	var pops := _resource_pops()
	assert_true(index < pops.size(), "Expected %s pop at %s" % [amount, cell])
	if index < pops.size():
		assert_eq(pops[index].source_cell, cell)
		assert_eq(pops[index].text, amount)
		assert_eq(pops[index].mouse_filter, Control.MOUSE_FILTER_IGNORE)
		assert_eq(pops[index].get_parent(), _board)


func test_rotation_shortcuts_update_preview_and_sidebar_in_place() -> void:
	await _prepare_construction_fixture()
	var player := _engine.get_player(1)
	var house := MatchConfig.new().get_initial_house_coords(1)
	var north := house + Vector2i.UP
	var east := house + Vector2i.RIGHT
	var info: TileInformation = _panel.get_node("%SelectedTileInfo")
	var clockwise: Button = info.get_node("%RotateClockwise")
	var counterclockwise: Button = info.get_node("%RotateCounterclockwise")
	var illustration: TextureRect = info.get_node("%Illustration")
	_click_control(_panel.get_slot_button(_find_slot_for_def(1, &"house")))
	assert_false(clockwise.is_visible_in_tree())
	_press_rotation_key()
	_click_board(east, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(_board.get_selected_orientation(), 0)

	var straight_slot := _find_slot_for_def(1, &"straight_road")
	_click_control(_panel.get_slot_button(straight_slot))
	await _tree.process_frame
	assert_true(clockwise.is_visible_in_tree())
	var east_local := (Vector2(east) + Vector2(0.5, 0.5)) * BoardView.CELL_SIZE
	_board.update_preview(_board.get_global_transform_with_canvas() * east_local)
	assert_true(_board._eligible.has(north))
	assert_false(_board._eligible.has(east))
	assert_eq(_board._preview_diagnostics.mismatched_directions, [TileDefinition.Direction.WEST])
	_press_rotation_key()
	assert_eq(_board.get_selected_orientation(), 1)
	assert_true(illustration.texture.resource_path.ends_with("straight_road_90.png"))
	assert_eq(_board._preview_cell, east)
	assert_true(_board._preview_diagnostics.is_valid)
	assert_true(_board._get_mismatch_segments().is_empty())
	assert_true(_board._eligible.has(east))
	assert_false(_board._eligible.has(north))
	_press_rotation_key(false, true)
	assert_eq(_board.get_selected_orientation(), 1, "Keyboard echo must not rotate")
	_press_rotation_key(true)
	assert_eq(_board.get_selected_orientation(), 0)
	_click_control(clockwise)
	assert_eq(_board.get_selected_orientation(), 1)
	_click_control(counterclockwise)
	assert_eq(_board.get_selected_orientation(), 0)
	_click_at(clockwise.get_global_rect().get_center(), false, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(_board.get_selected_orientation(), 0, "Sidebar wheel must not rotate")
	_click_board(east, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(_board.get_selected_orientation(), 1)
	_click_board(east, MOUSE_BUTTON_WHEEL_DOWN)
	assert_eq(_board.get_selected_orientation(), 0)
	_click_board(east, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(_engine.get_player(1).gold, player.gold)
	assert_eq(_engine.get_player(1).placement_allowance, player.placement_allowance)
	assert_eq(_engine.get_player_reserve(1), player.reserve)
	assert_eq(_engine.get_reserve_revision(1), player.reserve_revision)
	_click_board(east, MOUSE_BUTTON_RIGHT)
	assert_false(_board.is_constructing())
	assert_eq(_board.get_selected_orientation(), 0)

	_click_control(_panel.get_slot_button(_find_slot_for_def(1, &"road_curve")))
	_press_rotation_key(true)
	assert_eq(_board.get_selected_orientation(), 3)
	_click_board(east, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(_board.get_selected_orientation(), 0)
	_press_rotation_key()
	_click_control(_panel.get_slot_button(straight_slot))
	assert_eq(_board.get_selected_orientation(), 0)
	_press_rotation_key()
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	_tree.root.push_input(cancel)
	assert_false(_board.is_constructing())
	assert_eq(_board.get_selected_orientation(), 0)

	_click_control(_panel.get_slot_button(straight_slot))
	_press_rotation_key()
	_click_board(east)
	var placed := _engine.get_tile(east)
	assert_not_null(placed)
	if placed != null:
		assert_eq(placed.orientation, 1)
	assert_false(_board.is_constructing())
	assert_eq(_board.get_selected_orientation(), 0)
	assert_true(_engine.end_turn(_engine.get_turn_id()))
	await _tree.process_frame
	assert_true(_screen._acquisition.visible)
	_press_rotation_key()
	_click_board(east, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(_board.get_selected_orientation(), 0)
	assert_false(clockwise.is_visible_in_tree())


func _press_rotation_key(shift: bool = false, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_R
	event.pressed = true
	event.shift_pressed = shift
	event.echo = echo
	_tree.root.push_input(event)


func _advance_five_rounds(both_build: bool) -> void:
	var p1_gold_start: Array[int] = [0, 2, 5, 9, 14]
	var p2_gold_start: Array[int] = [0, 2, 5, 9, 14]
	for round_index: int in range(5):
		await _prepare_construction_fixture()
		assert_eq(_engine.get_active_player_id(), 1)
		assert_eq(_engine.get_round_number(), round_index + 1)
		var expected_gold: int = p1_gold_start[round_index] if both_build else round_index
		assert_eq(_engine.get_player(1).gold, expected_gold)
		if both_build:
			var slot_house_p1: int = _find_slot_for_def(1, &"house")
			assert_true(slot_house_p1 >= 0)
			_click_control(_panel.get_slot_button(slot_house_p1))
			await _tree.process_frame
			_click_board(Vector2i(round_index + 1, 5))
			await _tree.process_frame
		_click_control(_end_turn)
		await _tree.process_frame

		if both_build and round_index == 4:
			# P1 reached 20 gold upon resolution of Round 5 Turn 1 -> Victory!
			break

		assert_eq(_engine.get_active_player_id(), 2)
		assert_eq(_engine.get_player(2).gold, p2_gold_start[round_index])
		await _prepare_construction_fixture()
		var slot_house_p2: int = _find_slot_for_def(2, &"house")
		assert_true(slot_house_p2 >= 0)
		_click_control(_panel.get_slot_button(slot_house_p2))
		await _tree.process_frame
		_click_board(Vector2i(10 - round_index, 5))
		await _tree.process_frame
		_click_control(_end_turn)
		await _tree.process_frame


func _find_slot_for_def(player_id: int, def_id: StringName) -> int:
	var reserve: Array[StringName] = _engine.get_player_reserve(player_id)
	return reserve.find(def_id)


func _assert_hud(round_number: int, turn: String, p1_gold: int, p2_gold: int) -> void:
	var threshold: int = _engine.get_victory_gold_threshold()
	assert_eq(_hud.get_node("%RoundLabel").text, "Manche %d" % round_number)
	assert_eq(_hud.get_node("%TurnLabel").text, turn)
	var p1_bal: String = _hud.get_node("%PlayerOne/Content/Row/Balance").text
	var p2_bal: String = _hud.get_node("%PlayerTwo/Content/Row/Balance").text
	assert_true(p1_bal.begins_with("%d / %d or" % [p1_gold, threshold]), "P1 balance %s" % p1_bal)
	assert_true(p2_bal.begins_with("%d / %d or" % [p2_gold, threshold]), "P2 balance %s" % p2_bal)


func _assert_victory(winner: int, p1_gold: int, p2_gold: int, p1_tiles: int, p2_tiles: int) -> void:
	var threshold: int = _engine.get_victory_gold_threshold()
	_assert_hud(_engine.get_round_number(), "Partie terminée", p1_gold, p2_gold)
	assert_true(_modal.visible)
	assert_eq(_modal.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(_modal.get_node("%WinnerTitle").text, "Victoire du joueur %d" % winner)
	assert_eq(_modal.get_node("%WinnerGold").text, "%d or" % (p1_gold if winner == 1 else p2_gold))
	assert_eq(_modal.get_node("%FinalRound").text, "Manche %d" % _engine.get_round_number())
	assert_eq(_modal.get_node("%WinnerColor").color, _engine.get_player(winner).color)
	assert_eq(_engine.get_winner_id(), winner)
	assert_eq(_engine.get_player_tiles(1).size(), p1_tiles)
	assert_eq(_engine.get_player_tiles(2).size(), p2_tiles)
	assert_true(_end_turn.disabled)
	var card: String = "%PlayerOne" if winner == 1 else "%PlayerTwo"
	var progress: ProgressBar = _hud.get_node(card + "/Content/Progress")
	assert_eq(progress.value, float(threshold))
	assert_eq(progress.max_value, float(threshold))


func _assert_restart(old_turn: int) -> void:
	_assert_hud(1, "Tour du joueur 1", 0, 0)
	assert_ne(_engine.get_turn_id(), old_turn)
	assert_eq(_engine.get_winner_id(), 0)
	assert_eq(_engine.get_player_tiles(1).size(), 1)
	assert_eq(_engine.get_player_tiles(2).size(), 1)
	assert_eq(_engine.get_tile(Vector2i(0, 5)).owner_id, 1)
	assert_eq(_engine.get_tile(Vector2i(11, 5)).owner_id, 2)
	assert_false(_modal.visible)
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
	var pid: int = _engine.get_active_player_id()
	var player: PlayerState = _engine._players[pid]
	for def_id: StringName in [&"house", &"straight_road", &"road_curve", &"road_end"]:
		if def_id not in player.reserve and player.reserve.size() < _engine.get_reserve_capacity():
			player.add_to_reserve(def_id, _engine.get_reserve_capacity())
	await _tree.process_frame
	_click_control(_screen._acquisition.get_node("%Skip"))
	await _tree.process_frame
	assert_eq(_engine.get_turn_phase(), MatchController.TurnPhase.ACTIONS)
