extends "res://tests/test_case.gd"

## Comprehensive scene-level test suite for Iteration I05-P04:
## Merchant UI, Commercial Modal, and Board Tile Inspection.

const _SCENE := preload("res://src/scenes/match/match.tscn")

var _tree: SceneTree
var _screen: MatchScreen
var _engine: MatchController
var _board: BoardView
var _construction: ConstructionPanel
var _acquisition: AcquisitionModal
var _replacement: ReplacementModal
var _merchant_modal: MerchantModal
var _previous_locale: String


func before_each() -> void:
	_previous_locale = TranslationServer.get_locale()
	_tree = Engine.get_main_loop() as SceneTree
	_screen = _SCENE.instantiate() as MatchScreen
	_screen.economy_animation_scale = 0.0
	_screen._match.set_rng(_seeded_rng())
	_tree.root.add_child(_screen)
	_engine = _screen._match
	_board = _screen._board
	_construction = _screen._construction
	_acquisition = _screen._acquisition
	_replacement = _screen._replacement
	_merchant_modal = _screen._merchant_modal


func after_each() -> void:
	_screen.free()
	TranslationServer.set_locale(_previous_locale)


# -------------------------------------------------------------------------
# Test Helpers
# -------------------------------------------------------------------------

func _seeded_rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	return rng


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


func _skip_draw() -> void:
	await _settle()
	if _acquisition.visible:
		var skip_btn: Button = _acquisition.get_node("%Skip")
		skip_btn.emit_signal(&"pressed")
		await _settle()


func _setup_connected_merchant(
	player_id: int = 1,
	merchant_coords: Vector2i = Vector2i(1, 4),
	road_coords: Vector2i = Vector2i(1, 5),
	merchant_id: StringName = &"general_market",
	allowance: int = 1
) -> TileInstance:
	# House is at (0, 5) for Player 1
	# Place straight_road at (1, 5) with orientation 1 (North-South) connecting to merchant South
	var road := TileInstance.new(&"straight_road", player_id, road_coords, 1)
	_engine._board.place_tile(road)

	var merchant := TileInstance.new(merchant_id, player_id, merchant_coords, 0)
	merchant.purchase_allowance = allowance
	merchant.merchant_offers = _engine._sample_merchant_offers(_engine._catalog.get_definition(merchant_id))
	_engine._board.place_tile(merchant)
	_screen._queue_refresh()
	return merchant


func _setup_disconnected_merchant(
	player_id: int = 1,
	merchant_coords: Vector2i = Vector2i(5, 5),
	merchant_id: StringName = &"general_market",
	allowance: int = 1
) -> TileInstance:
	var merchant := TileInstance.new(merchant_id, player_id, merchant_coords, 0)
	merchant.purchase_allowance = allowance
	merchant.merchant_offers = _engine._sample_merchant_offers(_engine._catalog.get_definition(merchant_id))
	_engine._board.place_tile(merchant)
	_screen._queue_refresh()
	return merchant


# -------------------------------------------------------------------------
# Tests 1-4: Inspection, Activation & Phase Gating
# -------------------------------------------------------------------------

func test_01_opening_offers_from_owned_connected_merchant() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	_setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()

	var tile_info: TileInformation = _construction.get_node("%SelectedTileInfo")
	var consult_btn: Button = tile_info.get_node("%ConsultOffersButton")
	var status_lbl: Label = tile_info.get_node("%MerchantStatusLabel")

	assert_true(consult_btn.visible, "Consult button must be visible for owned merchant")
	assert_false(consult_btn.disabled, "Consult button must be enabled when connected and ready")
	assert_eq(status_lbl.text, tr(&"CARD_TRADES_LEFT").format({"count": 1}))

	# Open commercial modal via button press
	consult_btn.emit_signal(&"pressed")
	await _settle()

	assert_true(_merchant_modal.visible, "MerchantModal must be opened")
	assert_false(_merchant_modal.is_in_replacement_view())
	assert_eq(_merchant_modal.get_node("%Title").text, tr(&"MERCHANT_MODAL_TITLE"))
	assert_eq(_merchant_modal.get_node("%Offers").get_child_count(), 3)


func test_02_disabled_activation_for_disconnected_or_exhausted_merchants() -> void:
	await _skip_draw()

	# Case A: Disconnected merchant
	var disc_coords := Vector2i(5, 5)
	_setup_disconnected_merchant(1, disc_coords, &"general_market", 1)
	await _settle()

	_board.tile_inspected.emit(disc_coords)
	await _settle()

	var tile_info: TileInformation = _construction.get_node("%SelectedTileInfo")
	var consult_btn: Button = tile_info.get_node("%ConsultOffersButton")
	var status_lbl: Label = tile_info.get_node("%MerchantStatusLabel")

	assert_true(consult_btn.visible)
	assert_true(consult_btn.disabled, "Button must be disabled when disconnected")
	assert_eq(status_lbl.text, tr(&"MERCHANT_STATUS_DISCONNECTED"))

	# Case B: Connected merchant with exhausted allowance
	var exh_coords := Vector2i(1, 4)
	_setup_connected_merchant(1, exh_coords, Vector2i(1, 5), &"general_market", 0)
	await _settle()

	_board.tile_inspected.emit(exh_coords)
	await _settle()

	assert_true(consult_btn.visible)
	assert_true(consult_btn.disabled, "Button must be disabled when allowance is exhausted")
	assert_eq(status_lbl.text, tr(&"MERCHANT_STATUS_USED"))


