class_name TileInformation
extends VBoxContainer

signal rotation_requested(step: int)
signal consult_offers_requested(coords: Vector2i)

var _definition: TileDefinition
var _orientation: int = 0
var _can_rotate: bool = false
var _player_gold: int = -1
var _player_military: int = -1
var _player_faith: int = -1

# Inspection state
var _is_inspection: bool = false
var _inspected_tile: TileInstance
var _condition_met: bool = false
var _owner_name: String = ""
var _owner_color: Color = Color.WHITE
var _is_owned: bool = false
var _can_act: bool = false

@onready var _illustration: TextureRect = %Illustration
@onready var _tile_name: Label = %TileName
@onready var _owner: Label = %Owner
@onready var _description: Label = %Description
@onready var _production: Label = %Production
@onready var _status: Label = %Status
@onready var _cost: Label = %Cost
@onready var _compatibility: Label = %Compatibility
@onready var _rotation_controls: HBoxContainer = %RotationControls
@onready var _merchant_action: VBoxContainer = %MerchantAction
@onready var _merchant_status: Label = %MerchantStatusLabel
@onready var _consult_offers: Button = %ConsultOffersButton


func _ready() -> void:
	%RotateCounterclockwise.pressed.connect(func() -> void: rotation_requested.emit(-1))
	%RotateClockwise.pressed.connect(func() -> void: rotation_requested.emit(1))
	_consult_offers.pressed.connect(_on_consult_offers_pressed)


func _on_consult_offers_pressed() -> void:
	if _inspected_tile != null and _definition != null and _definition.is_merchant:
		consult_offers_requested.emit(_inspected_tile.grid_coords)


func show_tile(
	definition: TileDefinition,
	orientation: int = 0,
	can_rotate: bool = false,
	player_gold: int = -1,
	player_military: int = -1,
	player_faith: int = -1
) -> void:
	_is_inspection = false
	_definition = definition
	_orientation = orientation
	_can_rotate = can_rotate
	_player_gold = player_gold
	_player_military = player_military
	_player_faith = player_faith
	_inspected_tile = null
	_is_owned = false
	_can_act = false

	_owner.hide()
	_status.hide()
	_compatibility.hide()
	_merchant_action.hide()

	_illustration.texture = load(definition.get_texture_path(orientation)) as Texture2D
	_rotation_controls.visible = can_rotate and not definition.orientation_textures.is_empty()
	_update_text()


func show_inspected_tile(
	tile: TileInstance,
	definition: TileDefinition,
	condition_met: bool,
	owner_name: String,
	owner_color: Color,
	is_owned: bool = false,
	can_act: bool = false
) -> void:
	_is_inspection = true
	_definition = definition
	_inspected_tile = tile
	_orientation = tile.orientation
	_can_rotate = false
	_player_gold = -1
	_player_military = -1
	_player_faith = -1
	_condition_met = condition_met
	_owner_name = owner_name
	_owner_color = owner_color
	_is_owned = is_owned
	_can_act = can_act

	_rotation_controls.hide()
	_cost.hide()
	_compatibility.hide()

	_illustration.texture = load(definition.get_texture_path(tile.orientation)) as Texture2D
	_update_text()


func show_compatibility(placeable: bool) -> void:
	_compatibility.text = "STATUS_COMPATIBLE" if placeable else "STATUS_INCOMPATIBLE"
	_compatibility.modulate = Color("#c4de9f") if placeable else Color("#ffb59c")
	_compatibility.show()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _definition != null:
		_update_text()


func _update_text() -> void:
	if _definition == null:
		return

	_tile_name.text = _definition.name_key

	if _definition.has_description():
		_description.text = _definition.description_key
		_description.show()
	else:
		_description.text = ""
		_description.hide()

	# Production information derived from metadata (D078, D089, D133, D140)
	if _definition.requires_road_connection:
		_production.text = tr(&"PROD_ROAD_CONNECTED").format({"amount": _definition.production_gold})
	elif _definition.is_periodic:
		_production.text = tr(&"PROD_PERIODIC_INTEREST").format({
			"rate": _definition.periodic_interest_rate_percent,
			"turns": _definition.periodic_cycle_turns
		})
	elif _definition.production_gold > 0 and _definition.production_military == 0 and _definition.production_faith == 0:
		_production.text = tr(&"PROD_GOLD_PER_TURN").format({"amount": _definition.production_gold})
	elif _definition.production_military > 0 and _definition.production_gold == 0 and _definition.production_faith == 0:
		_production.text = tr(&"PROD_MILITARY_PER_TURN").format({"amount": _definition.production_military})
	elif _definition.production_faith > 0 and _definition.production_gold == 0 and _definition.production_military == 0:
		_production.text = tr(&"PROD_FAITH_PER_TURN").format({"amount": _definition.production_faith})
	else:
		var prod_parts: Array[String] = []
		var is_fr: bool = TranslationServer.get_locale().begins_with("fr")
		if _definition.production_gold > 0:
			prod_parts.append("+%d or" % _definition.production_gold if is_fr else "+%d gold" % _definition.production_gold)
		if _definition.production_military > 0:
			prod_parts.append("+%d puissance militaire" % _definition.production_military if is_fr else "+%d military power" % _definition.production_military)
		if _definition.production_faith > 0:
			prod_parts.append("+%d foi" % _definition.production_faith if is_fr else "+%d faith" % _definition.production_faith)

		if prod_parts.is_empty():
			_production.text = tr(&"PROD_NONE")
		else:
			_production.text = tr(&"PROD_MULTI").format({"entries": ", ".join(prod_parts)})

	if _is_inspection:
		_update_inspection_text()
	else:
		_update_construction_cost_text()


