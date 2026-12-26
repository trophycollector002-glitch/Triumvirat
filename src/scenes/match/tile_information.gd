class_name TileInformation
extends VBoxContainer

signal rotation_requested(step: int)
signal consult_offers_requested(coords: Vector2i)
signal attack_requested(coords: Vector2i)

var _definition: TileDefinition
var _orientation: int = 0
var _can_rotate: bool = false
var _player_gold: int = -1
var _player_military: int = -1
var _player_faith: int = -1
var _max_physical: int = 1
var _max_loyalty: int = 1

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
@onready var _production_amounts: ResourceAmountsBar = %ProductionAmounts
@onready var _status: Label = %Status
@onready var _cost: Label = %Cost
@onready var _cost_amounts: ResourceAmountsBar = %CostAmounts
@onready var _compatibility: Label = %Compatibility
@onready var _rotation_controls: HBoxContainer = %RotationControls
@onready var _merchant_action: VBoxContainer = %MerchantAction
@onready var _merchant_status: Label = %MerchantStatusLabel
@onready var _consult_offers: Button = %ConsultOffersButton

@onready var _integrity: Label = %IntegrityLabel
@onready var _confrontation_action: VBoxContainer = %ConfrontationAction
@onready var _ability_name: Label = %AbilityNameLabel
@onready var _ability_details: Label = %AbilityDetailsLabel
@onready var _ability_costs: ResourceAmountsBar = %AbilityCostAmounts
@onready var _ability_status: Label = %AbilityStatusLabel
@onready var _attack_btn: Button = %AttackButton


func _ready() -> void:
	%RotateCounterclockwise.pressed.connect(func() -> void: rotation_requested.emit(-1))
	%RotateClockwise.pressed.connect(func() -> void: rotation_requested.emit(1))
	_consult_offers.pressed.connect(_on_consult_offers_pressed)
	_attack_btn.pressed.connect(_on_attack_pressed)


func _on_consult_offers_pressed() -> void:
	if _inspected_tile != null and _definition != null and _definition.is_merchant:
		consult_offers_requested.emit(_inspected_tile.grid_coords)


func _on_attack_pressed() -> void:
	if _inspected_tile != null and _definition != null and _definition.has_offensive_ability:
		attack_requested.emit(_inspected_tile.grid_coords)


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
	_integrity.hide()
	_confrontation_action.hide()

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
	can_act: bool = false,
	max_physical_integrity: int = 1,
	max_religious_loyalty: int = 1,
	player_military: int = -1,
	player_faith: int = -1
) -> void:
	_is_inspection = true
	_definition = definition
	_inspected_tile = tile
	_orientation = tile.orientation
	_can_rotate = false
	_player_gold = -1
	_player_military = player_military
	_player_faith = player_faith
	_condition_met = condition_met
	_owner_name = owner_name
	_owner_color = owner_color
	_is_owned = is_owned
	_can_act = can_act

	# Store max gauges temporarily in unused fields or explicitly (we can just format it immediately, but _update_text is called later)
	# Let's add them as class variables to pass them to _update_inspection_text
	_max_physical = max_physical_integrity
	_max_loyalty = max_religious_loyalty

	_rotation_controls.hide()
	_cost.hide()
	_compatibility.hide()
	_integrity.hide()
	_confrontation_action.hide()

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
		_production_amounts.clear_amounts()
	elif _definition.is_periodic:
		_production.text = tr(&"PROD_PERIODIC_INTEREST").format({
			"rate": _definition.periodic_interest_rate_percent,
			"turns": _definition.periodic_cycle_turns
		})
		_production_amounts.clear_amounts()
	elif _definition.production_gold == 0 and _definition.production_military == 0 and _definition.production_faith == 0:
		_production.text = tr(&"PROD_NONE")
		_production_amounts.clear_amounts()
	elif _definition.production_gold > 0 and _definition.production_military == 0 and _definition.production_faith == 0:
		_production.text = tr(&"PROD_GOLD_PER_TURN").format({"amount": _definition.production_gold})
		_production_amounts.set_resources(_definition.production_gold, 0, 0, -1, -1, -1, true)
	elif _definition.production_military > 0 and _definition.production_gold == 0 and _definition.production_faith == 0:
		_production.text = tr(&"PROD_MILITARY_PER_TURN").format({"amount": _definition.production_military})
		_production_amounts.set_resources(0, _definition.production_military, 0, -1, -1, -1, true)
	elif _definition.production_faith > 0 and _definition.production_gold == 0 and _definition.production_military == 0:
		_production.text = tr(&"PROD_FAITH_PER_TURN").format({"amount": _definition.production_faith})
		_production_amounts.set_resources(0, 0, _definition.production_faith, -1, -1, -1, true)
	else:
		_production.text = tr(&"PROD_PREFIX")
		_production_amounts.set_resources(
			_definition.production_gold,
			_definition.production_military,
			_definition.production_faith,
			-1, -1, -1,
			true
		)

	if _is_inspection:
		_update_inspection_text()
	else:
		_update_construction_cost_text()