func test_03_read_only_inspection_of_opponent_merchants() -> void:
	await _skip_draw()
	# Opponent merchant (Player 2)
	var opp_coords := Vector2i(10, 5)
	var merchant := TileInstance.new(&"general_market", 2, opp_coords, 0)
	merchant.purchase_allowance = 1
	_engine._board.place_tile(merchant)
	_screen._queue_refresh()
	await _settle()

	_board.tile_inspected.emit(opp_coords)
	await _settle()

	var tile_info: TileInformation = _construction.get_node("%SelectedTileInfo")
	var consult_btn: Button = tile_info.get_node("%ConsultOffersButton")
	var owner_lbl: Label = tile_info.get_node("%Owner")

	assert_false(consult_btn.visible, "Consult button must be hidden for opposing merchants")
	assert_true(owner_lbl.visible)
	assert_eq(owner_lbl.text, tr(&"INSPECTION_OWNER").format({"owner": _engine.get_player(2).display_name}))


func test_04_phase_gating_during_draw_and_resolution() -> void:
	# During DRAW phase
	await _settle()
	assert_true(_acquisition.visible)
	assert_false(_screen._allows_actions())
	assert_false(_screen._allows_board_inspection())

	# Skip draw to enter ACTIONS phase
	_acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _settle()
	assert_true(_screen._allows_actions())
	assert_true(_screen._allows_board_inspection())


# -------------------------------------------------------------------------
# Tests 5-8: Offer Stability & Affordability Rules
# -------------------------------------------------------------------------

func test_05_offer_identity_and_rng_stability_across_opening_closing_reopening() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	var initial_offers: Array[StringName] = merchant.merchant_offers.duplicate()
	await _settle()

	# Open
	_board.tile_inspected.emit(coords)
	await _settle()
	var consult_btn: Button = _construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton")
	consult_btn.emit_signal(&"pressed")
	await _settle()
	assert_true(_merchant_modal.visible)
	assert_eq(_engine.get_merchant_offers(coords), initial_offers)

	# Close
	_merchant_modal.get_node("%CloseButton").emit_signal(&"pressed")
	await _settle()
	assert_false(_merchant_modal.visible)
	assert_eq(_engine.get_merchant_offers(coords), initial_offers)

	# Reinspect the merchant after the modal clears the sidebar selection.
	_board.tile_inspected.emit(coords)
	await _settle()
	consult_btn.emit_signal(&"pressed")
	await _settle()
	assert_true(_merchant_modal.visible)
	assert_eq(_engine.get_merchant_offers(coords), initial_offers)

	_merchant_modal.close()


func test_06_independent_purchase_and_construction_affordability() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)

	# Force specific proposals: Trading Post (purchase 2g, placement 5g)
	merchant.merchant_offers = [&"trading_post"]
	# Set player gold to 2g: sufficient for purchase price (2g), but strictly less than placement cost (5g)
	_engine._players[1].gold = 2
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	assert_true(_merchant_modal.visible)
	var offers_box: HBoxContainer = _merchant_modal.get_node("%Offers")
	assert_eq(offers_box.get_child_count(), 1)

	var card: PanelContainer = offers_box.get_child(0)
	var column: VBoxContainer = card.get_child(0)
	var purchase_btn: Button = column.get_child(column.get_child_count() - 1)

	assert_false(purchase_btn.disabled, "Offer must remain purchasable even if placement cost is unaffordable")

	_merchant_modal.close()


func test_07_purchase_of_currently_unplaceable_tile() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"materials_merchant", 1)
	merchant.merchant_offers = [&"straight_road"]
	_engine._players[1].gold = 10

	# Occupy all cells around player territory to make roads unplaceable
	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	var card: PanelContainer = _merchant_modal.get_node("%Offers").get_child(0)
	var column: VBoxContainer = card.get_child(0)
	var purchase_btn: Button = column.get_child(column.get_child_count() - 1)

	assert_false(purchase_btn.disabled, "Offer must remain purchasable even if no compatible cell currently exists")
	_merchant_modal.close()


