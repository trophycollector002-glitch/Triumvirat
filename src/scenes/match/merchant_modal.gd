class_name MerchantModal
extends ColorRect

signal purchase_requested(
	coords: Vector2i,
	definition_id: StringName,
	generation: int,
	turn_id: int,
	reserve_revision: int,
	replace_index: int,
	player_id: int
)
signal closed

var _coords: Vector2i = Vector2i(-1, -1)
var _merchant_def: TileDefinition
var _player_id: int
var _player_name: String = ""
var _player_gold: int = 0
var _turn_id: int = 0
var _match_generation: int = -1
var _reserve_revision: int = -1
var _offer_definitions: Array[TileDefinition] = []
var _offer_compatibility: Array[bool] = []
var _reserve: Array[TileDefinition] = []
var _capacity: int = 6

var _selected_offer_index: int = -1
var _selected_offer_def: TileDefinition = null
var _selected_replacement_slot: int = -1

@onready var _merchant_title: Label = %MerchantTitle
@onready var _title: Label = %Title
@onready var _treasury: Label = %Treasury
@onready var _capacity_label: Label = %Capacity
@onready var _offers_view: VBoxContainer = %OffersView
@onready var _empty_offers: Label = %EmptyOffers
@onready var _offers: HBoxContainer = %Offers
@onready var _feedback: Label = %Feedback
@onready var _close_button: Button = %CloseButton

@onready var _replacement_view: VBoxContainer = %ReplacementView
@onready var _replacement_instructions: Label = %ReplacementInstructions
@onready var _incoming_illustration: TextureRect = %IncomingIllustration
@onready var _incoming_tile_name: Label = %IncomingTileName
@onready var _incoming_purchase_cost: Label = %IncomingPurchaseCost
@onready var _replacement_slots: GridContainer = %ReplacementSlots
@onready var _replacement_feedback: Label = %ReplacementFeedback
@onready var _confirm_replacement: Button = %ConfirmReplacement
@onready var _cancel_replacement: Button = %CancelReplacement


func _ready() -> void:
	_close_button.pressed.connect(func() -> void: close(); closed.emit())
	_cancel_replacement.pressed.connect(_show_offers_view)
	_confirm_replacement.pressed.connect(_on_confirm_replacement_pressed)


func present(
	coords: Vector2i,
	merchant_def: TileDefinition,
	player: PlayerState,
	turn_id: int,
	match_generation: int,
	reserve_revision: int,
	offer_definitions: Array[TileDefinition],
	offer_compatibility: Array[bool],
	reserve: Array[TileDefinition],
	capacity: int
) -> void:
	_coords = coords
	_merchant_def = merchant_def
	_player_id = player.id
	_player_name = player.display_name
	_player_gold = player.gold
	_turn_id = turn_id
	_match_generation = match_generation
	_reserve_revision = reserve_revision
	_offer_definitions = offer_definitions
	_offer_compatibility = offer_compatibility
	_reserve = reserve
	_capacity = capacity

	_selected_offer_index = -1
	_selected_offer_def = null
	_selected_replacement_slot = -1

	_feedback.hide()
	_replacement_feedback.hide()
	_update_header_text()
	_build_offers()
	_show_offers_view()


func open() -> void:
	show()
	_close_button.grab_focus()


func close() -> void:
	hide()


func is_in_replacement_view() -> bool:
	return _replacement_view.visible


func get_captured_coords() -> Vector2i:
	return _coords


func get_captured_player_id() -> int:
	return _player_id


func get_captured_turn_id() -> int:
	return _turn_id


func get_captured_generation() -> int:
	return _match_generation


func get_captured_reserve_revision() -> int:
	return _reserve_revision


func handle_cancel() -> void:
	if _replacement_view.visible:
		_show_offers_view()
	else:
		close()
		closed.emit()


func show_rejection() -> void:
	if _replacement_view.visible:
		_replacement_feedback.show()
	else:
		_feedback.show()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _merchant_def != null:
		_update_header_text()
		_build_offers()
		if _selected_offer_def != null:
			_update_replacement_incoming_text()


func _update_header_text() -> void:
	if _merchant_def != null:
		_merchant_title.text = "%s — %s" % [tr(_merchant_def.name_key), tr(&"INSPECTION_OWNER").format({"owner": _player_name})]
	else:
		_merchant_title.text = ""
	_title.text = tr(&"MERCHANT_MODAL_TITLE")
	_treasury.text = tr(&"MERCHANT_TREASURY").format({"gold": _player_gold})
	_capacity_label.text = tr(&"RESERVE_TITLE").format({"count": _reserve.size(), "capacity": _capacity})
	_close_button.text = tr(&"MERCHANT_CLOSE_OFFERS")
	_replacement_instructions.text = tr(&"MERCHANT_REPLACEMENT_INSTRUCTIONS")
	_confirm_replacement.text = tr(&"REPLACEMENT_CONFIRM")
	_cancel_replacement.text = tr(&"BTN_CANCEL")