func _update_inspection_text() -> void:
	_cost.hide()
	_cost_amounts.clear_amounts()
	_owner.text = tr(&"INSPECTION_OWNER").format({"owner": _owner_name})
	_owner.modulate = _owner_color.lightened(0.35)
	_owner.show()

	if _inspected_tile != null:
		_integrity.text = tr(&"INSPECTION_INTEGRITY").format({
			"current": _inspected_tile.physical_integrity,
			"max": _max_physical
		})
		_integrity.show()

		if _definition.has_offensive_ability:
			_confrontation_action.show()
			_ability_name.text = tr(&"ABILITY_NAME_MILITARY") if _definition.offensive_pillar == ResourceType.Type.MILITARY else tr(&"ABILITY_NAME_RELIGIOUS")
			_ability_details.text = tr(&"ABILITY_DETAILS").format({
				"power": _definition.offensive_power,
				"range": _definition.offensive_range
			})
			_ability_costs.set_resources(
				_definition.offensive_cost_military if _definition.offensive_pillar == ResourceType.Type.GOLD else 0, # Hack for passing cost mapping, let's use the explicit amounts
				_definition.offensive_cost_military,
				_definition.offensive_cost_faith,
				-1, -1, -1, false
			)
			# Hide gold since cost is either mil or faith
			if _definition.offensive_cost_military > 0:
				_ability_costs.set_resources(0, _definition.offensive_cost_military, 0, -1, _player_military, -1, false)
			else:
				_ability_costs.set_resources(0, 0, _definition.offensive_cost_faith, -1, -1, _player_faith, false)

			_attack_btn.text = tr(&"BTN_ATTACK") if _definition.offensive_pillar == ResourceType.Type.MILITARY else tr(&"BTN_INFLUENCE")

			if _is_owned and _can_act:
				if _inspected_tile.is_active_ability_locked:
					_attack_btn.hide()
					_ability_status.text = tr(&"STATUS_ABILITY_LOCKED")
					_ability_status.show()
				elif _inspected_tile.offensive_cooldown_turns > 0:
					_attack_btn.hide()
					_ability_status.text = tr(&"STATUS_COOLDOWN").format({"turns": _inspected_tile.offensive_cooldown_turns})
					_ability_status.show()
				else:
					_ability_status.hide()
					_attack_btn.show()

					var affordable = true
					if _definition.offensive_pillar == ResourceType.Type.MILITARY and _player_military < _definition.offensive_cost_military:
						affordable = false
					if _definition.offensive_pillar == ResourceType.Type.FAITH and _player_faith < _definition.offensive_cost_faith:
						affordable = false

					_attack_btn.disabled = not affordable
			else:
				_attack_btn.hide()
				if _inspected_tile.is_active_ability_locked:
					_ability_status.text = tr(&"STATUS_ABILITY_LOCKED")
				elif _inspected_tile.offensive_cooldown_turns > 0:
					_ability_status.text = tr(&"STATUS_COOLDOWN").format({"turns": _inspected_tile.offensive_cooldown_turns})
				else:
					_ability_status.text = tr(&"STATUS_READY")
				_ability_status.show()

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
		_cost_amounts.clear_amounts()
	else:
		if cost_mil == 0 and cost_faith == 0:
			_cost.text = tr(&"COST_AMOUNT").format({"cost": cost_gold})
		else:
			_cost.text = tr(&"COST_MULTI_PREFIX")

		_cost_amounts.set_resources(
			cost_gold, cost_mil, cost_faith,
			_player_gold, _player_military, _player_faith,
			false
		)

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