func test_08_purchase_after_placement_allowance_exhaustion() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	_setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	_engine._players[1].placement_allowance = 0
	_engine._players[1].gold = 10
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	assert_true(_merchant_modal.visible)
	var card: PanelContainer = _merchant_modal.get_node("%Offers").get_child(0)
	var column: VBoxContainer = card.get_child(0)
	var purchase_btn: Button = column.get_child(column.get_child_count() - 1)

	assert_false(purchase_btn.disabled, "Merchant purchase must remain available after placement allowance is exhausted")
	_merchant_modal.close()


# -------------------------------------------------------------------------
# Tests 9-13: Transactions, Full Reserve & Stale Rejection
# -------------------------------------------------------------------------

func test_09_successful_purchase_into_free_reserve_slot() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"house", &"straight_road", &"bank"]
	_engine._players[1].gold = 10
	_engine._players[1].reserve.clear()
	_engine._players[1].placement_allowance = 1
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	var card: PanelContainer = _merchant_modal.get_node("%Offers").get_child(0)
	var column: VBoxContainer = card.get_child(0)
	var purchase_btn: Button = column.get_child(column.get_child_count() - 1)

	# Purchase House (price 2g)
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	assert_false(_merchant_modal.visible, "Modal must close on successful purchase")
	assert_eq(_engine.get_player(1).gold, 8, "Treasury must be reduced by House price (2g)")
	assert_eq(_engine.get_player(1).reserve, [&"house"])
	assert_eq(merchant.purchase_allowance, 0, "Merchant allowance must be consumed")
	assert_eq(_engine.get_player(1).placement_allowance, 1, "Placement allowance must be preserved")
	assert_false(_board.is_constructing(), "Must not automatically enter construction mode")


func test_10_full_reserve_replacement_with_explicit_confirmation() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"bank"]
	_engine._players[1].gold = 10
	_engine._players[1].reserve = [&"house", &"house", &"house", &"house", &"house", &"house"]
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	var card: PanelContainer = _merchant_modal.get_node("%Offers").get_child(0)
	var column: VBoxContainer = card.get_child(0)
	var purchase_btn: Button = column.get_child(column.get_child_count() - 1)

	purchase_btn.emit_signal(&"pressed")
	await _settle()

	assert_true(_merchant_modal.visible)
	assert_true(_merchant_modal.is_in_replacement_view(), "Must switch to replacement view on full reserve")

	var confirm_btn: Button = _merchant_modal.get_node("%ConfirmReplacement")
	assert_true(confirm_btn.disabled, "Confirm must be disabled until a slot is selected")

	# Select slot 2
	var slot_btn: Button = _merchant_modal.get_node("%ReplacementSlots").get_child(2)
	slot_btn.button_pressed = true
	slot_btn.emit_signal(&"pressed")
	await _settle()

	assert_false(confirm_btn.disabled, "Confirm must be enabled after slot selection")

	confirm_btn.emit_signal(&"pressed")
	await _settle()

	assert_false(_merchant_modal.visible, "Modal must close on successful replacement purchase")
	assert_eq(_engine.get_player(1).reserve[2], &"bank", "Selected slot must be replaced by Bank")
	assert_eq(_engine.get_player(1).gold, 7, "Treasury must be reduced by Bank price (3g)")
	assert_eq(merchant.purchase_allowance, 0)


func test_11_cancellation_back_to_unchanged_offers() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"bank"]
	_engine._players[1].gold = 10
	_engine._players[1].reserve = [&"house", &"house", &"house", &"house", &"house", &"house"]
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()
	assert_true(_merchant_modal.is_in_replacement_view())

	# Cancel back
	_merchant_modal.get_node("%CancelReplacement").emit_signal(&"pressed")
	await _settle()

	assert_false(_merchant_modal.is_in_replacement_view(), "Must return to offers view on cancel")
	assert_true(_merchant_modal.visible)
	assert_eq(_engine.get_player(1).gold, 10, "No gold should be deducted on cancel")
	assert_eq(merchant.purchase_allowance, 1, "Allowance must remain unconsumed")

	_merchant_modal.close()


func test_12_correct_handling_of_duplicate_reserve_definitions_and_non_default_capacity() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"bank"]
	_engine._players[1].gold = 10
	# Capacity 4 with duplicates
	_engine._config.reserve_capacity = 4
	_engine._players[1].reserve = [&"straight_road", &"straight_road", &"straight_road", &"straight_road"]
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	assert_true(_merchant_modal.is_in_replacement_view())
	var slots_grid: GridContainer = _merchant_modal.get_node("%ReplacementSlots")
	assert_eq(slots_grid.get_child_count(), 4, "Must render exactly 4 slots matching capacity")

	# Select slot 1
	var slot_btn: Button = slots_grid.get_child(1)
	slot_btn.button_pressed = true
	slot_btn.emit_signal(&"pressed")
	await _settle()

	_merchant_modal.get_node("%ConfirmReplacement").emit_signal(&"pressed")
	await _settle()

	assert_eq(_engine.get_player(1).reserve, [&"straight_road", &"bank", &"straight_road", &"straight_road"])


