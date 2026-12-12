class_name TileInstance
extends RefCounted

var definition_id: StringName:
	get:
		return _definition_id
var owner_id: int:
	get:
		return _owner_id
var grid_coords: Vector2i:
	get:
		return _grid_coords

var _definition_id: StringName
var _owner_id: int
var _grid_coords: Vector2i


func _init(tile_id: StringName, player_id: int, coords: Vector2i) -> void:
	_definition_id = tile_id
	_owner_id = player_id
	_grid_coords = coords
