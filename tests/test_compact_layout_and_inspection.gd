extends "res://tests/test_case.gd"

const MATCH_SCENE := preload("res://src/scenes/match/match.tscn")

var _tree: SceneTree
var _screen: MatchScreen
var _panel: ConstructionPanel
var _card: PanelContainer
var _info: TileInformation
var _engine: MatchController
var _previous_locale: String
var _previous_size: Vector2i


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_previous_locale = TranslationServer.get_locale()
	_previous_size = _tree.root.size
	_tree.root.size = Vector2i(1920, 1080)
	_screen = MATCH_SCENE.instantiate() as MatchScreen
	_tree.root.add_child(_screen)
	_engine = _screen._match
	_panel = _screen.get_node("%ConstructionPanel")
	_card = _panel.get_node("Sidebar/Card")
	_info = _panel.get_node("%SelectedTileInfo")
	await _settle()


func after_each() -> void:
	_screen.free()
	_tree.root.size = _previous_size
	TranslationServer.set_locale(_previous_locale)


func test_fixed_sidebar_geometry_in_both_languages_and_window_sizes() -> void:
	_skip_draft()
	var player: PlayerState = _engine._players[1]
	player.gold = 10
	for id: StringName in [&"house", &"straight_road", &"barracks", &"bank", &"general_market", &"church"]:
		player.add_to_reserve(id, 6)
	var house := _place(&"house", Vector2i(1, 5))
	var barracks := _place(&"barracks", Vector2i(2, 5))
	var opponent := _place(&"barracks", Vector2i(10, 5), 2)
	var bank := _place(&"bank", Vector2i(3, 5))
	var merchant := _place(&"general_market", Vector2i(4, 5))
	assert_not_null(house)
	barracks.physical_integrity = 2
	bank.periodic_cycle_progress = 2
	merchant.purchase_allowance = 1
	_screen._refresh()

	for physical_size: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		_tree.root.size = physical_size
		for locale: String in ["fr", "en"]:
			TranslationServer.set_locale(locale)
			_panel.clear_selection()
			await _settle()
			var logical := Rect2(Vector2.ZERO, Vector2(1920, 1080))
			assert_eq(_tree.root.size, physical_size)
			assert_eq(_screen.size, logical.size, "Canvas-items stretch retains the logical reference")
			var board_rect: Rect2 = _screen.get_node("%BoardViewport").get_global_rect()
			_assert_hud(logical, board_rect, "Empty selection")
			for slot: int in range(6):
				_panel.select_slot(slot)
				await _assert_tabs_fit(logical, board_rect, "Reserve slot %d" % slot)
			_screen._board.cancel_construction()
			await _settle()
			for tile: TileInstance in [house, barracks, opponent, bank, merchant]:
				assert_true(_screen._board.inspect_cell(tile.grid_coords))
				await _assert_tabs_fit(logical, board_rect, String(tile.definition_id))
			var province_map: ProvinceMap = _engine.get_province_map()
			var province: ProvinceDefinition = province_map.get_province_at(Vector2i(0, 5))
			assert_not_null(province)
			_screen._on_province_inspected(province.id)
			await _settle()
			_assert_hud(logical, board_rect, "Province")
			_assert_containment(_card, _card.get_global_rect(), "Province")