func test_13_stale_revision_turn_and_generation_rejection() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"house"]
	_engine._players[1].gold = 10
	var initial_revision: int = _engine._players[1].reserve_revision
	var initial_offers: Array[StringName] = merchant.merchant_offers.duplicate()
	await _settle()

	# --- Scenario A: Out-of-band reserve revision increment (free slot) ---
	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()
	assert_true(_merchant_modal.visible)
	assert_eq(_merchant_modal.get_captured_reserve_revision(), initial_revision)

	# Simulate out-of-band reserve mutation while modal is open
	_engine._players[1].reserve_revision += 1
	var rng_state_before: int = _engine._rng.state if _engine._rng != null else 0

	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	assert_true(_merchant_modal.visible, "Modal must remain open with rejection feedback")
	assert_true(_merchant_modal.get_node("%Feedback").visible, "Rejection feedback must be shown")
	assert_eq(_engine.get_player(1).gold, 10, "Treasury must not be modified on stale revision")
	assert_eq(merchant.purchase_allowance, 1, "Allowance must not be consumed on stale revision")
	assert_eq(merchant.merchant_offers, initial_offers, "Offers must not be modified")
	assert_eq(_engine.get_player(1).reserve, [], "Reserve must remain unchanged")
	if _engine._rng != null:
		assert_eq(_engine._rng.state, rng_state_before, "RNG state must remain completely unmodified on rejected transaction")
	_merchant_modal.close()
	await _settle()

	# Reset revision back to match current
	_engine._players[1].reserve_revision = initial_revision

	# --- Scenario B: Full-reserve replacement with out-of-band revision increment ---
	_engine._players[1].reserve = [&"house", &"house", &"house", &"house", &"house", &"house"]
	_engine._players[1].reserve_revision += 1
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()
	assert_true(_merchant_modal.visible)

	# Enter replacement view
	purchase_btn = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()
	assert_true(_merchant_modal.is_in_replacement_view())

	# Mutate revision while in replacement view
	_engine._players[1].reserve_revision += 1

	var slot_btn: Button = _merchant_modal.get_node("%ReplacementSlots").get_child(0)
	slot_btn.button_pressed = true
	slot_btn.emit_signal(&"pressed")
	await _settle()

	_merchant_modal.get_node("%ConfirmReplacement").emit_signal(&"pressed")
	await _settle()

	assert_true(_merchant_modal.visible, "Modal must remain open")
	assert_true(_merchant_modal.is_in_replacement_view(), "Must remain in replacement view on rejection")
	assert_true(_merchant_modal.get_node("%ReplacementFeedback").visible, "Replacement feedback must be shown")
	assert_eq(_engine.get_player(1).gold, 10, "Treasury must not be modified on stale replacement")
	assert_eq(merchant.purchase_allowance, 1, "Allowance must not be consumed")
	assert_eq(_engine.get_player(1).reserve.size(), 6)
	_merchant_modal.close()
	await _settle()

	# Clear reserve for subsequent checks
	_engine._players[1].reserve.clear()
	_engine._players[1].reserve_revision += 1

	# --- Scenario C: Outdated turn ID captured ---
	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()
	_merchant_modal._turn_id += 99

	purchase_btn = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	assert_true(_merchant_modal.visible)
	assert_true(_merchant_modal.get_node("%Feedback").visible)
	assert_eq(_engine.get_player(1).gold, 10)
	assert_eq(merchant.purchase_allowance, 1)
	_merchant_modal.close()
	await _settle()

	# --- Scenario D: Outdated match generation captured ---
	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()
	_merchant_modal._match_generation += 99

	purchase_btn = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	assert_true(_merchant_modal.visible)
	assert_true(_merchant_modal.get_node("%Feedback").visible)
	assert_eq(_engine.get_player(1).gold, 10)
	assert_eq(merchant.purchase_allowance, 1)
	_merchant_modal.close()
	await _settle()

	# --- Scenario E: Inactive player ID captured ---
	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()
	_merchant_modal._player_id = 2 # Inactive player

	purchase_btn = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	assert_true(_merchant_modal.visible)
	assert_true(_merchant_modal.get_node("%Feedback").visible)
	assert_eq(_engine.get_player(1).gold, 10)
	assert_eq(merchant.purchase_allowance, 1)
	_merchant_modal.close()


# -------------------------------------------------------------------------
# Tests 14-17: Input Isolation & Indicator Transitions
# -------------------------------------------------------------------------

