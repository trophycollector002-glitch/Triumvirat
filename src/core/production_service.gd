class_name ProductionService
extends RefCounted

const MAX_TREASURY: int = 2147483647


class ProductionResult extends RefCounted:
	var starting_gold: int = 0
	var starting_military: int = 0
	var starting_faith: int = 0

	var credited_gold: int = 0
	var credited_military: int = 0
	var credited_faith: int = 0

	var resulting_gold: int = 0
	var resulting_military: int = 0
	var resulting_faith: int = 0

	var is_victory: bool = false
	var victory_paths: Array[ResourceType.Type] = []
	var winner_id: int = 0

	var gain_records: Array[Dictionary] = []
	var updated_cycle_progress: Dictionary = {} # Vector2i -> int

	func get_credited_amount(type: ResourceType.Type) -> int:
		match type:
			ResourceType.Type.GOLD:
				return credited_gold
			ResourceType.Type.MILITARY:
				return credited_military
			ResourceType.Type.FAITH:
				return credited_faith
			_:
				return 0

	func get_resulting_amount(type: ResourceType.Type) -> int:
		match type:
			ResourceType.Type.GOLD:
				return resulting_gold
			ResourceType.Type.MILITARY:
				return resulting_military
			ResourceType.Type.FAITH:
				return resulting_faith
			_:
				return 0

	func copy() -> ProductionResult:
		var dup := ProductionResult.new()
		dup.starting_gold = starting_gold
		dup.starting_military = starting_military
		dup.starting_faith = starting_faith
		dup.credited_gold = credited_gold
		dup.credited_military = credited_military
		dup.credited_faith = credited_faith
		dup.resulting_gold = resulting_gold
		dup.resulting_military = resulting_military
		dup.resulting_faith = resulting_faith
		dup.is_victory = is_victory
		dup.victory_paths = victory_paths.duplicate()
		dup.winner_id = winner_id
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
## Tiles without special conditions (House, Roads, Banks, Barracks, Church) return true.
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