func test_draft_and_merchant_share_cards_and_keep_actions_aligned() -> void:
	var draft: AcquisitionModal = preload("res://src/scenes/match/acquisition_modal.tscn").instantiate()
	var shop: MerchantModal = preload("res://src/scenes/match/merchant_modal.tscn").instantiate()
	_screen.add_child(draft)
	_screen.add_child(shop)
	var catalog: TileCatalog = _engine.get_catalog()
	var house: TileDefinition = catalog.get_definition(&"house")
	var barracks: TileDefinition = catalog.get_definition(&"barracks")
	var bank: TileDefinition = catalog.get_definition(&"bank")
	var offers: Array[TileDefinition] = [house, barracks, bank]
	var compatible: Array[bool] = [true, false, true]
	var player: PlayerState = _engine._players[1]
	player.gold = house.purchase_price

	for physical_size: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		_tree.root.size = physical_size
		for locale: String in ["fr", "en"]:
			TranslationServer.set_locale(locale)
			draft.present(player, _engine.get_turn_id(), 6, offers, compatible)
			draft.open()
			await _settle()
			await _assert_offers(draft.get_node("%Offers"), false, offers, compatible)
			draft.hide()

			var definition: TileDefinition = catalog.get_definition(&"general_market")
			shop.present(Vector2i(0, 5), definition, player, _engine.get_turn_id(),
				_engine.get_match_generation(), player.reserve_revision, offers, compatible, [], 6)
			shop.open()
			await _settle()
			await _assert_offers(shop.get_node("%Offers"), true, offers, compatible)
			shop.close()