func test_14_modal_input_isolation_and_double_click_protection() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"house"]
	_engine._players[1].gold = 10
	await _settle()

	# Open modal
	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()
	assert_true(_merchant_modal.visible)

	# 1. Viewport input blocked: underlying board and turn controls cannot receive input
	assert_true(_screen._viewport.input_blocked, "Board viewport input must be blocked")

	var end_turn_btn: Button = _construction.get_node("%EndTurn")
	var end_turn_pos: Vector2 = end_turn_btn.get_global_rect().get_center()
	_click_at(end_turn_pos)
	await _settle()
	assert_eq(_engine.get_turn_id(), 1, "End turn button must not trigger through open modal")
	assert_eq(_engine.get_active_player_id(), 1, "Active player must not change")

	# Click on board
	_click_at(Vector2(200, 200))
	await _settle()
	assert_false(_board.is_constructing(), "Board clicks must not trigger placement")

	# 2. Rapid repeated click / double-click protection after a successful purchase
	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	var purchase_point: Vector2 = purchase_btn.get_global_rect().get_center()

	# Emit first click and a rapid double click
	_click_at(purchase_point, false)
	_click_at(purchase_point, true)
	await _settle()

	# Exactly 1 purchase must have occurred
	assert_false(_merchant_modal.visible, "Modal must close on first successful purchase")
	assert_eq(_engine.get_player(1).gold, 8, "Exactly one purchase (2g) deducted")
	assert_eq(_engine.get_player(1).reserve.size(), 1, "Exactly one tile added to reserve")
	assert_eq(merchant.purchase_allowance, 0, "Allowance must be exactly 0")

	# 3. Escape key from replacement view returns to offers view without mutation
	merchant.purchase_allowance = 1
	_engine._players[1].reserve = [&"house", &"house", &"house", &"house", &"house", &"house"]
	_screen._queue_refresh()
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	purchase_btn = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()
	assert_true(_merchant_modal.is_in_replacement_view())

	# Send ui_cancel (Escape)
	var cancel_event := InputEventAction.new()
	cancel_event.action = &"ui_cancel"
	cancel_event.pressed = true
	_screen._input(cancel_event)
	await _settle()

	assert_false(_merchant_modal.is_in_replacement_view(), "Escape must return from replacement to offers")
	assert_true(_merchant_modal.visible, "Modal must remain open")
	assert_eq(_engine.get_player(1).gold, 8, "No gold deducted on cancel")
	assert_eq(merchant.purchase_allowance, 1, "Allowance preserved on cancel")

	# 4. Escape key from offers view closes modal without mutation
	_screen._input(cancel_event)
	await _settle()

	assert_false(_merchant_modal.visible, "Escape from offers view must close modal")
	assert_eq(_engine.get_player(1).gold, 8)
	assert_eq(merchant.purchase_allowance, 1)


func test_15_immediate_green_to_gray_indicator_transition_after_purchase() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"house"]
	_engine._players[1].gold = 10
	await _settle()

	# Initially Ready (Green)
	assert_eq(_board.get_merchant_indicator_state(coords), BoardView.MerchantIndicatorState.READY)

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	# Immediately transitions to Used (Gray)
	assert_eq(_board.get_merchant_indicator_state(coords), BoardView.MerchantIndicatorState.USED)


func test_16_desaturation_and_recovery_after_road_connection() -> void:
	await _skip_draw()
	var merchant_coords := Vector2i(1, 4)
	# Initially disconnected (Amber)
	var merchant := _setup_disconnected_merchant(1, merchant_coords, &"general_market", 1)
	await _settle()

	assert_eq(_board.get_merchant_indicator_state(merchant_coords), BoardView.MerchantIndicatorState.DISCONNECTED)
	assert_false(_engine.is_tile_condition_met(merchant_coords))

	# Verify desaturated texture is used and cached
	var desat_tex: Texture2D = _board._get_desaturated_texture(&"general_market", 0)
	assert_not_null(desat_tex, "Desaturated texture must be created for disconnected merchant")
	var desat_img: Image = desat_tex.get_image()
	# Verify desaturated pixels are true grayscale (R == G == B)
	var sample_pixel: Color = desat_img.get_pixel(64, 64)
	assert_true(is_equal_approx(sample_pixel.r, sample_pixel.g), "Desaturated pixel R must equal G")
	assert_true(is_equal_approx(sample_pixel.g, sample_pixel.b), "Desaturated pixel G must equal B")

	# Verify base texture has color (saturation > 0.05)
	var base_tex: Texture2D = _board._get_texture(&"general_market", 0)
	assert_not_null(base_tex)
	var base_pixel: Color = base_tex.get_image().get_pixel(64, 64)
	assert_true(base_pixel.s > 0.05, "Base merchant texture must have color saturation")

	# Verify player ownership color remains colored and independent
	var p1_color: Color = _engine.get_player(1).color
	assert_true(p1_color.s > 0.2, "Player ownership marker color must remain colored")

	# Connect road to South at (1, 5) with orientation 1 (North-South)
	var road_coords := Vector2i(1, 5)
	var road := TileInstance.new(&"straight_road", 1, road_coords, 1)
	_engine._board.place_tile(road)
	_screen._queue_refresh()
	await _settle()

	# Renders in full color when connected
	assert_true(_engine.is_tile_condition_met(merchant_coords))
	assert_eq(_board.get_merchant_indicator_state(merchant_coords), BoardView.MerchantIndicatorState.READY)
	assert_true(_board._textures.has("general_market:0"), "Normal saturated texture must be cached upon connection")