## Pure, deterministic, read-only calculation for both forecasting and actual resolution (D138, D140).
static func calculate_turn_production(
	board: BoardState,
	player_id: int,
	current_gold: int,
	victory_threshold: int,
	catalog: TileCatalog,
	current_military: int = 0,
	current_faith: int = 0,
	victory_threshold_military: int = 100,
	victory_threshold_faith: int = 100,
	province_map: ProvinceMap = null
) -> ProductionResult:
	var result := ProductionResult.new()
	result.starting_gold = current_gold
	result.starting_military = current_military
	result.starting_faith = current_faith

	var running_gold: int = current_gold
	var running_military: int = current_military
	var running_faith: int = current_faith

	var total_credited_gold: int = 0
	var total_credited_military: int = 0
	var total_credited_faith: int = 0

	if board == null or catalog == null:
		result.resulting_gold = running_gold
		result.resulting_military = running_military
		result.resulting_faith = running_faith
		_evaluate_victory_paths(result, running_gold, running_military, running_faith,
			victory_threshold, victory_threshold_military, victory_threshold_faith, player_id)
		return result

	var player_tiles: Array[TileInstance] = board.get_player_tiles(player_id)
	# Sort strictly chronologically by placement_sequence (oldest placement first)
	player_tiles.sort_custom(func(a: TileInstance, b: TileInstance) -> bool:
		return a.placement_sequence < b.placement_sequence
	)

	# Step 1: Ordinary eligible production (Oldest to newest)
	# Within each tile, multi-resource yields resolve in deterministic order: Gold, Military, Faith (D138, D140)
	for tile: TileInstance in player_tiles:
		var def: TileDefinition = catalog.get_definition(tile.definition_id)
		if def == null or not def.is_valid_definition():
			continue

		var eligible: bool = true
		if def.requires_road_connection:
			eligible = is_road_connected(board, tile, def, catalog)

		if not eligible:
			continue

		# 1.1 Ordinary Gold
		if def.production_gold > 0:
			var available_gold: int = maxi(0, MAX_TREASURY - running_gold)
			var gain_gold: int = mini(def.production_gold, available_gold)
			running_gold += gain_gold
			total_credited_gold += gain_gold
			if gain_gold > 0:
				result.gain_records.append({
					"coords": tile.grid_coords,
					"player_id": player_id,
					"resource_type": ResourceType.Type.GOLD,
					"tile_id": tile.definition_id,
					"sequence": tile.placement_sequence,
					"category": "ordinary",
					"is_interest": false,
					"gain": gain_gold,
					"amount": gain_gold,
				})

		# 1.2 Ordinary Military Power
		if def.production_military > 0:
			var available_mil: int = maxi(0, MAX_TREASURY - running_military)
			var gain_mil: int = mini(def.production_military, available_mil)
			running_military += gain_mil
			total_credited_military += gain_mil
			if gain_mil > 0:
				result.gain_records.append({
					"coords": tile.grid_coords,
					"player_id": player_id,
					"resource_type": ResourceType.Type.MILITARY,
					"tile_id": tile.definition_id,
					"sequence": tile.placement_sequence,
					"category": "ordinary",
					"is_interest": false,
					"gain": gain_mil,
					"amount": gain_mil,
				})

		# 1.3 Ordinary Faith
		if def.production_faith > 0:
			var available_faith: int = maxi(0, MAX_TREASURY - running_faith)
			var gain_faith: int = mini(def.production_faith, available_faith)
			running_faith += gain_faith
			total_credited_faith += gain_faith
			if gain_faith > 0:
				result.gain_records.append({
					"coords": tile.grid_coords,
					"player_id": player_id,
					"resource_type": ResourceType.Type.FAITH,
					"tile_id": tile.definition_id,
					"sequence": tile.placement_sequence,
					"category": "ordinary",
					"is_interest": false,
					"gain": gain_faith,
					"amount": gain_faith,
				})

	# Step 2: Eligible provincial production (D147, D151, D152)
	# Evaluated in deterministic province order (index in province_map.provinces);
	# within each province: Gold -> Military Power -> Faith.
	# Provincial gold compounds into Step 3 bank interest.
	if province_map != null:
		var prov_index: int = 0
		for prov: ProvinceDefinition in province_map.provinces:
			prov_index += 1
			if prov == null:
				continue
			var pstate: ProvinceState = ProvinceService.evaluate_single_province_state(board, prov)
			if pstate.is_productive and pstate.controller_id == player_id:
				var anchor: Vector2i = prov.representative_anchor

				# 2.1 Provincial Gold
				if prov.reward_gold > 0:
					var avail_gold: int = maxi(0, MAX_TREASURY - running_gold)
					var gain_gold: int = mini(prov.reward_gold, avail_gold)
					running_gold += gain_gold
					total_credited_gold += gain_gold
					if gain_gold > 0:
						result.gain_records.append({
							"coords": anchor,
							"player_id": player_id,
							"resource_type": ResourceType.Type.GOLD,
							"province_id": prov.id,
							"sequence": 1000 + prov_index,
							"category": "province",
							"is_interest": false,
							"gain": gain_gold,
							"amount": gain_gold,
						})

				# 2.2 Provincial Military Power
				if prov.reward_military > 0:
					var avail_mil: int = maxi(0, MAX_TREASURY - running_military)
					var gain_mil: int = mini(prov.reward_military, avail_mil)
					running_military += gain_mil
					total_credited_military += gain_mil
					if gain_mil > 0:
						result.gain_records.append({
							"coords": anchor,
							"player_id": player_id,
							"resource_type": ResourceType.Type.MILITARY,
							"province_id": prov.id,
							"sequence": 1000 + prov_index,
							"category": "province",
							"is_interest": false,
							"gain": gain_mil,
							"amount": gain_mil,
						})

				# 2.3 Provincial Faith
				if prov.reward_faith > 0:
					var avail_faith: int = maxi(0, MAX_TREASURY - running_faith)
					var gain_faith: int = mini(prov.reward_faith, avail_faith)
					running_faith += gain_faith
					total_credited_faith += gain_faith
					if gain_faith > 0:
						result.gain_records.append({
							"coords": anchor,
							"player_id": player_id,
							"resource_type": ResourceType.Type.FAITH,
							"province_id": prov.id,
							"sequence": 1000 + prov_index,
							"category": "province",
							"is_interest": false,
							"gain": gain_faith,
							"amount": gain_faith,
						})

	# Step 3: Periodic interest production (Bank interest on Gold only, compounding) (D082, D138, D152)
	for tile: TileInstance in player_tiles:
		var def: TileDefinition = catalog.get_definition(tile.definition_id)
		if def == null or not def.is_valid_definition():
			continue
		if def.is_periodic:
			var progress: int = tile.periodic_cycle_progress + 1
			if progress >= def.periodic_cycle_turns:
				# Safe saturating integer arithmetic with half-up rounding (D082):
				var rate: int = clampi(def.periodic_interest_rate_percent, 0, 1000)
				var product: int = running_gold * rate
				@warning_ignore("integer_division")
				var interest_amount: int = (product + 50) / 100
				var available: int = maxi(0, MAX_TREASURY - running_gold)
				var gain: int = mini(interest_amount, available)
				running_gold += gain
				total_credited_gold += gain
				if gain > 0:
					result.gain_records.append({
						"coords": tile.grid_coords,
						"player_id": player_id,
						"resource_type": ResourceType.Type.GOLD,
						"tile_id": tile.definition_id,
						"sequence": tile.placement_sequence,
						"category": "interest",
						"is_interest": true,
						"gain": gain,
						"amount": gain,
					})
				result.updated_cycle_progress[tile.grid_coords] = 0
			else:
				result.updated_cycle_progress[tile.grid_coords] = progress

	result.credited_gold = total_credited_gold
	result.credited_military = total_credited_military
	result.credited_faith = total_credited_faith

	result.resulting_gold = running_gold
	result.resulting_military = running_military
	result.resulting_faith = running_faith

	_evaluate_victory_paths(result, running_gold, running_military, running_faith,
		victory_threshold, victory_threshold_military, victory_threshold_faith, player_id)

	return result


static func _evaluate_victory_paths(
	result: ProductionResult,
	gold: int,
	military: int,
	faith: int,
	thresh_gold: int,
	thresh_military: int,
	thresh_faith: int,
	player_id: int
) -> void:
	result.victory_paths.clear()
	if gold >= thresh_gold:
		result.victory_paths.append(ResourceType.Type.GOLD)
	if military >= thresh_military:
		result.victory_paths.append(ResourceType.Type.MILITARY)
	if faith >= thresh_faith:
		result.victory_paths.append(ResourceType.Type.FAITH)

	result.is_victory = not result.victory_paths.is_empty()
	result.winner_id = player_id if result.is_victory else 0


## Legacy/convenience wrapper delegating to calculate_turn_production
static func resolve_production(
	board: BoardState,
	player_id: int,
	current_gold: int,
	victory_threshold: int,
	catalog: TileCatalog,
	current_military: int = 0,
	current_faith: int = 0,
	victory_threshold_military: int = 100,
	victory_threshold_faith: int = 100,
	province_map: ProvinceMap = null
) -> ProductionResult:
	return calculate_turn_production(board, player_id, current_gold, victory_threshold, catalog,
		current_military, current_faith, victory_threshold_military, victory_threshold_faith, province_map)
