class_name TileInformation
extends VBoxContainer

signal rotation_requested(step: int)

var _definition: TileDefinition

@onready var _illustration: TextureRect = %Illustration
@onready var _tile_name: Label = %TileName
@onready var _description: Label = %Description
@onready var _production: Label = %Production
@onready var _compatibility: Label = %Compatibility
@onready var _rotation_controls: HBoxContainer = %RotationControls


func _ready() -> void:
	%RotateCounterclockwise.pressed.connect(func() -> void: rotation_requested.emit(-1))
	%RotateClockwise.pressed.connect(func() -> void: rotation_requested.emit(1))


func show_tile(definition: TileDefinition, orientation: int = 0, can_rotate: bool = false) -> void:
	_definition = definition
	_illustration.texture = load(definition.get_texture_path(orientation)) as Texture2D
	_rotation_controls.visible = can_rotate and not definition.orientation_textures.is_empty()
	_update_text()


func show_compatibility(placeable: bool) -> void:
	_compatibility.text = "STATUS_COMPATIBLE" if placeable else "STATUS_INCOMPATIBLE"
	_compatibility.modulate = Color("#c4de9f") if placeable else Color("#ffb59c")
	_compatibility.show()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _definition != null:
		_update_text()


func _update_text() -> void:
	_tile_name.text = _definition.name_key
	if _definition.has_description():
		_description.text = _definition.description_key
		_description.show()
	else:
		_description.text = ""
		_description.hide()
	_production.text = "PROD_NONE" if _definition.base_gold_production == 0 else (
		tr(&"PROD_GOLD_PER_TURN").format({"amount": _definition.base_gold_production}))