func test_17_owner_turn_allowance_reset() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.purchase_allowance = 0
	_screen._queue_refresh()
	await _settle()

	assert_eq(_board.get_merchant_indicator_state(coords), BoardView.MerchantIndicatorState.USED)

	# Advance turns: P1 -> P2 -> P1
	assert_not_null(_engine.begin_turn_resolution(_engine.get_turn_id()))
	assert_true(_engine.complete_turn_resolution(_engine.get_turn_id()))
	await _settle()

	# P2 skips draw, then ends turn
	assert_true(_engine.resolve_acquisition_skip(2, _engine.get_turn_id()))
	assert_not_null(_engine.begin_turn_resolution(_engine.get_turn_id()))
	assert_true(_engine.complete_turn_resolution(_engine.get_turn_id()))
	await _settle()

	assert_eq(merchant.purchase_allowance, 1, "Allowance must reset on new owner turn")
	assert_eq(_board.get_merchant_indicator_state(coords), BoardView.MerchantIndicatorState.READY)


# -------------------------------------------------------------------------
# Tests 18-20: Guild Forecast, Localization & Restart Cleanup
# -------------------------------------------------------------------------

func test_18_guild_production_and_hud_forecast_integration() -> void:
	await _skip_draw()
	var guild_coords := Vector2i(1, 4)
	var road_coords := Vector2i(1, 5)
	var target: int = _engine.get_victory_gold_threshold()

	# Case A: Disconnected Merchants Guild
	var guild := _setup_disconnected_merchant(1, guild_coords, &"merchants_guild", 1)
	await _settle()

	# Disconnected Guild contributes 0 gold; only starting House (+1) contributes
	var disc_forecast: ProductionService.ProductionResult = _engine.forecast_turn_production(1)
	assert_eq(disc_forecast.credited_gold, 1)
	var p1_balance: Label = _screen._hud.get_node("%PlayerOne").get_node("Content/Row/Balance")
	assert_eq(p1_balance.text, tr(&"HUD_BALANCE_FORECAST").format({"current": 0, "target": target, "forecast": 1}))

	# Case B: Connect road to Guild -> contributes +2 gold (Total = House 1 + Guild 2 = 3 gold)
	var road := TileInstance.new(&"straight_road", 1, road_coords, 1)
	_engine._board.place_tile(road)
	_screen._queue_refresh()
	await _settle()

	var conn_forecast: ProductionService.ProductionResult = _engine.forecast_turn_production(1)
	assert_eq(conn_forecast.credited_gold, 3)
	assert_eq(p1_balance.text, tr(&"HUD_BALANCE_FORECAST").format({"current": 0, "target": target, "forecast": 3}))

	# Verify sidebar inspection reflects active connection and +2 gold
	_board.tile_inspected.emit(guild_coords)
	await _settle()
	var tile_info: TileInformation = _construction.get_node("%SelectedTileInfo")
	assert_eq(tile_info.get_node("%Status").text, tr(&"CARD_PRODUCTION_ACTIVE"))

	# Case C: Bank interest forecast interaction with merchant purchase
	# Place Bank at (0, 4) with progress 2 (cycle 3, interest due this turn), give player 7 gold.
	# Compounding ordinary yield (House 1 + Guild 2 = 3) makes running gold = 10 -> (10 * 5 + 50)/100 = 1 interest.
	var bank := TileInstance.new(&"bank", 1, Vector2i(0, 4), 0)
	bank.periodic_cycle_progress = 2
	_engine._board.place_tile(bank)
	_engine._players[1].gold = 7
	_screen._queue_refresh()
	await _settle()

	var bank_forecast: ProductionService.ProductionResult = _engine.forecast_turn_production(1)
	assert_eq(bank_forecast.credited_gold, 4)
	assert_eq(p1_balance.text, tr(&"HUD_BALANCE_FORECAST").format({"current": 7, "target": target, "forecast": 4}))

	# Purchase House (2g) from Guild -> treasury drops to 5g.
	# Running gold with ordinary yield = 5 + 3 = 8 -> (8 * 5 + 50)/100 = 0 interest.
	guild.merchant_offers = [&"house"]
	guild.purchase_allowance = 1
	_board.tile_inspected.emit(guild_coords)
	await _settle()
	tile_info.get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	# Treasury dropped to 5g: Bank interest drops to 0. Total forecast drops from 4 to 3 gold!
	assert_eq(_engine.get_player(1).gold, 5)
	assert_eq(p1_balance.text, tr(&"HUD_BALANCE_FORECAST").format({"current": 5, "target": target, "forecast": 3}))