func _update_inspection_text() -> void:
	_cost.hide()
	_owner.text = tr(&"INSPECTION_OWNER").format({"owner": _owner_name})
	_owner.modulate = _owner_color.lightened(0.35)
	_owner.show()

	if _definition.is_merchant:
		if _definition.base_gold_production > 0:
			if _condition_met:
				_status.text = tr(&"INSPECTION_CONDITION_ACTIVE").format({"amount": _definition.base_gold_production})
				_status.modulate = Color("#c4de9f")
			else:
				_status.text = tr(&"INSPECTION_CONDITION_INACTIVE")
				_status.modulate = Color("#ffb59c")
			_status.show()
		else:
			_status.hide()

		_merchant_action.show()
		_consult_offers.text = tr(&"MERCHANT_CONSULT_OFFERS")
		if _is_owned and _can_act:
			_consult_offers.show()
			if _condition_met and _inspected_tile != null and _inspected_tile.purchase_allowance > 0:
				_consult_offers.disabled = false
				_merchant_status.text = tr(&"MERCHANT_STATUS_READY")
				_merchant_status.modulate = Color("#c4de9f")
			elif not _condition_met:
				_consult_offers.disabled = true
				_merchant_status.text = tr(&"RESTRICTION_MERCHANT_DISCONNECTED")
				_merchant_status.modulate = Color("#ffb59c")
			else:
				_consult_offers.disabled = true
				_merchant_status.text = tr(&"RESTRICTION_MERCHANT_ALREADY_USED")
				_merchant_status.modulate = Color("#d9cbaa")
		else:
			_consult_offers.hide()
			if not _condition_met:
				_merchant_status.text = tr(&"MERCHANT_STATUS_DISCONNECTED")
				_merchant_status.modulate = Color("#ffb59c")
			elif _inspected_tile != null and _inspected_tile.purchase_allowance > 0:
				_merchant_status.text = tr(&"MERCHANT_STATUS_READY")
				_merchant_status.modulate = Color("#c4de9f")
			else:
				_merchant_status.text = tr(&"MERCHANT_STATUS_USED")
				_merchant_status.modulate = Color("#d9cbaa")
	elif _definition.requires_road_connection:
		_merchant_action.hide()
		if _condition_met:
			_status.text = tr(&"INSPECTION_CONDITION_ACTIVE").format({"amount": _definition.base_gold_production})
			_status.modulate = Color("#c4de9f")
		else:
			_status.text = tr(&"INSPECTION_CONDITION_INACTIVE")
			_status.modulate = Color("#ffb59c")
		_status.show()
	elif _definition.is_periodic and _inspected_tile != null:
		_merchant_action.hide()
		if _inspected_tile.periodic_cycle_progress >= _definition.periodic_cycle_turns - 1:
			_status.text = tr(&"INSPECTION_CYCLE_DUE").format({"rate": _definition.periodic_interest_rate_percent})
			_status.modulate = Color("#c4de9f")
		else:
			_status.text = tr(&"INSPECTION_CYCLE_PROGRESS").format({
				"progress": _inspected_tile.periodic_cycle_progress,
				"turns": _definition.periodic_cycle_turns
			})
			_status.modulate = Color("#d9cbaa")
		_status.show()
	else:
		_merchant_action.hide()
		_status.hide()


func _update_construction_cost_text() -> void:
	_owner.hide()
	_status.hide()
	_merchant_action.hide()
	_cost.show()

	var cost_gold: int = _definition.placement_cost_gold
	var cost_mil: int = _definition.placement_cost_military
	var cost_faith: int = _definition.placement_cost_faith

	if cost_gold == 0 and cost_mil == 0 and cost_faith == 0:
		_cost.text = tr(&"COST_FREE")
		_cost.modulate = Color("#d9cbaa")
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
			_cost.text = tr(&"COST_AMOUNT").format({"cost": cost_gold})
		else:
			_cost.text = tr(&"COST_MULTI").format({"costs": ", ".join(parts)})

		var affordable: bool = true
		if _player_gold >= 0 and _player_gold < cost_gold:
			affordable = false
		if _player_military >= 0 and _player_military < cost_mil:
			affordable = false
		if _player_faith >= 0 and _player_faith < cost_faith:
			affordable = false

		if affordable:
			_cost.modulate = Color("#d9cbaa")
		else:
			_cost.modulate = Color("#ff847e") # Red text if unaffordable (D087, D098)
