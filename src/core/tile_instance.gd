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

var placement_sequence: int = 0
var periodic_cycle_progress: int = 0
var orientation: int = 0
var purchase_allowance: int = 0
var merchant_offers: Array[StringName] = []

var _definition_id: StringName
var _owner_id: int
var _grid_coords: Vector2i


func _init(tile_id: StringName, player_id: int, coords: Vector2i, quarter_turns: int = 0) -> void:
	_definition_id = tile_id
	_owner_id = player_id
	_grid_coords = coords
	orientation = quarter_turns


func copy() -> TileInstance:
	var dup := TileInstance.new(_definition_id, _owner_id, _grid_coords, orientation)
	dup.placement_sequence = placement_sequence
	dup.periodic_cycle_progress = periodic_cycle_progress
	dup.purchase_allowance = purchase_allowance
	dup.merchant_offers = merchant_offers.duplicate()
	return dup
