class_name TileInformation
extends VBoxContainer

signal rotation_requested(step: int)

var _definition: TileDefinition
var _orientation: int = 0
var _can_rotate: bool = false
var _player_gold: int = -1

# Inspection state
var _is_inspection: bool = false
var _inspected_tile: TileInstance
var _condition_met: bool = false
var _owner_name: String = ""
var _owner_color: Color = Color.WHITE

@onready var _illustration: TextureRect = %Illustration
@onready var _tile_name: Label = %TileName
@onready var _owner: Label = %Owner
@onready var _description: Label = %Description
@onready var _production: Label = %Production
@onready var _status: Label = %Status
@onready var _cost: Label = %Cost
@onready var _compatibility: Label = %Compatibility
@onready var _rotation_controls: HBoxContainer = %RotationControls


func _ready() -> void:
	%RotateCounterclockwise.pressed.connect(func() -> void: rotation_requested.emit(-1))
	%RotateClockwise.pressed.connect(func() -> void: rotation_requested.emit(1))


func show_tile(definition: TileDefinition, orientation: int = 0, can_rotate: bool = false, player_gold: int = -1) -> void:
	_is_inspection = false
	_definition = definition
	_orientation = orientation
	_can_rotate = can_rotate
	_player_gold = player_gold
	_inspected_tile = null

	_owner.hide()
	_status.hide()
	_compatibility.hide()

	_illustration.texture = load(definition.get_texture_path(orientation)) as Texture2D
	_rotation_controls.visible = can_rotate and not definition.orientation_textures.is_empty()
	_update_text()


func show_inspected_tile(tile: TileInstance, definition: TileDefinition, condition_met: bool, owner_name: String, owner_color: Color) -> void:
	_is_inspection = true
	_definition = definition
	_inspected_tile = tile
	_orientation = tile.orientation
	_can_rotate = false
	_player_gold = -1
	_condition_met = condition_met
	_owner_name = owner_name
	_owner_color = owner_color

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

	# Production information derived from metadata (D078, D089)
	if _definition.requires_road_connection:
		_production.text = tr(&"PROD_ROAD_CONNECTED").format({"amount": _definition.base_gold_production})
	elif _definition.base_gold_production > 0:
		_production.text = tr(&"PROD_GOLD_PER_TURN").format({"amount": _definition.base_gold_production})
	elif _definition.is_periodic:
		_production.text = tr(&"PROD_PERIODIC_INTEREST").format({
			"rate": _definition.periodic_interest_rate_percent,
			"turns": _definition.periodic_cycle_turns
		})
	else:
		_production.text = tr(&"PROD_NONE")

	if _is_inspection:
		_update_inspection_text()
	else:
		_update_construction_cost_text()


func _update_inspection_text() -> void:
	_cost.hide()
	_owner.text = tr(&"INSPECTION_OWNER").format({"owner": _owner_name})
	_owner.modulate = _owner_color.lightened(0.35)
	_owner.show()

	if _definition.requires_road_connection:
		if _condition_met:
			_status.text = tr(&"INSPECTION_CONDITION_ACTIVE").format({"amount": _definition.base_gold_production})
			_status.modulate = Color("#c4de9f")
		else:
			_status.text = tr(&"INSPECTION_CONDITION_INACTIVE")
			_status.modulate = Color("#ffb59c")
		_status.show()
	elif _definition.is_periodic and _inspected_tile != null:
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
		_status.hide()


func _update_construction_cost_text() -> void:
	_owner.hide()
	_status.hide()
	_cost.show()

	if _definition.placement_cost == 0:
		_cost.text = tr(&"COST_FREE")
		_cost.modulate = Color("#d9cbaa")
	else:
		_cost.text = tr(&"COST_AMOUNT").format({"cost": _definition.placement_cost})
		if _player_gold >= 0 and _player_gold < _definition.placement_cost:
			_cost.modulate = Color("#ff847e") # Red text if unaffordable (D087, D098)
		else:
			_cost.modulate = Color("#d9cbaa")
