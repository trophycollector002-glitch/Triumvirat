extends "res://tests/test_case.gd"

## Automated Layout Regression Suite for I08-P02-F02:
## Verifies that the compact TileInformation and fixed HUD layout fit completely within
## the logical 1920x1080 viewport across all representative states without scrolling.

const MatchScreenScript = preload("res://src/scenes/match/match.gd")
const MatchScene = preload("res://src/scenes/match/match.tscn")
const MatchConfigScript = preload("res://src/core/match_config.gd")

var _screen: Control
var _tree: SceneTree


func _setup() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_tree.root.size = Vector2i(1920, 1080)
	_screen = MatchScene.instantiate()
	_screen.custom_minimum_size = Vector2(1920, 1080)
	_tree.root.add_child(_screen)

	var config := MatchConfig.new()
	config.enable_provinces = true
	config.board_width = 12
	config.board_height = 12
	_screen._match.initialize_match(config)

	await _tree.process_frame


func _teardown() -> void:
	if is_instance_valid(_screen):
		if _screen.get_parent() != null:
			_screen.get_parent().remove_child(_screen)
		_screen.queue_free()
	_screen = null
	await _tree.process_frame


func test_no_scroll_containers_in_gameplay_sidebar() -> void:
	await _setup()

	var panel: Control = _screen.get_node("%ConstructionPanel")
	assert_not_null(panel)

	# Verify explicitly that NO ScrollContainer exists in ConstructionPanel or its subtree
	var scroll_containers: Array[Node] = []
	_find_nodes_of_type(panel, "ScrollContainer", scroll_containers)
	assert_true(
		scroll_containers.is_empty(),
		"Sidebar must not contain any ScrollContainer (scrolling is explicitly rejected, Section 3)"
	)

	await _teardown()


func test_1080p_hud_and_buttons_complete_containment_across_all_states() -> void:
	await _setup()

	var hud: Control = _screen.get_node("%MatchHud")
	var panel: Control = _screen.get_node("%ConstructionPanel")
	var viewport: Control = _screen.get_node("%BoardViewport")
	var quit_btn: Button = panel.get_node("%QuitButton")
	var end_turn: Button = panel.get_node("%EndTurn")
	var card: Control = panel.get_node("Sidebar/Card")
	var tile_info: TileInformation = panel.get_node("%SelectedTileInfo")
	var engine: MatchController = _screen._match
	var board: BoardState = engine.get_board()
	var catalog: TileCatalog = engine.get_catalog()

	# Define representative states per Section 8
	var state_names: Array[String] = [
		"Empty selection",
		"House in reserve",
		"Placed House",
		"Barracks in reserve",
		"Placed Barracks with sufficient resources",
		"Placed Barracks with insufficient resources",
		"Barracks during initial activation delay",
		"Barracks on cooldown",
		"Opponent Barracks",
		"Damaged building (integrity 1/3)",
		"Bank",
		"Merchant",
		"Rotatable road in reserve",
		"Province inspection",
	]

	for state_idx in range(state_names.size()):
		var state_name: String = state_names[state_idx]
		_apply_test_state(state_idx, panel, engine, board, catalog)
		await _tree.process_frame

		# 1. Complete HUD containment
		var hud_rect: Rect2 = hud.get_global_rect()
		assert_true(hud_rect.position.y >= 0.0, "[%s] HUD must start at or below top edge" % state_name)
		assert_true(hud_rect.end.y <= 140.0, "[%s] HUD must remain within top 140px" % state_name)
		assert_true(hud.visible, "[%s] HUD must be visible" % state_name)

		# Both player information areas visible
		var p1_box: Control = hud.get_node("%PlayerOne")
		var p2_box: Control = hud.get_node("%PlayerTwo")
		assert_true(p1_box.is_visible_in_tree(), "[%s] P1 HUD must be visible" % state_name)
		assert_true(p2_box.is_visible_in_tree(), "[%s] P2 HUD must be visible" % state_name)

		# 2. Panel height containment
		var panel_rect: Rect2 = panel.get_global_rect()
		assert_true(
			panel_rect.end.y <= 1080.0 + 1.0,
			"[%s] ConstructionPanel must not overflow 1080p screen (got bottom %.1f)" % [state_name, panel_rect.end.y]
		)

		# 3. QuitButton and EndTurn complete visibility
		var quit_rect: Rect2 = quit_btn.get_global_rect()
		assert_true(
			quit_rect.end.y <= 1080.0,
			"[%s] QuitButton bottom must be <= 1080px (got %.1f)" % [state_name, quit_rect.end.y]
		)
		assert_true(
			quit_rect.position.y >= 1000.0,
			"[%s] QuitButton top must be >= 1000px (got %.1f)" % [state_name, quit_rect.position.y]
		)

		var end_turn_rect: Rect2 = end_turn.get_global_rect()
		assert_true(
			end_turn_rect.end.y <= quit_rect.position.y,
			"[%s] EndTurn must sit above QuitButton (got EndTurn bottom %.1f <= Quit top %.1f)" % [state_name, end_turn_rect.end.y, quit_rect.position.y]
		)

		# 4. Reserve grid visibility
		var grid: GridContainer = panel.get_node("%ReserveGrid")
		assert_true(grid.is_visible_in_tree(), "[%s] Reserve grid must be visible" % state_name)
		for slot_idx in range(panel.get_slot_count()):
			var btn: Button = panel.get_slot_button(slot_idx)
			assert_true(btn.is_visible_in_tree(), "[%s] Slot %d must be visible" % [state_name, slot_idx])
			assert_true(btn.size.y > 50.0, "[%s] Slot %d must have comfortable hit size" % [state_name, slot_idx])

		# 5. Stable board viewport bounds
		var vp_rect: Rect2 = viewport.get_global_rect()
		assert_true(vp_rect.size.x >= 1400.0, "[%s] Board viewport width must remain stable >= 1400" % state_name)
		assert_true(vp_rect.size.y >= 940.0, "[%s] Board viewport height must remain stable >= 940" % state_name)

	await _teardown()


