class_name ProductionService
extends RefCounted

const MAX_TREASURY: int = 2147483647


class ProductionResult extends RefCounted:
	var starting_gold: int = 0
	var credited_gold: int = 0
	var resulting_gold: int = 0
	var is_victory: bool = false
	var gain_records: Array[Dictionary] = []
	var updated_cycle_progress: Dictionary = {} # Vector2i -> int

	func copy() -> ProductionResult:
		var dup := ProductionResult.new()
		dup.starting_gold = starting_gold
		dup.credited_gold = credited_gold
		dup.resulting_gold = resulting_gold
		dup.is_victory = is_victory
		dup.gain_records = []
		for record: Dictionary in gain_records:
			dup.gain_records.append(record.duplicate(true))
		dup.updated_cycle_progress = updated_cycle_progress.duplicate()
		return dup


static func is_road_connected(
	board: BoardState,
	tile: TileInstance,
	def: TileDefinition,
	catalog: TileCatalog
) -> bool:
	if board == null or tile == null or def == null or catalog == null:
		return false
	if not def.requires_road_connection:
		return true

	var candidate_edges: Array[int] = def.get_road_connection_edges()
	if candidate_edges.is_empty():
		return false

	for base_edge: int in candidate_edges:
		var direction: int = posmod(base_edge + tile.orientation, TileDefinition.DIRECTIONS.size())
		var offset: Vector2i = TileDefinition.get_direction_offset(direction)
		var neighbor_coords: Vector2i = tile.grid_coords + offset
		if not board.is_within_bounds(neighbor_coords):
			continue
		var neighbor_tile: TileInstance = board.get_tile(neighbor_coords)
		if neighbor_tile == null:
			continue

		# Check neighbor ownership condition (D090, D117)
		match def.road_connection_ownership:
			TileDefinition.OwnershipMode.ANY:
				pass
			TileDefinition.OwnershipMode.OWN:
				if neighbor_tile.owner_id != tile.owner_id:
					continue
			TileDefinition.OwnershipMode.OPPONENT:
				if neighbor_tile.owner_id == tile.owner_id:
					continue
			_:
				continue

		# Check that our configured edge is ROAD
		var our_edge: StringName = def.get_edge(direction, tile.orientation)
		if our_edge != TileDefinition.EDGE_ROAD:
			continue

		# Check that neighbor's contacting edge is ROAD
		var neighbor_def: TileDefinition = catalog.get_definition(neighbor_tile.definition_id)
		if neighbor_def == null or not neighbor_def.is_valid_definition():
			continue
		var opposite_dir: int = TileDefinition.get_opposite_direction(direction)
		var neighbor_edge: StringName = neighbor_def.get_edge(opposite_dir, neighbor_tile.orientation)
		if neighbor_edge == TileDefinition.EDGE_ROAD:
			return true

	return false


## Returns whether the tile's production condition is satisfied.
## Tiles without special conditions (House, Roads, Banks) return true.
static func is_tile_condition_met(board: BoardState, coords: Vector2i, catalog: TileCatalog) -> bool:
	if board == null or catalog == null:
		return false
	var tile: TileInstance = board.get_tile(coords)
	if tile == null:
		return false
	var def: TileDefinition = catalog.get_definition(tile.definition_id)
	if def == null:
		return false
	if not def.requires_road_connection:
		return true
	return is_road_connected(board, tile, def, catalog)


## Pure, deterministic, read-only calculation for both forecasting and actual resolution (P03-T01).
static func calculate_turn_production(
	board: BoardState,
	player_id: int,
	current_gold: int,
	victory_threshold: int,
	catalog: TileCatalog
) -> ProductionResult:
	var result := ProductionResult.new()
	result.starting_gold = current_gold
	if board == null or catalog == null:
		result.resulting_gold = current_gold
		result.is_victory = result.resulting_gold >= victory_threshold
		return result

	var player_tiles: Array[TileInstance] = board.get_player_tiles(player_id)
	# Sort strictly chronologically by placement_sequence (oldest placement first)
	player_tiles.sort_custom(func(a: TileInstance, b: TileInstance) -> bool:
		return a.placement_sequence < b.placement_sequence
	)

	var running_gold: int = current_gold
	var total_credited: int = 0

	# Step 1: Ordinary eligible production (Oldest to newest)
	for tile: TileInstance in player_tiles:
		var def: TileDefinition = catalog.get_definition(tile.definition_id)
		if def == null or not def.is_valid_definition():
			continue
		if def.base_gold_production > 0:
			var eligible: bool = true
			if def.requires_road_connection:
				eligible = is_road_connected(board, tile, def, catalog)
			if eligible:
				var available: int = maxi(0, MAX_TREASURY - running_gold)
				var gain: int = mini(def.base_gold_production, available)
				running_gold += gain
				total_credited += gain
				if gain > 0:
					result.gain_records.append({
						"coords": tile.grid_coords,
						"tile_id": tile.definition_id,
						"sequence": tile.placement_sequence,
						"category": "ordinary",
						"is_interest": false,
						"gain": gain,
					})

	# Step 2: Periodic interest production (Oldest to newest, compounding)
	for tile: TileInstance in player_tiles:
		var def: TileDefinition = catalog.get_definition(tile.definition_id)
		if def == null or not def.is_valid_definition():
			continue
		if def.is_periodic:
			var progress: int = tile.periodic_cycle_progress + 1
			if progress >= def.periodic_cycle_turns:
				# Safe saturating integer arithmetic with half-up rounding (D082, P03-F02):
				var rate: int = clampi(def.periodic_interest_rate_percent, 0, 1000)
				var product: int = running_gold * rate
				@warning_ignore("integer_division")
				var interest_amount: int = (product + 50) / 100
				var available: int = maxi(0, MAX_TREASURY - running_gold)
				var gain: int = mini(interest_amount, available)
				running_gold += gain
				total_credited += gain
				if gain > 0:
					result.gain_records.append({
						"coords": tile.grid_coords,
						"tile_id": tile.definition_id,
						"sequence": tile.placement_sequence,
						"category": "interest",
						"is_interest": true,
						"gain": gain,
					})
				result.updated_cycle_progress[tile.grid_coords] = 0
			else:
				result.updated_cycle_progress[tile.grid_coords] = progress

	result.credited_gold = total_credited
	result.resulting_gold = running_gold
	result.is_victory = running_gold >= victory_threshold
	return result


## Legacy/convenience wrapper delegating to calculate_turn_production
static func resolve_production(
	board: BoardState,
	player_id: int,
	current_gold: int,
	victory_threshold: int,
	catalog: TileCatalog
) -> ProductionResult:
	return calculate_turn_production(board, player_id, current_gold, victory_threshold, catalog)
