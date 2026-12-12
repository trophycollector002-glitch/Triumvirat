class_name PlacementValidator
extends RefCounted


static func can_place(board: BoardState, player: PlayerState, coords: Vector2i) -> bool:
	if player.placement_allowance <= 0 or not board.is_within_bounds(coords):
		return false
	if board.is_cell_occupied(coords):
		return false
	for neighbor: Vector2i in board.get_orthogonal_neighbors(coords):
		var tile: TileInstance = board.get_tile(neighbor)
		if tile != null and tile.owner_id == player.id:
			return true
	return false