func test_detail_panel_tab_availability_and_smart_defaults() -> void:
	await _setup()

	var panel: Control = _screen.get_node("%ConstructionPanel")
	var tile_info: TileInformation = panel.get_node("%SelectedTileInfo")
	var engine: MatchController = _screen._match
	var board: BoardState = engine.get_board()
	var catalog: TileCatalog = engine.get_catalog()

	# Case 1: Reserve House -> Tabs: Construction, Defense. Default: Construction.
	engine._players[1].clear_reserve()
	engine._players[1].add_to_reserve(&"house", 6)
	_screen._refresh()
	panel.select_slot(0)
	await _tree.process_frame

	assert_eq(tile_info.get_active_tab(), TileInformation.TAB_CONSTRUCTION)
	assert_true(tile_info.get_available_tabs().has(TileInformation.TAB_CONSTRUCTION))
	assert_true(tile_info.get_available_tabs().has(TileInformation.TAB_DEFENSE))
	assert_false(tile_info.get_available_tabs().has(TileInformation.TAB_ATTACK))
	assert_false(tile_info.get_available_tabs().has(TileInformation.TAB_SPECIAL))

	# Case 2: Placed Barracks -> Tabs: Construction, Defense, Attack. Default: Attack (D181).
	var barracks_tile := TileInstance.new(&"barracks", 1, Vector2i(2, 5), 0)
	barracks_tile.physical_integrity = 3
	barracks_tile.offensive_cooldown_turns = 0
	board.place_tile(barracks_tile)
	panel.show_inspected_tile(barracks_tile, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)
	await _tree.process_frame

	assert_eq(tile_info.get_active_tab(), TileInformation.TAB_ATTACK, "Placed Barracks must default to Attack tab")
	assert_true(tile_info.get_available_tabs().has(TileInformation.TAB_ATTACK))
	assert_true(tile_info.get_available_tabs().has(TileInformation.TAB_CONSTRUCTION))
	assert_true(tile_info.get_available_tabs().has(TileInformation.TAB_DEFENSE))

	# Case 3: Placed Merchant -> Default: Special.
	var merchant_tile := TileInstance.new(&"general_market", 1, Vector2i(3, 5), 0)
	merchant_tile.physical_integrity = 1
	board.place_tile(merchant_tile)
	panel.show_inspected_tile(merchant_tile, catalog.get_definition(&"general_market"), true, "Joueur 1", Color.RED, true, true)
	await _tree.process_frame

	assert_eq(tile_info.get_active_tab(), TileInformation.TAB_SPECIAL, "Placed Merchant must default to Special tab")
	assert_true(tile_info.get_available_tabs().has(TileInformation.TAB_SPECIAL))

	await _teardown()


