class_name BoardState
extends RefCounted

const _ORTHOGONAL_OFFSETS: Array[Vector2i] = [
	Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP,
]

var _size: Vector2i
var _tiles: Dictionary[Vector2i, TileInstance] = {}


func _init(size: Vector2i) -> void:
	_size = size


func get_size() -> Vector2i:
	return _size


func is_within_bounds(coords: Vector2i) -> bool:
	return coords.x >= 0 and coords.x < _size.x and coords.y >= 0 and coords.y < _size.y


func is_cell_occupied(coords: Vector2i) -> bool:
	return _tiles.has(coords)


func get_tile(coords: Vector2i) -> TileInstance:
	return _tiles.get(coords)


func remove_tile(coords: Vector2i) -> bool:
	if not _tiles.has(coords):
		return false
	_tiles.erase(coords)
	return true


func transfer_tile_ownership(coords: Vector2i, new_owner_id: int) -> bool:
	var tile: TileInstance = _tiles.get(coords)
	if tile == null:
		return false
	tile._owner_id = new_owner_id
	return true


func place_tile(tile: TileInstance) -> bool:
	if tile == null or not is_within_bounds(tile.grid_coords) or is_cell_occupied(tile.grid_coords):
		return false
	_tiles[tile.grid_coords] = tile
	return true


func get_orthogonal_neighbors(coords: Vector2i) -> Array[Vector2i]:
	var neighbors: Array[Vector2i] = []
	if not is_within_bounds(coords):
		return neighbors
	for offset: Vector2i in _ORTHOGONAL_OFFSETS:
		var neighbor: Vector2i = coords + offset
		if is_within_bounds(neighbor):
			neighbors.append(neighbor)
	return neighbors


func get_player_tiles(player_id: int) -> Array[TileInstance]:
	var owned: Array[TileInstance] = []
	for tile: TileInstance in _tiles.values():
		if tile.owner_id == player_id:
			owned.append(tile)
	return owned
