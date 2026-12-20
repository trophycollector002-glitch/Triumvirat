class_name TileCatalog
extends RefCounted

const HOUSE_ID: StringName = &"house"
const STRAIGHT_ROAD_ID: StringName = &"straight_road"
const ROAD_CURVE_ID: StringName = &"road_curve"
const ROAD_END_ID: StringName = &"road_end"
const TRADING_POST_ID: StringName = &"trading_post"
const BANK_ID: StringName = &"bank"
const GENERAL_MARKET_ID: StringName = &"general_market"
const MATERIALS_MERCHANT_ID: StringName = &"materials_merchant"
const MERCHANTS_GUILD_ID: StringName = &"merchants_guild"
const BARRACKS_ID: StringName = &"barracks"
const CHURCH_ID: StringName = &"church"

const _HOUSE := preload("res://src/data/tiles/house.tres")
const _STRAIGHT_ROAD := preload("res://src/data/tiles/straight_road.tres")
const _ROAD_CURVE := preload("res://src/data/tiles/road_curve.tres")
const _ROAD_END := preload("res://src/data/tiles/road_end.tres")
const _TRADING_POST := preload("res://src/data/tiles/trading_post.tres")
const _BANK := preload("res://src/data/tiles/bank.tres")
const _GENERAL_MARKET := preload("res://src/data/tiles/general_market.tres")
const _MATERIALS_MERCHANT := preload("res://src/data/tiles/materials_merchant.tres")
const _MERCHANTS_GUILD := preload("res://src/data/tiles/merchants_guild.tres")
const _BARRACKS := preload("res://src/data/tiles/barracks.tres")
const _CHURCH := preload("res://src/data/tiles/church.tres")

var _definitions: Dictionary[StringName, TileDefinition] = {}
var _ordered_definitions: Array[TileDefinition] = []


func _init() -> void:
	_register_definition(_HOUSE)
	_register_definition(_STRAIGHT_ROAD)
	_register_definition(_ROAD_CURVE)
	_register_definition(_ROAD_END)
	_register_definition(_TRADING_POST)
	_register_definition(_BANK)
	_register_definition(_GENERAL_MARKET)
	_register_definition(_MATERIALS_MERCHANT)
	_register_definition(_MERCHANTS_GUILD)
	_register_definition(_BARRACKS)
	_register_definition(_CHURCH)


func get_definition(definition_id: StringName) -> TileDefinition:
	return _definitions.get(definition_id)


func has_definition(definition_id: StringName) -> bool:
	return _definitions.has(definition_id)


func get_all_definitions() -> Array[TileDefinition]:
	return _ordered_definitions.duplicate()


func get_merchant_catalog(merchant_id: StringName) -> Array[TileDefinition]:
	var merchant_def := get_definition(merchant_id)
	if merchant_def == null or not merchant_def.is_merchant:
		return []
	var result: Array[TileDefinition] = []
	for cat_id: StringName in merchant_def.merchant_catalog_ids:
		var def := get_definition(cat_id)
		if def != null:
			result.append(def)
	return result


func is_catalog_valid() -> bool:
	for def: TileDefinition in _ordered_definitions:
		if not def.is_valid_definition():
			return false
		if def.is_merchant:
			for cat_id: StringName in def.merchant_catalog_ids:
				if not has_definition(cat_id):
					return false
	return true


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
