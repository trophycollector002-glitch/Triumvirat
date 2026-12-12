class_name TileCatalog
extends RefCounted

const HOUSE_ID: StringName = &"house"
const _HOUSE := preload("res://src/data/tiles/house.tres")

# The single entry is fixed for I01. The Resource is local to this catalog.
var _house: TileDefinition = _HOUSE.duplicate()


func get_definition(definition_id: StringName) -> TileDefinition:
	if definition_id == _house.id:
		return _house
	return null