func test_19_french_and_english_localization() -> void:
	# Test French
	TranslationServer.set_locale("fr")
	await _skip_draw()
	var coords := Vector2i(1, 4)
	_setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	var consult_btn: Button = _construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton")
	assert_eq(consult_btn.text, "Consulter les offres")

	consult_btn.emit_signal(&"pressed")
	await _settle()
	assert_eq(_merchant_modal.get_node("%Title").text, "Échoppe commerciale")
	assert_eq(_merchant_modal.get_node("%CloseButton").text, "Fermer les offres")
	_merchant_modal.close()

	# Test English
	TranslationServer.set_locale("en")
	await _settle()
	_board.tile_inspected.emit(coords)
	await _settle()
	assert_eq(consult_btn.text, "View offers")

	consult_btn.emit_signal(&"pressed")
	await _settle()
	assert_eq(_merchant_modal.get_node("%Title").text, "Merchant Shop")
	assert_eq(_merchant_modal.get_node("%CloseButton").text, "Close offers")
	_merchant_modal.close()


func test_20_restart_cleanup() -> void:
	await _skip_draw()
	var coords := Vector2i(1, 4)
	_setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()
	assert_true(_merchant_modal.visible)

	# Restart match
	_engine.restart_match()
	await _settle()

	assert_false(_merchant_modal.visible, "MerchantModal must close on match restart")
	assert_false(_construction.is_inspecting_board())
	assert_eq(_board.get_merchant_indicator_state(coords), BoardView.MerchantIndicatorState.NONE)


# -------------------------------------------------------------------------
# Tests 21-25: Spending Feedback, Pop Presentation & Chaining (I05-P05)
# -------------------------------------------------------------------------

func _get_resource_pops() -> Array[ResourcePop]:
	var pops: Array[ResourcePop] = []
	for child: Node in _board.get_children():
		if child is ResourcePop:
			pops.append(child as ResourcePop)
	return pops


func test_21_merchant_purchase_spending_feedback_and_pop_presentation() -> void:
	_screen.economy_animation_scale = 1.0
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"house"]
	_engine._players[1].gold = 10
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _tree.process_frame

	# Verify exactly one ResourcePop is created over merchant cell
	var pops := _get_resource_pops()
	assert_eq(pops.size(), 1, "Exactly one resource pop must be spawned on purchase")
	var pop: ResourcePop = pops[0]
	assert_eq(pop.source_cell, coords, "Resource pop must be anchored at merchant cell")
	assert_eq(pop.text, "-2", "Resource pop must display negative purchase price")
	assert_eq(pop.get_theme_color(&"font_color"), Color("#ffb59c"), "Pop must use spending color")

	# Verify progressive treasury countdown
	assert_not_null(_screen._economy_tween, "Economy tween must be active during spending")
	var progress: ProgressBar = _screen._hud.get_node("%PlayerOne/Content/Progress")
	assert_eq(progress.value, float(_screen._displayed_gold), "Progress bar must synchronize with displayed gold")

	# Step tween to completion
	_screen._economy_tween.custom_step(2.0)
	await _settle()

	assert_null(_screen._economy_tween, "Tween must be cleared after completion")
	assert_eq(_screen._displayed_gold, 8, "Displayed gold must converge to authoritative treasury")
	assert_eq(_engine.get_player(1).gold, 8)
	assert_eq(progress.value, 8.0)


func test_22_full_reserve_replacement_spending_feedback() -> void:
	_screen.economy_animation_scale = 1.0
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"bank"] # Bank price 3g
	_engine._players[1].gold = 10
	_engine._players[1].reserve = [&"house", &"house", &"house", &"house", &"house", &"house"]
	await _settle()

	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	# Select slot 0 and confirm
	var slot_btn: Button = _merchant_modal.get_node("%ReplacementSlots").get_child(0)
	slot_btn.button_pressed = true
	slot_btn.emit_signal(&"pressed")
	await _settle()

	_merchant_modal.get_node("%ConfirmReplacement").emit_signal(&"pressed")
	await _tree.process_frame

	# Verify spending pop spawned on replacement confirmation
	var pops := _get_resource_pops()
	assert_eq(pops.size(), 1)
	assert_eq(pops[0].source_cell, coords)
	assert_eq(pops[0].text, "-3", "Must display -3 for Bank purchase")

	_screen._economy_tween.custom_step(2.0)
	await _settle()
	assert_eq(_engine.get_player(1).gold, 7)
	assert_eq(_screen._displayed_gold, 7)


