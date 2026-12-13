class_name TileInformation
extends VBoxContainer

var _definition: TileDefinition

@onready var _illustration: TextureRect = %Illustration
@onready var _tile_name: Label = %TileName
@onready var _description: Label = %Description
@onready var _production: Label = %Production
@onready var _compatibility: Label = %Compatibility


func show_tile(definition: TileDefinition) -> void:
	_definition = definition
	_illustration.texture = load(definition.texture_path) as Texture2D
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