func test_tab_switching_preserves_card_and_sidebar_dimensions() -> void:
	await _setup()

	var panel: Control = _screen.get_node("%ConstructionPanel")
	var card: Control = panel.get_node("Sidebar/Card")
	var tile_info: TileInformation = panel.get_node("%SelectedTileInfo")
	var engine: MatchController = _screen._match
	var board: BoardState = engine.get_board()
	var catalog: TileCatalog = engine.get_catalog()

	var barracks_tile := TileInstance.new(&"barracks", 1, Vector2i(2, 5), 0)
	barracks_tile.physical_integrity = 3
	barracks_tile.offensive_cooldown_turns = 0
	board.place_tile(barracks_tile)
	panel.show_inspected_tile(barracks_tile, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)
	await _tree.process_frame

	# Initial state: Attack tab
	tile_info.select_tab(TileInformation.TAB_ATTACK)
	await _tree.process_frame
	var card_height_attack: float = card.size.y
	var panel_height_attack: float = panel.size.y

	# Switch to Construction tab
	tile_info.select_tab(TileInformation.TAB_CONSTRUCTION)
	await _tree.process_frame
	var card_height_construction: float = card.size.y
	var panel_height_construction: float = panel.size.y

	assert_true(
		absf(card_height_attack - card_height_construction) <= 2.0,
		"Card height must remain stable between Attack (%.1f) and Construction (%.1f)" % [card_height_attack, card_height_construction]
	)
	assert_true(
		absf(panel_height_attack - panel_height_construction) <= 2.0,
		"Panel height must remain stable between Attack (%.1f) and Construction (%.1f)" % [panel_height_attack, panel_height_construction]
	)

	# Switch to Defense tab
	tile_info.select_tab(TileInformation.TAB_DEFENSE)
	await _tree.process_frame
	var card_height_defense: float = card.size.y
	var panel_height_defense: float = panel.size.y

	assert_true(
		absf(card_height_attack - card_height_defense) <= 2.0,
		"Card height must remain stable between Attack (%.1f) and Defense (%.1f)" % [card_height_attack, card_height_defense]
	)
	assert_true(
		absf(panel_height_attack - panel_height_defense) <= 2.0,
		"Panel height must remain stable between Attack (%.1f) and Defense (%.1f)" % [panel_height_attack, panel_height_defense]
	)

	await _teardown()


func test_persistent_attack_action_accessible_across_all_tabs() -> void:
	await _setup()

	var panel: Control = _screen.get_node("%ConstructionPanel")
	var tile_info: TileInformation = panel.get_node("%SelectedTileInfo")
	var attack_btn: Button = tile_info.get_node("%AttackButton")
	var engine: MatchController = _screen._match
	var board: BoardState = engine.get_board()
	var catalog: TileCatalog = engine.get_catalog()

	var barracks_tile := TileInstance.new(&"barracks", 1, Vector2i(2, 5), 0)
	barracks_tile.physical_integrity = 3
	barracks_tile.offensive_cooldown_turns = 0
	board.place_tile(barracks_tile)
	panel.show_inspected_tile(barracks_tile, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)
	await _tree.process_frame

	# Attack button must be visible on Attack tab
	tile_info.select_tab(TileInformation.TAB_ATTACK)
	await _tree.process_frame
	assert_true(attack_btn.is_visible_in_tree(), "Attack button must be visible on Attack tab")
	assert_false(attack_btn.disabled, "Attack button must be enabled with 10 Military")

	# Attack button must REMAIN visible and enabled on Construction tab (Section 5.8)
	tile_info.select_tab(TileInformation.TAB_CONSTRUCTION)
	await _tree.process_frame
	assert_true(attack_btn.is_visible_in_tree(), "Attack button must remain visible on Construction tab")
	assert_false(attack_btn.disabled, "Attack button must remain enabled on Construction tab")

	# Attack button must REMAIN visible and enabled on Defense tab (Section 5.8)
	tile_info.select_tab(TileInformation.TAB_DEFENSE)
	await _tree.process_frame
	assert_true(attack_btn.is_visible_in_tree(), "Attack button must remain visible on Defense tab")
	assert_false(attack_btn.disabled, "Attack button must remain enabled on Defense tab")

	await _teardown()