func _show_offers_view() -> void:
	_replacement_view.hide()
	_offers_view.show()
	_feedback.hide()
	_close_button.grab_focus()


func _build_offers() -> void:
	for child: Node in _offers.get_children():
		_offers.remove_child(child)
		child.queue_free()

	_empty_offers.visible = _offer_definitions.is_empty()

	for i: int in range(_offer_definitions.size()):
		var def: TileDefinition = _offer_definitions[i]
		var placeable: bool = _offer_compatibility[i] if i < _offer_compatibility.size() else false
		_add_offer_card(i, def, placeable)


func _add_offer_card(index: int, def: TileDefinition, placeable: bool) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"TileOffer"
	card.custom_minimum_size = Vector2(280, 0)
	_offers.add_child(card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	card.add_child(column)

	# 1. Illustration
	var illustration := TextureRect.new()
	illustration.custom_minimum_size = Vector2(128, 128)
	illustration.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	illustration.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	illustration.texture = load(def.texture_path) as Texture2D
	column.add_child(illustration)

	# 2. Tile Name
	var tile_name := Label.new()
	tile_name.text = tr(def.name_key)
	tile_name.add_theme_font_size_override(&"font_size", 22)
	tile_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tile_name)

	# 3. Description
	if def.has_description():
		var description := Label.new()
		description.text = tr(def.description_key)
		description.add_theme_font_size_override(&"font_size", 15)
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(description)

	# 4. Production
	var production := Label.new()
	production.theme_type_variation = &"LabelMuted"
	production.add_theme_font_size_override(&"font_size", 15)
	production.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if def.requires_road_connection:
		production.text = tr(&"PROD_ROAD_CONNECTED").format({"amount": def.production_gold})
	elif def.is_periodic:
		production.text = tr(&"PROD_PERIODIC_INTEREST").format({
			"rate": def.periodic_interest_rate_percent,
			"turns": def.periodic_cycle_turns
		})
	elif def.production_gold > 0 and def.production_military == 0 and def.production_faith == 0:
		production.text = tr(&"PROD_GOLD_PER_TURN").format({"amount": def.production_gold})
	elif def.production_military > 0 and def.production_gold == 0 and def.production_faith == 0:
		production.text = tr(&"PROD_MILITARY_PER_TURN").format({"amount": def.production_military})
	elif def.production_faith > 0 and def.production_gold == 0 and def.production_military == 0:
		production.text = tr(&"PROD_FAITH_PER_TURN").format({"amount": def.production_faith})
	else:
		var prod_parts: Array[String] = []
		var is_fr: bool = TranslationServer.get_locale().begins_with("fr")
		if def.production_gold > 0:
			prod_parts.append("+%d or" % def.production_gold if is_fr else "+%d gold" % def.production_gold)
		if def.production_military > 0:
			prod_parts.append("+%d puissance militaire" % def.production_military if is_fr else "+%d military power" % def.production_military)
		if def.production_faith > 0:
			prod_parts.append("+%d foi" % def.production_faith if is_fr else "+%d faith" % def.production_faith)

		if prod_parts.is_empty():
			production.text = tr(&"PROD_NONE")
		else:
			production.text = tr(&"PROD_MULTI").format({"entries": ", ".join(prod_parts)})
	column.add_child(production)

	# 5. Geometric Compatibility
	var compatibility := Label.new()
	compatibility.add_theme_font_size_override(&"font_size", 15)
	compatibility.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compatibility.text = tr(&"STATUS_COMPATIBLE") if placeable else tr(&"STATUS_INCOMPATIBLE")
	compatibility.modulate = Color("#c4de9f") if placeable else Color("#ffb59c")
	column.add_child(compatibility)

	# 6. Costs separator / container
	var separator := HSeparator.new()
	column.add_child(separator)

	# Construction Cost (placement_cost)
	var construction_cost := Label.new()
	construction_cost.theme_type_variation = &"LabelMuted"
	construction_cost.add_theme_font_size_override(&"font_size", 15)
	construction_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cost_gold: int = def.placement_cost_gold
	var cost_mil: int = def.placement_cost_military
	var cost_faith: int = def.placement_cost_faith

	if cost_gold == 0 and cost_mil == 0 and cost_faith == 0:
		construction_cost.text = tr(&"MERCHANT_FREE_CONSTRUCTION")
	else:
		var is_fr: bool = TranslationServer.get_locale().begins_with("fr")
		var parts: Array[String] = []
		if cost_gold > 0:
			parts.append("%d or" % cost_gold if is_fr else "%d gold" % cost_gold)
		if cost_mil > 0:
			parts.append("%d puissance militaire" % cost_mil if is_fr else "%d military power" % cost_mil)
		if cost_faith > 0:
			parts.append("%d foi" % cost_faith if is_fr else "%d faith" % cost_faith)

		if cost_mil == 0 and cost_faith == 0:
			construction_cost.text = tr(&"MERCHANT_CONSTRUCTION_COST").format({"cost": cost_gold})
		else:
			construction_cost.text = tr(&"MERCHANT_CONSTRUCTION_COST_MULTI").format({"costs": ", ".join(parts)})
	column.add_child(construction_cost)

	# Purchase Cost (purchase_price)
	var purchase_cost := Label.new()
	purchase_cost.add_theme_font_size_override(&"font_size", 18)
	purchase_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	purchase_cost.text = tr(&"MERCHANT_PURCHASE_COST").format({"cost": def.purchase_price})

	var is_affordable: bool = (_player_gold >= def.purchase_price)
	if is_affordable:
		purchase_cost.modulate = Color("#d9cbaa")
	else:
		purchase_cost.modulate = Color("#ff847e") # Insufficient funds color (D087, D108, D124)
	column.add_child(purchase_cost)

	# Missing Gold feedback
	if not is_affordable:
		var missing_gold := Label.new()
		var missing: int = def.purchase_price - _player_gold
		missing_gold.text = tr(&"RESTRICTION_INSUFFICIENT_PURCHASE_GOLD").format({"missing": missing})
		missing_gold.add_theme_font_size_override(&"font_size", 13)
		missing_gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		missing_gold.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		missing_gold.modulate = Color("#ff847e")
		column.add_child(missing_gold)

	# 7. Purchase Button
	var button := Button.new()
	button.text = tr(&"MERCHANT_PURCHASE_ACTION")
	button.theme_type_variation = &"PrimaryAction"
	button.custom_minimum_size = Vector2(0, 48)
	button.disabled = not is_affordable
	button.pressed.connect(_on_offer_purchase_pressed.bind(index, def))
	column.add_child(button)