func test_placed_barracks_readiness_damage_and_tab_refresh() -> void:
	_skip_draft()
	var player: PlayerState = _engine._players[1]
	player.military = 8
	var barracks := _place(&"barracks", Vector2i(1, 5))
	barracks.physical_integrity = 2
	barracks.offensive_cooldown_turns = 1
	barracks.has_initial_attack_delay = true
	_screen._refresh()
	await _settle()
	assert_true(_screen._board.inspect_cell(barracks.grid_coords))
	await _settle()
	assert_true(_info.get_node("%Province").visible)
	assert_false(_info.get_node("%Costs").visible)
	assert_false(_info.get_node("%Orientation").visible)
	assert_false(_info.has_node("%ResistanceValue"))
	assert_false(_info.has_node("%FervorValue"))
	assert_true(_info.get_node("%IntegrityGauge").is_visible_in_tree())
	assert_true(_info.get_node("%FervorGauge").is_visible_in_tree())
	var def_data: Dictionary = _info.get_defense_gauge_data()
	assert_eq(def_data.current, 2)
	assert_eq(def_data.maximum, 3)
	assert_eq(def_data.segments_total, 3)
	assert_eq(def_data.segments_filled, 2)
	assert_eq(def_data.segments_empty, 1)
	assert_eq(_info.get_node("%IntegrityGauge").tooltip_text, "Défense : 2/3")
	var def: TileDefinition = _engine.get_tile_definition(&"barracks")
	for stat: Array in [["%PowerStat", def.offensive_power], ["%RangeStat", def.offensive_range],
			["%CooldownStat", def.offensive_cooldown_turns], ["%ActivationStat", def.offensive_cost_military]]:
		assert_eq(_info.get_node(stat[0]).text, str(stat[1]))
	assert_eq(_info._production_amounts.get_amount(ResourceType.Type.MILITARY), def.production_military)
	assert_eq(_info._production_amounts.get_node("Res_military/Icon").texture.resource_path,
		ResourceType.get_icon_path(ResourceType.Type.MILITARY))
	var attack: Button = _info.get_node("%AttackButton")
	var status: Label = _info.get_node("%AbilityStatusLabel")
	assert_true(attack.disabled)
	assert_eq(status.text, tr(&"CARD_INITIAL_DELAY"))
	var board_revision: int = _engine.get_board_revision()
	var turn_id: int = _engine.get_turn_id()
	_info.get_node("%DetailsTab").pressed.emit()
	barracks.has_initial_attack_delay = false
	barracks.offensive_cooldown_turns = 2
	_screen._refresh()
	await _settle()
	assert_eq(_info.get_active_tab(), TileInformation.TAB_DETAILS)
	assert_true(_info.get_node("%RangeDiagram").is_visible_in_tree())
	assert_eq(status.text, tr(&"CARD_COOLDOWN_LEFT").format({"turns": 2}))
	assert_true(attack.disabled)
	barracks.offensive_cooldown_turns = 0
	player.military = 2
	_screen._refresh()
	assert_eq(status.text, tr(&"STATUS_INSUFFICIENT_MILITARY"))
	assert_true(attack.disabled)
	player.military = 8
	_screen._refresh()
	assert_eq(status.text, tr(&"STATUS_READY"))
	assert_false(attack.disabled)
	assert_eq(_engine.get_turn_id(), turn_id)
	assert_eq(_engine.get_board_revision(), board_revision)
	assert_eq(player.military, 8)
	assert_eq(_screen._board.get_inspected_cell(), barracks.grid_coords)
	var opponent := _place(&"barracks", Vector2i(10, 5), 2)
	player.military = 0
	_engine._players[2].military = 9
	assert_true(_screen._board.inspect_cell(opponent.grid_coords))
	assert_eq(_info.get_active_tab(), TileInformation.TAB_INFORMATION)
	assert_true(_info.get_node("%Offense").visible)
	assert_false(attack.visible)
	assert_eq(status.text, tr(&"STATUS_READY"), "An opponent uses their own treasury")
	player.military = 8
	_engine._players[2].military = 0
	_screen._refresh()
	assert_eq(status.text, tr(&"STATUS_INSUFFICIENT_MILITARY"))
	assert_ne((_card.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color, BoardView.PLACEMENT_VALID)
	assert_ne((_card.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color, BoardView.PLACEMENT_INVALID)


func test_reserve_outline_separates_orientation_affordability_and_selection() -> void:
	_skip_draft()
	await _settle()
	var player: PlayerState = _engine._players[1]
	player.add_to_reserve(&"straight_road", 6)
	player.add_to_reserve(&"barracks", 6)
	_engine._board._tiles.clear()
	_place(&"trading_post", Vector2i(1, 0))
	_place(&"house", Vector2i(2, 1), 2)
	_place(&"straight_road", Vector2i(1, 2), 2, 1)
	_place(&"straight_road", Vector2i(0, 1), 2, 1)
	_screen._refresh()
	assert_true(_panel.select_slot(0))
	assert_true(_info.get_node("%RotateClockwise").visible)
	assert_eq(_info.get_node("%RotateClockwise").text, "")
	assert_eq((_panel.get_slot_button(0).get_theme_stylebox(&"normal") as StyleBoxFlat).border_color,
		BoardView.PLACEMENT_VALID, "Reserve keeps all orientations")
	assert_eq(_info.get_illustration_outline_color(), BoardView.PLACEMENT_INVALID)
	assert_ne((_card.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color, BoardView.PLACEMENT_INVALID)
	assert_true(_screen._on_rotation_requested(1))
	assert_eq(_info.get_illustration_outline_color(), BoardView.PLACEMENT_VALID)
	assert_ne((_card.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color, BoardView.PLACEMENT_VALID)
	assert_eq(_panel.get_node("%Feedback").text, "")

	_place(&"house", Vector2i(4, 4))
	_screen._refresh()
	await _settle()
	assert_true(_panel.select_slot(1))
	await _settle()
	assert_eq(_info.get_node("%OrientationIcon").texture.resource_path, "res://assets/icons/tile_card/lock.svg")
	assert_false(_info.get_node("%RotateClockwise").visible)
	assert_false(_info.get_node("%AcquisitionRow").visible)
	assert_eq(_info.get_illustration_outline_color(), BoardView.PLACEMENT_VALID)
	assert_ne((_card.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color, BoardView.PLACEMENT_VALID)
	assert_true(_info._cost_amounts.has_insufficient_resources())
	assert_true(_panel.get_slot_button(1).button_pressed)
	assert_false(_screen._board.is_constructing())


func test_defense_and_fervor_terminology_and_dual_intrinsic_characteristics() -> void:
	_skip_draft()
	var catalog: TileCatalog = _engine.get_catalog()
	var expected_d183: Dictionary = {
		&"house": Vector2i(1, 1),
		&"straight_road": Vector2i(1, 1),
		&"road_curve": Vector2i(1, 1),
		&"road_end": Vector2i(1, 1),
		&"trading_post": Vector2i(1, 2),
		&"bank": Vector2i(2, 2),
		&"general_market": Vector2i(1, 2),
		&"materials_merchant": Vector2i(2, 1),
		&"merchants_guild": Vector2i(2, 2),
		&"barracks": Vector2i(3, 1),
		&"church": Vector2i(1, 3),
	}

	for locale: String in ["fr", "en"]:
		TranslationServer.set_locale(locale)
		var exp_defense_label: String = "Défense" if locale == "fr" else "Defense"
		var exp_fervor_label: String = "Ferveur" if locale == "fr" else "Fervor"

		# Test unplaced (Reserve / Construction / Draft / Shop context)
		for id: StringName in expected_d183:
			var def: TileDefinition = catalog.get_definition(id)
			assert_not_null(def)
			var exp: Vector2i = expected_d183[id]

			_info.show_tile(def, 0, false, 10, 10, 10)
			await _settle()

			# Terminology & Labels (Défense / Defense, Ferveur / Fervor)
			assert_eq(_info.get_node("%IntegrityLabel").text, exp_defense_label, "[%s] Defense label on %s" % [locale, id])
			assert_eq(_info.get_node("%FervorLabel").text, exp_fervor_label, "[%s] Fervor label on %s" % [locale, id])

			# Absence of obsolete player-facing terminology
			assert_false(_info.get_node("%IntegrityLabel").text.contains("Intégrité"))
			assert_false(_info.get_node("%IntegrityLabel").text.contains("Integrity"))
			assert_false(_info.get_node("%IntegrityLabel").text.contains("Résistance"))
			assert_false(_info.get_node("%IntegrityLabel").text.contains("Resistance"))
			assert_false(_info.get_node("%FervorLabel").text.contains("Loyauté"))
			assert_false(_info.get_node("%FervorLabel").text.contains("Loyalty"))

			# Authoritative D183 values displayed via segmented gauges and localized tooltips
			assert_false(_info.has_node("%ResistanceValue"))
			assert_false(_info.has_node("%FervorValue"))
			assert_true(_info.get_node("%IntegrityGauge").visible)
			assert_true(_info.get_node("%FervorGauge").visible)

			var def_gauge: Dictionary = _info.get_defense_gauge_data()
			var fer_gauge: Dictionary = _info.get_fervor_gauge_data()
			assert_eq(def_gauge.current, exp.x)
			assert_eq(def_gauge.maximum, exp.x)
			assert_eq(def_gauge.segments_total, exp.x)
			assert_eq(def_gauge.segments_filled, exp.x)
			assert_eq(def_gauge.segments_empty, 0)

			assert_eq(fer_gauge.current, exp.y)
			assert_eq(fer_gauge.maximum, exp.y)
			assert_eq(fer_gauge.segments_total, exp.y)
			assert_eq(fer_gauge.segments_filled, exp.y)
			assert_eq(fer_gauge.segments_empty, 0)

			assert_eq(def_gauge.segment_width, fer_gauge.segment_width, "Consistent segment width")
			assert_eq(def_gauge.segment_height, fer_gauge.segment_height, "Consistent segment height")

			var exp_def_tooltip: String = ("Défense : %d/%d" if locale == "fr" else "Defense: %d/%d") % [exp.x, exp.x]
			var exp_fer_tooltip: String = ("Ferveur : %d/%d" if locale == "fr" else "Fervor: %d/%d") % [exp.y, exp.y]
			assert_eq(_info.get_node("%IntegrityGauge").tooltip_text, exp_def_tooltip)
			assert_eq(_info.get_node("%FervorGauge").tooltip_text, exp_fer_tooltip)

			# Colors (Military red & Religious violet)
			assert_eq(_info.get_node("%DefenseIcon").modulate, Color("#e67c76"))
			assert_eq(_info.get_node("%FervorIcon").modulate, Color("#c384f5"))

			# Non-redundant Details: hidden if no complementary info, visible only if complementary info exists
			var has_comp: bool = _info.has_details()
			assert_eq(_info.get_node("%DetailsTab").visible, has_comp, "[%s] DetailsTab visibility on %s" % [locale, id])
			if not has_comp:
				_info.select_tab(TileInformation.TAB_DETAILS)
				await _settle()
				assert_eq(_info.get_active_tab(), TileInformation.TAB_INFORMATION, "Falls back to Information when no details")
			else:
				_info.select_tab(TileInformation.TAB_DETAILS)
				await _settle()
				assert_eq(_info.get_active_tab(), TileInformation.TAB_DETAILS)
				# Non-redundancy: Defense and attack values must not be duplicated in Details
				assert_eq(_info.get_node("%DefenseDetails").text, "")
				assert_eq(_info.get_node("%AttackDetails").text, "")

		# Test placed undamaged Church: Defense 1/1, full red gauge; Fervor 3/3, full violet gauge
		var church_tile := _place(&"church", Vector2i(2, 4))
		_screen._refresh()
		await _settle()
		assert_true(_screen._board.inspect_cell(church_tile.grid_coords))
		await _settle()
		assert_eq(_info.get_node("%IntegrityLabel").text, exp_defense_label, "[%s] Placed Church shows Defense label" % locale)
		assert_eq(_info.get_node("%FervorLabel").text, exp_fervor_label, "[%s] Placed Church shows Fervor label" % locale)
		assert_false(_info.has_node("%ResistanceValue"))
		assert_false(_info.has_node("%FervorValue"))
		assert_true(_info.get_node("%IntegrityGauge").visible)
		assert_true(_info.get_node("%FervorGauge").visible)
		var church_def: Dictionary = _info.get_defense_gauge_data()
		var church_fer: Dictionary = _info.get_fervor_gauge_data()
		assert_eq(church_def.current, 1)
		assert_eq(church_def.maximum, 1)
		assert_eq(church_def.segments_filled, 1)
		assert_eq(church_def.segments_empty, 0)
		assert_eq(church_fer.current, 3)
		assert_eq(church_fer.maximum, 3)
		assert_eq(church_fer.segments_filled, 3)
		assert_eq(church_fer.segments_empty, 0)
		var exp_church_def_tt: String = "Défense : 1/1" if locale == "fr" else "Defense: 1/1"
		var exp_church_fer_tt: String = "Ferveur : 3/3" if locale == "fr" else "Fervor: 3/3"
		assert_eq(_info.get_node("%IntegrityGauge").tooltip_text, exp_church_def_tt)
		assert_eq(_info.get_node("%FervorGauge").tooltip_text, exp_church_fer_tt)
		assert_true(_info.has_details(), "Church has targeting details in I08-P03")
		assert_true(_info.get_node("%DetailsTab").visible)
		assert_false(_info.has_illustration_outline())

		# Test placed tile inspection (Barracks, damaged 2/3)
		var barracks_tile := _place(&"barracks", Vector2i(2, 5))
		barracks_tile.physical_integrity = 2 # Damaged 2/3
		_screen._refresh()
		await _settle()
		assert_true(_screen._board.inspect_cell(barracks_tile.grid_coords))
		await _settle()

		# Consistent graphical structure: label, gauge, tooltip
		assert_eq(_info.get_node("%IntegrityLabel").text, exp_defense_label, "[%s] Placed tile shows Defense label" % locale)
		assert_eq(_info.get_node("%FervorLabel").text, exp_fervor_label, "[%s] Placed tile shows Fervor label" % locale)
		assert_false(_info.has_node("%ResistanceValue"))
		assert_false(_info.has_node("%FervorValue"))
		var barracks_def: Dictionary = _info.get_defense_gauge_data()
		var barracks_fer: Dictionary = _info.get_fervor_gauge_data()
		assert_eq(barracks_def.current, 2)
		assert_eq(barracks_def.maximum, 3)
		assert_eq(barracks_def.segments_total, 3)
		assert_eq(barracks_def.segments_filled, 2)
		assert_eq(barracks_def.segments_empty, 1)
		assert_eq(barracks_fer.current, 1)
		assert_eq(barracks_fer.maximum, 1)
		assert_eq(barracks_fer.segments_total, 1)
		assert_eq(barracks_fer.segments_filled, 1)
		assert_eq(barracks_fer.segments_empty, 0)
		var exp_barracks_def_tt: String = "Défense : 2/3" if locale == "fr" else "Defense: 2/3"
		var exp_barracks_fer_tt: String = "Ferveur : 1/1" if locale == "fr" else "Fervor: 1/1"
		assert_eq(_info.get_node("%IntegrityGauge").tooltip_text, exp_barracks_def_tt)
		assert_eq(_info.get_node("%FervorGauge").tooltip_text, exp_barracks_fer_tt)
		assert_true(_info.get_node("%IntegrityGauge").visible)
		assert_true(_info.get_node("%FervorGauge").visible)
		assert_false(_info.has_illustration_outline())

		# Barracks has complementary targeting info in Details
		assert_true(_info.has_details())
		assert_true(_info.get_node("%DetailsTab").visible)
		_info.select_tab(TileInformation.TAB_DETAILS)
		await _settle()
		assert_eq(_info.get_active_tab(), TileInformation.TAB_DETAILS)
		assert_true(_info.get_node("%RangeDiagram").is_visible_in_tree())
		assert_false(_info.get_node("%TargetingDetails").text.is_empty())
		# Zero redundant stats
		assert_eq(_info.get_node("%DefenseDetails").text, "")
		assert_eq(_info.get_node("%AttackDetails").text, "")

		# Switching from Barracks (has details) to House (no details) automatically returns to Information
		assert_true(_screen._board.inspect_cell(Vector2i(0, 5)))
		await _settle()
		assert_eq(_info.get_active_tab(), TileInformation.TAB_INFORMATION)
		assert_false(_info.get_node("%DetailsTab").visible)

		# Preview card translation check
		var preview_text: String = TranslationServer.translate(&"PREVIEW_INTEGRITY")
		assert_false(preview_text.contains("Intégrité"))
		assert_false(preview_text.contains("Integrity"))
		assert_true(preview_text.contains(exp_defense_label))

		_engine._board.remove_tile(Vector2i(2, 4))
		_engine._board.remove_tile(Vector2i(2, 5))

	TranslationServer.set_locale("fr")


func test_segmented_defensive_gauges_semantics_and_proportionality() -> void:
	# 1. Representative values testing shared gauge rendering behavior (I08-P02-F05 Section 2.2 & Section 5)
	# Undamaged Barracks: Defense 3/3, Fervor 1/1
	var barracks_calc := TileInformation.calculate_gauge_segments(3, 3)
	assert_eq(barracks_calc.total, 3)
	assert_eq(barracks_calc.filled, 3)
	assert_eq(barracks_calc.empty, 0)
	var fervor_calc := TileInformation.calculate_gauge_segments(1, 1)
	assert_eq(fervor_calc.total, 1)
	assert_eq(fervor_calc.filled, 1)
	assert_eq(fervor_calc.empty, 0)
	# Dimensions and spacing must match; 1 segment must not stretch to 3 segments width
	assert_eq(barracks_calc.segment_width, fervor_calc.segment_width)
	assert_eq(barracks_calc.segment_height, fervor_calc.segment_height)
	assert_eq(barracks_calc.segment_gap, fervor_calc.segment_gap)

	# Damaged Barracks with 1 remaining Defense: 1 filled, 2 empty
	var damaged_barracks := TileInformation.calculate_gauge_segments(1, 3)
	assert_eq(damaged_barracks.total, 3)
	assert_eq(damaged_barracks.filled, 1)
	assert_eq(damaged_barracks.empty, 2)

	# Future weakened Church with 1 remaining Fervor point: 1 filled, 2 empty
	var weakened_church := TileInformation.calculate_gauge_segments(1, 3)
	assert_eq(weakened_church.total, 3)
	assert_eq(weakened_church.filled, 1)
	assert_eq(weakened_church.empty, 2)

	# Future protected building with max 5 and 3 remaining: 5 total, 3 filled, 2 empty
	var protected_bldg := TileInformation.calculate_gauge_segments(3, 5)
	assert_eq(protected_bldg.total, 5)
	assert_eq(protected_bldg.filled, 3)
	assert_eq(protected_bldg.empty, 2)
	assert_eq(protected_bldg.segment_width, barracks_calc.segment_width)

	# Large capacity adaptation: smoothly scales segment width down within available space without continuous bar
	var large_gauge := TileInformation.calculate_gauge_segments(12, 16, 120.0)
	assert_eq(large_gauge.total, 16)
	assert_eq(large_gauge.filled, 12)
	assert_eq(large_gauge.empty, 4)
	assert_true(large_gauge.segment_width < barracks_calc.segment_width)
	assert_true(large_gauge.segment_width >= 2.0)

	# 2. Compatibility outline localized to tile illustration, not complete card
	var test_info: TileInformation = load("res://src/scenes/match/tile_information.tscn").instantiate()
	_tree.root.add_child(test_info)
	var catalog: TileCatalog = _engine.get_catalog()
	var barracks_def: TileDefinition = catalog.get_definition(&"barracks")
	test_info.show_tile(barracks_def, 0, false, 10, 10, 10, TileInformation.Context.RESERVE, 0, true)
	assert_true(test_info.has_illustration_outline())
	assert_eq(test_info.get_illustration_outline_color(), BoardView.PLACEMENT_VALID)

	test_info.show_tile(barracks_def, 0, false, 10, 10, 10, TileInformation.Context.RESERVE, 0, false)
	assert_true(test_info.has_illustration_outline())
	assert_eq(test_info.get_illustration_outline_color(), BoardView.PLACEMENT_INVALID)

	test_info.queue_free()

	# 3. Placed tile inspection has no compatibility outline
	_panel.clear_selection()
	var placed_barracks := _place(&"barracks", Vector2i(2, 5))
	_screen._refresh()
	await _settle()
	assert_true(_screen._board.inspect_cell(placed_barracks.grid_coords))
	await _settle()
	assert_false(_info.has_illustration_outline())
	assert_eq(_info.get_illustration_outline_color(), Color.TRANSPARENT)
	_engine._board.remove_tile(Vector2i(2, 5))
	_panel.clear_selection()


func _skip_draft() -> void:
	assert_true(_engine.resolve_acquisition_skip(1, _engine.get_turn_id()))
	_screen._refresh()


func _place(id: StringName, cell: Vector2i, owner: int = 1, orientation: int = 0) -> TileInstance:
	var tile := TileInstance.new(id, owner, cell, orientation)
	var def: TileDefinition = _engine.get_tile_definition(id)
	tile.physical_integrity = def.military_resistance
	tile.religious_loyalty = def.religious_resistance
	assert_true(_engine._board.place_tile(tile))
	return tile


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _assert_hud(bounds: Rect2, board_rect: Rect2, stage: String) -> void:
	var hud: Control = _screen.get_node("%MatchHud")
	for item: Control in [hud.get_node("%PlayerOne"), hud.get_node("%PlayerTwo"), _panel,
			_panel.get_node("%EndTurn"), _panel.get_node("%QuitButton"), _panel.get_node("%ReserveGrid")]:
		_assert_rect(item, bounds, stage)
	for slot: int in range(_panel.get_slot_count()):
		_assert_rect(_panel.get_slot_button(slot), bounds, stage)
	assert_eq(_screen.get_node("%BoardViewport").get_global_rect(), board_rect, stage)
	_assert_rect(_screen.get_node("%BoardViewport"), bounds, stage)
	assert_true(_panel.find_children("*", "ScrollContainer", true, false).is_empty())


func _assert_tabs_fit(bounds: Rect2, board_rect: Rect2, stage: String) -> void:
	await _settle()
	var card_rect: Rect2 = _card.get_global_rect()
	var info_rect: Rect2 = _info.get_global_rect()
	var attack: Button = _info.get_node("%AttackButton")
	var consult: Button = _info.get_node("%ConsultOffersButton")
	var attack_rect: Rect2 = attack.get_global_rect() if attack.visible else Rect2()
	var consult_rect: Rect2 = consult.get_global_rect() if consult.visible else Rect2()
	for tab: StringName in [TileInformation.TAB_INFORMATION, TileInformation.TAB_DETAILS]:
		_info.select_tab(tab)
		await _settle()
		_assert_hud(bounds, board_rect, stage)
		assert_eq(_card.get_global_rect(), card_rect, stage)
		assert_eq(_info.get_global_rect(), info_rect, stage)
		_assert_containment(_info, card_rect, stage)
		if attack_rect.has_area():
			_assert_rect(attack, card_rect, stage)
			assert_eq(attack.get_global_rect(), attack_rect)
		if consult_rect.has_area():
			_assert_rect(consult, card_rect, stage)
			assert_eq(consult.get_global_rect(), consult_rect)


func _assert_offers(row: HBoxContainer, merchant: bool, definitions: Array[TileDefinition],
		compatible: Array[bool]) -> void:
	var bounds := Rect2(Vector2.ZERO, _screen.size)
	var first: PanelContainer = row.get_child(0)
	var first_column: VBoxContainer = first.get_child(0)
	var first_action: Button = first_column.get_child(1)
	for index: int in range(definitions.size()):
		var card: PanelContainer = row.get_child(index)
		var column: VBoxContainer = card.get_child(0)
		var info: TileInformation = column.get_child(0)
		var action: Button = column.get_child(1)
		var definition: TileDefinition = definitions[index]
		var rect: Rect2 = card.get_global_rect()
		assert_eq(rect.size, first.size)
		assert_eq(action.get_global_rect().position.y, first_action.get_global_rect().position.y)
		assert_eq(info.get_illustration_outline_color(),
			TileInformation.compatibility_color(compatible[index]))
		assert_ne((card.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color,
			TileInformation.compatibility_color(compatible[index]))
		assert_eq(info.get_node("%AcquisitionRow").visible, merchant)
		assert_eq(info._cost_amounts.get_amount(ResourceType.Type.GOLD), definition.placement_cost_gold)
		if merchant:
			var price: ResourceAmountsBar = info.get_node("%AcquisitionAmounts")
			assert_eq(price.get_amount(ResourceType.Type.GOLD), definition.purchase_price)
			assert_eq(action.disabled, _engine.get_player(1).gold < definition.purchase_price)
		else:
			assert_false(action.disabled, "Free acquisition ignores placement and affordability")
		assert_false(info.has_node("%Compatibility"))
		assert_false(info.has_node("%EdgeDiagram"))
		assert_true(info.get_node("%OrientationIcon") is TextureRect)
		_assert_rect(card, bounds, "Offer")
		for tab: StringName in [TileInformation.TAB_DETAILS, TileInformation.TAB_INFORMATION]:
			info.select_tab(tab)
			await _settle()
			assert_eq(card.get_global_rect(), rect)
			_assert_containment(card, rect, "Offer")
	assert_true(row.find_children("*", "ScrollContainer", true, false).is_empty())


func _assert_rect(control: Control, bounds: Rect2, stage: String) -> void:
	var rect: Rect2 = control.get_global_rect()
	assert_true(control.is_visible_in_tree() and bounds.grow(0.5).encloses(rect),
		"%s / %s: %s inside %s" % [stage, control.name, rect, bounds])


func _assert_containment(parent: Control, bounds: Rect2, stage: String) -> void:
	_assert_rect(parent, bounds, stage)
	for node: Node in parent.find_children("*", "Control", true, false):
		var control := node as Control
		if control.is_visible_in_tree():
			_assert_rect(control, bounds, stage)
			if control is Label:
				assert_eq(control.get_visible_line_count(), control.get_line_count(), "%s text fits" % control.name)
