class_name PlacementValidator
extends RefCounted


static func validate_placement(
	board: BoardState,
	player: PlayerState,
	coords: Vector2i,
	definition: TileDefinition,
	catalog: TileCatalog
) -> PlacementDiagnostics:
	var result := PlacementDiagnostics.new()
	if board == null or player == null:
		return result

	result.is_in_bounds = board.is_within_bounds(coords)
	if not result.is_in_bounds:
		return result

	result.is_empty = not board.is_cell_occupied(coords)
	result.has_allowance = player.placement_allowance > 0
	result.is_definition_valid = definition != null and definition.is_valid_definition()

	if not result.is_definition_valid or catalog == null:
		return result

	for direction: int in TileDefinition.DIRECTIONS:
		var offset: Vector2i = TileDefinition.get_direction_offset(direction)
		var neighbor_coords: Vector2i = coords + offset
		if not board.is_within_bounds(neighbor_coords):
			continue
		var neighbor_tile: TileInstance = board.get_tile(neighbor_coords)
		if neighbor_tile == null:
			continue

		if neighbor_tile.owner_id == player.id:
			result.has_friendly_neighbor = true

		var neighbor_def: TileDefinition = catalog.get_definition(neighbor_tile.definition_id)
		if neighbor_def == null or not neighbor_def.is_valid_definition():
			result.mismatched_directions.append(direction)
			continue

		var candidate_edge: StringName = definition.get_edge(direction)
		var opposite_dir: int = TileDefinition.get_opposite_direction(direction)
		var neighbor_edge: StringName = neighbor_def.get_edge(opposite_dir)

		if candidate_edge != neighbor_edge:
			result.mismatched_directions.append(direction)

	result.is_valid = result.is_in_bounds \
		and result.is_empty \
		and result.has_allowance \
		and result.has_friendly_neighbor \
		and result.is_definition_valid \
		and result.mismatched_directions.is_empty()

	return result


static func can_place(
	board: BoardState,
	player: PlayerState,
	coords: Vector2i,
	definition: TileDefinition = null,
	catalog: TileCatalog = null
) -> bool:
	if definition != null and catalog != null:
		return validate_placement(board, player, coords, definition, catalog).is_valid

	if player.placement_allowance <= 0 or not board.is_within_bounds(coords):
		return false
	if board.is_cell_occupied(coords):
		return false
	for neighbor: Vector2i in board.get_orthogonal_neighbors(coords):
		var tile: TileInstance = board.get_tile(neighbor)
		if tile != null and tile.owner_id == player.id:
			return true
	return false
