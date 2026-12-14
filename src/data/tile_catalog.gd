class_name TileCatalog
extends RefCounted

const HOUSE_ID: StringName = &"house"
const STRAIGHT_ROAD_ID: StringName = &"straight_road"
const ROAD_CURVE_ID: StringName = &"road_curve"
const ROAD_END_ID: StringName = &"road_end"
const TRADING_POST_ID: StringName = &"trading_post"
const BANK_ID: StringName = &"bank"

const _HOUSE := preload("res://src/data/tiles/house.tres")
const _STRAIGHT_ROAD := preload("res://src/data/tiles/straight_road.tres")
const _ROAD_CURVE := preload("res://src/data/tiles/road_curve.tres")
const _ROAD_END := preload("res://src/data/tiles/road_end.tres")
const _TRADING_POST := preload("res://src/data/tiles/trading_post.tres")
const _BANK := preload("res://src/data/tiles/bank.tres")

var _definitions: Dictionary[StringName, TileDefinition] = {}
var _ordered_definitions: Array[TileDefinition] = []


func _init() -> void:
	_register_definition(_HOUSE)
	_register_definition(_STRAIGHT_ROAD)
	_register_definition(_ROAD_CURVE)
	_register_definition(_ROAD_END)
	_register_definition(_TRADING_POST)
	_register_definition(_BANK)


func get_definition(definition_id: StringName) -> TileDefinition:
	return _definitions.get(definition_id)


func has_definition(definition_id: StringName) -> bool:
	return _definitions.has(definition_id)


func get_all_definitions() -> Array[TileDefinition]:
	return _ordered_definitions.duplicate()


func register_definition(source: TileDefinition) -> void:
	_register_definition(source)


func _register_definition(source: TileDefinition) -> void:
	if source == null or not source.is_valid_definition():
		return
	if _definitions.has(source.id):
		return
	if not source.orientation_textures.is_empty():
		for orientation: int in source.get_allowed_orientations():
			if not ResourceLoader.exists(source.get_texture_path(orientation), "Texture2D"):
				return
	var definition: TileDefinition = source.duplicate(true)
	_definitions[definition.id] = definition
	_ordered_definitions.append(definition)