func _on_offer_purchase_pressed(index: int, definition: TileDefinition) -> void:
	if _player_gold < definition.purchase_price:
		return

	if _reserve.size() < _capacity:
		# Direct purchase into free slot (replace_index = -1)
		purchase_requested.emit(
			_coords,
			definition.id,
			_match_generation,
			_turn_id,
			_reserve_revision,
			-1,
			_player_id
		)
	else:
		# Reserve is full: show replacement view
		_show_replacement_view(index, definition)


func _show_replacement_view(offer_index: int, definition: TileDefinition) -> void:
	_selected_offer_index = offer_index
	_selected_offer_def = definition
	_selected_replacement_slot = -1

	_offers_view.hide()
	_replacement_feedback.hide()
	_confirm_replacement.disabled = true

	_update_replacement_incoming_text()

	# Clear and rebuild reserve slot buttons
	for child: Node in _replacement_slots.get_children():
		_replacement_slots.remove_child(child)
		child.queue_free()

	_replacement_slots.columns = mini(3, maxi(1, int(ceil(_capacity / 2.0))))

	var group := ButtonGroup.new()
	for i: int in range(_reserve.size()):
		var slot_def: TileDefinition = _reserve[i]
		var button := Button.new()
		button.custom_minimum_size = Vector2(180, 140)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_constant_override(&"icon_max_width", 72)
		button.icon = load(slot_def.texture_path) as Texture2D
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.toggle_mode = true
		button.button_group = group
		button.text = "%s\n%s" % [tr(&"RESERVE_SLOT").format({"slot": i + 1}), tr(slot_def.name_key)]
		button.pressed.connect(_on_replacement_slot_selected.bind(i))
		_replacement_slots.add_child(button)

	_replacement_view.show()
	_cancel_replacement.grab_focus()


func _update_replacement_incoming_text() -> void:
	if _selected_offer_def == null:
		return
	_incoming_illustration.texture = load(_selected_offer_def.texture_path) as Texture2D
	_incoming_tile_name.text = tr(_selected_offer_def.name_key)
	_incoming_purchase_cost.text = tr(&"MERCHANT_PURCHASE_COST").format({"cost": _selected_offer_def.purchase_price})


func _on_replacement_slot_selected(slot_index: int) -> void:
	_selected_replacement_slot = slot_index
	_confirm_replacement.disabled = false


func _on_confirm_replacement_pressed() -> void:
	if _selected_replacement_slot >= 0 and _selected_offer_def != null:
		purchase_requested.emit(
			_coords,
			_selected_offer_def.id,
			_match_generation,
			_turn_id,
			_reserve_revision,
			_selected_replacement_slot,
			_player_id
		)