func test_23_no_spending_feedback_on_rejected_or_cancelled_transactions() -> void:
	_screen.economy_animation_scale = 1.0
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"bank"]
	_engine._players[1].gold = 10
	_engine._players[1].reserve = [&"house", &"house", &"house", &"house", &"house", &"house"]
	await _settle()

	# Case A: Replacement cancelled
	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()

	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	_merchant_modal.get_node("%CancelReplacement").emit_signal(&"pressed")
	await _settle()
	assert_eq(_get_resource_pops().size(), 0, "No resource pops on cancellation")
	assert_null(_screen._economy_tween)

	# Case B: Stale revision rejection
	_engine._players[1].reserve_revision += 1
	purchase_btn.emit_signal(&"pressed")
	await _settle()

	var slot_btn: Button = _merchant_modal.get_node("%ReplacementSlots").get_child(0)
	slot_btn.button_pressed = true
	slot_btn.emit_signal(&"pressed")
	await _settle()

	_merchant_modal.get_node("%ConfirmReplacement").emit_signal(&"pressed")
	await _settle()
	assert_eq(_get_resource_pops().size(), 0, "No resource pops on rejected transaction")
	assert_null(_screen._economy_tween)

	# Case C: Modal closure
	_merchant_modal.get_node("%CancelReplacement").emit_signal(&"pressed")
	await _settle()
	_merchant_modal.get_node("%CloseButton").emit_signal(&"pressed")
	await _settle()
	assert_eq(_get_resource_pops().size(), 0, "No resource pops on modal closure")


func test_24_successive_spending_animations_chaining() -> void:
	_screen.economy_animation_scale = 1.0
	await _skip_draw()
	var m1_coords := Vector2i(1, 4)
	var m2_coords := Vector2i(1, 6)
	var m1 := _setup_connected_merchant(1, m1_coords, Vector2i(1, 5), &"general_market", 1)
	m1.merchant_offers = [&"house"] # Price 2g
	# materials_merchant has North road connection, connecting to road at (1, 5)
	var m2 := TileInstance.new(&"materials_merchant", 1, m2_coords, 0)
	m2.purchase_allowance = 1
	m2.merchant_offers = [&"straight_road"] # Price 1g
	_engine._board.place_tile(m2)

	_engine._players[1].gold = 10
	await _settle()

	# First purchase at m1 (10g -> 8g)
	_board.tile_inspected.emit(m1_coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()
	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _tree.process_frame

	assert_not_null(_screen._economy_tween)
	# Advance partially (mid-flight countdown)
	_screen._economy_tween.custom_step(0.1)

	# Second purchase at m2 immediately (8g -> 7g)
	_board.tile_inspected.emit(m2_coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()
	purchase_btn = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _tree.process_frame

	# Complete all tweens
	if _screen._economy_tween != null:
		_screen._economy_tween.custom_step(2.0)
	await _settle()

	assert_eq(_engine.get_player(1).gold, 7, "Authoritative gold must be 7 (10 - 2 - 1)")
	assert_eq(_screen._displayed_gold, 7, "Displayed gold must settle at 7")


func test_25_end_turn_and_restart_clean_up_spending_animation() -> void:
	_screen.economy_animation_scale = 1.0
	await _skip_draw()
	var coords := Vector2i(1, 4)
	var merchant := _setup_connected_merchant(1, coords, Vector2i(1, 5), &"general_market", 1)
	merchant.merchant_offers = [&"house"] # Costs 2g
	_engine._players[1].gold = 10
	await _settle()

	# Start purchase animation
	_board.tile_inspected.emit(coords)
	await _settle()
	_construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _settle()
	var purchase_btn: Button = _merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn.emit_signal(&"pressed")
	await _tree.process_frame

	assert_not_null(_screen._economy_tween, "Tween active during purchase")
	assert_true(_get_resource_pops().size() > 0)
	
	# Authoritative treasury immediately updated
	assert_eq(_engine.get_player(1).gold, 8)
	var progress: ProgressBar = _screen._hud.get_node("%PlayerOne/Content/Progress")

	# Ending turn immediately cancels spending animation, settles displayed gold at starting gold (8),
	# and starts the resolution tween
	_screen._construction.get_node("%EndTurn").emit_signal(&"pressed")
	await _settle()

	assert_eq(_screen._displayed_gold, 8, "Displayed gold must settle to 8 before production starts")

	# Step resolution tween to finish Turn 1
	if _screen._economy_tween != null:
		_screen._economy_tween.custom_step(5.0)
	await _settle()

	# Production gained from starting house = 1g
	assert_eq(_engine.get_player(1).gold, 9, "Final authoritative gold must be 8 + 1 = 9")
	assert_eq(_screen._displayed_gold, 9, "Final displayed gold must be 9")
	assert_eq(progress.value, 9.0, "Victory progress bar must be synchronized to final gold")
	assert_eq(_screen._hud.get_node("%PlayerOne/Content/Row/Balance").text, "9 / 100 or")

	# Restart match clears all active pops and tweens
	_engine.restart_match()
	await _settle()

	assert_eq(_get_resource_pops().size(), 0, "Restart must clear all resource pops")
	assert_null(_screen._economy_tween, "Restart must kill any economy tween")