func test_same_tile_refresh_preserves_active_tab_and_switching_tiles_updates_default() -> void:
	await _setup()

	var panel: Control = _screen.get_node("%ConstructionPanel")
	var tile_info: TileInformation = panel.get_node("%SelectedTileInfo")
	var engine: MatchController = _screen._match
	var board: BoardState = engine.get_board()
	var catalog: TileCatalog = engine.get_catalog()

	var barracks_tile := TileInstance.new(&"barracks", 1, Vector2i(2, 5), 0)
	barracks_tile.physical_integrity = 3
	barracks_tile.offensive_cooldown_turns = 0
	board.place_tile(barracks_tile)

	panel.show_inspected_tile(barracks_tile, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)
	await _tree.process_frame
	assert_eq(tile_info.get_active_tab(), TileInformation.TAB_ATTACK)

	# Player manually switches to Defense tab
	tile_info.select_tab(TileInformation.TAB_DEFENSE)
	await _tree.process_frame
	assert_eq(tile_info.get_active_tab(), TileInformation.TAB_DEFENSE)

	# Ordinary state refresh of the same tile (e.g. cooldown or resources change)
	panel.show_inspected_tile(barracks_tile, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)
	await _tree.process_frame
	assert_eq(tile_info.get_active_tab(), TileInformation.TAB_DEFENSE, "Same-tile refresh must preserve active tab")

	# Switching to a different tile (House) resets to smart default
	var house_tile := TileInstance.new(&"house", 1, Vector2i(0, 5), 0)
	panel.show_inspected_tile(house_tile, catalog.get_definition(&"house"), true, "Joueur 1", Color.RED, true, true)
	await _tree.process_frame
	assert_eq(tile_info.get_active_tab(), TileInformation.TAB_CONSTRUCTION, "Selecting different tile must select smart default")

	await _teardown()


func test_french_and_english_localization_layout_stability() -> void:
	await _setup()

	var panel: Control = _screen.get_node("%ConstructionPanel")
	var quit_btn: Button = panel.get_node("%QuitButton")
	var engine: MatchController = _screen._match
	var board: BoardState = engine.get_board()
	var catalog: TileCatalog = engine.get_catalog()

	var barracks_tile := TileInstance.new(&"barracks", 1, Vector2i(2, 5), 0)
	barracks_tile.physical_integrity = 3
	barracks_tile.offensive_cooldown_turns = 0
	board.place_tile(barracks_tile)
	panel.show_inspected_tile(barracks_tile, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)

	# French
	TranslationServer.set_locale("fr")
	_screen.propagate_notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
	for i in range(3):
		await _tree.process_frame

	var quit_fr_rect: Rect2 = quit_btn.get_global_rect()
	assert_true(quit_fr_rect.end.y <= 1080.0, "French: QuitButton bottom must be <= 1080 (got %.1f)" % quit_fr_rect.end.y)
	assert_true(panel.get_global_rect().end.y <= 1080.0, "French: Panel bottom must be <= 1080")

	# English
	TranslationServer.set_locale("en")
	_screen.propagate_notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
	for i in range(3):
		await _tree.process_frame

	var quit_en_rect: Rect2 = quit_btn.get_global_rect()
	assert_true(quit_en_rect.end.y <= 1080.0, "English: QuitButton bottom must be <= 1080 (got %.1f)" % quit_en_rect.end.y)
	assert_true(panel.get_global_rect().end.y <= 1080.0, "English: Panel bottom must be <= 1080")

	# Restore French
	TranslationServer.set_locale("fr")
	_screen.propagate_notification(Node.NOTIFICATION_TRANSLATION_CHANGED)

	await _teardown()


func _find_nodes_of_type(node: Node, type_name: String, results: Array[Node]) -> void:
	if node.get_class() == type_name:
		results.append(node)
	for child in node.get_children():
		_find_nodes_of_type(child, type_name, results)


func _apply_test_state(state_idx: int, panel: Control, engine: MatchController, board: BoardState, catalog: TileCatalog) -> void:
	match state_idx:
		0: # Empty selection
			panel.clear_selection()
		1: # House in reserve
			engine._players[1].clear_reserve()
			engine._players[1].add_to_reserve(&"house", 6)
			_screen._refresh()
			panel.select_slot(0)
		2: # Placed House
			var h := TileInstance.new(&"house", 1, Vector2i(1, 5), 0)
			h.physical_integrity = 1
			board.place_tile(h)
			panel.show_inspected_tile(h, catalog.get_definition(&"house"), true, "Joueur 1", Color.RED, true, true)
		3: # Barracks in reserve
			engine._players[1].clear_reserve()
			engine._players[1].add_to_reserve(&"barracks", 6)
			_screen._refresh()
			panel.select_slot(0)
		4: # Placed Barracks with sufficient resources
			var b := TileInstance.new(&"barracks", 1, Vector2i(2, 5), 0)
			b.physical_integrity = 3
			b.offensive_cooldown_turns = 0
			board.place_tile(b)
			engine._players[1].military = 10
			panel.show_inspected_tile(b, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)
		5: # Placed Barracks with insufficient resources
			var b := TileInstance.new(&"barracks", 1, Vector2i(2, 5), 0)
			b.physical_integrity = 3
			b.offensive_cooldown_turns = 0
			board.place_tile(b)
			engine._players[1].military = 2
			panel.show_inspected_tile(b, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)
		6: # Barracks during initial activation delay
			var b := TileInstance.new(&"barracks", 1, Vector2i(2, 5), 0)
			b.physical_integrity = 3
			b.offensive_cooldown_turns = 1
			board.place_tile(b)
			panel.show_inspected_tile(b, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)
		7: # Barracks on cooldown
			var b := TileInstance.new(&"barracks", 1, Vector2i(2, 5), 0)
			b.physical_integrity = 3
			b.offensive_cooldown_turns = 2
			board.place_tile(b)
			panel.show_inspected_tile(b, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)
		8: # Opponent Barracks
			var b := TileInstance.new(&"barracks", 2, Vector2i(10, 5), 0)
			b.physical_integrity = 3
			board.place_tile(b)
			panel.show_inspected_tile(b, catalog.get_definition(&"barracks"), true, "Joueur 2", Color.BLUE, false, false)
		9: # Damaged building (integrity 1/3)
			var b := TileInstance.new(&"barracks", 1, Vector2i(2, 5), 0)
			b.physical_integrity = 1
			board.place_tile(b)
			panel.show_inspected_tile(b, catalog.get_definition(&"barracks"), true, "Joueur 1", Color.RED, true, true)
		10: # Bank
			var bank := TileInstance.new(&"bank", 1, Vector2i(3, 5), 0)
			bank.physical_integrity = 2
			bank.periodic_cycle_progress = 1
			board.place_tile(bank)
			panel.show_inspected_tile(bank, catalog.get_definition(&"bank"), true, "Joueur 1", Color.RED, true, true)
		11: # Merchant
			var m := TileInstance.new(&"general_market", 1, Vector2i(4, 5), 0)
			m.physical_integrity = 1
			m.purchase_allowance = 1
			board.place_tile(m)
			panel.show_inspected_tile(m, catalog.get_definition(&"general_market"), true, "Joueur 1", Color.RED, true, true)
		12: # Rotatable road in reserve
			engine._players[1].clear_reserve()
			engine._players[1].add_to_reserve(&"straight_road", 6)
			_screen._refresh()
			panel.select_slot(0)
		13: # Province inspection
			var p_def: ProvinceDefinition = engine.get_province_map().get_province_by_id(&"west_haven")
			var p_st: ProvinceState = engine.get_province_state(&"west_haven")
			panel.show_inspected_province(p_def, p_st, Color.RED, Color.BLUE)
