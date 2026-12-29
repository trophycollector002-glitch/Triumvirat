class_name ConfrontationService
extends RefCounted

## Authoritative domain service for calculating frontier targeting,
## defensive auras, and deterministic offensive resolution / preview (I08).


static func calculate_effective_max_gauges(
	board: BoardState,
	target_coords: Vector2i,
	catalog: TileCatalog
) -> Dictionary:
	var tile: TileInstance = board.get_tile(target_coords)
	if tile == null:
		return {"max_physical": 0, "max_loyalty": 0, "mil_prot": 0, "rel_prot": 0}

	var def: TileDefinition = catalog.get_definition(tile.definition_id)
	var intrinsic_mil: int = def.military_resistance if def != null else 1
	var intrinsic_rel: int = def.religious_resistance if def != null else 1

	var mil_prot: int = 0
	var rel_prot: int = 0

	# Scan orthogonal neighbors for allied defensive structures (Range 1, D177, D182)
	for neighbor_coords: Vector2i in board.get_orthogonal_neighbors(target_coords):
		var neighbor: TileInstance = board.get_tile(neighbor_coords)
		if neighbor == null or neighbor.owner_id != tile.owner_id:
			continue
		var n_def: TileDefinition = catalog.get_definition(neighbor.definition_id)
		if n_def == null or not n_def.get("has_defensive_ability"):
			continue
		mil_prot += n_def.get("defensive_military_protection")
		rel_prot += n_def.get("defensive_religious_protection")

	# Check self-protection if enabled (D179)
	if def != null and def.get("has_defensive_ability") and def.get("defensive_self_protect"):
		mil_prot += def.get("defensive_military_protection")
		rel_prot += def.get("defensive_religious_protection")

	return {
		"max_physical": intrinsic_mil + mil_prot,
		"max_loyalty": intrinsic_rel + rel_prot,
		"mil_prot": mil_prot,
		"rel_prot": rel_prot
	}


static func is_valid_target(
	board: BoardState,
	attacker_player_id: int,
	source_coords: Vector2i,
	target_coords: Vector2i,
	ability_range: int
) -> bool:
	# 1. Target cell must be occupied
	var target_tile: TileInstance = board.get_tile(target_coords)
	if target_tile == null:
		return false

	# 2. Target must belong to an opponent (never self or neutral)
	if target_tile.owner_id == attacker_player_id or target_tile.owner_id == 0:
		return false

	# 3. Target must be within Manhattan diamond range (D169, D196)
	var dist: int = absi(source_coords.x - target_coords.x) + absi(source_coords.y - target_coords.y)
	if dist > ability_range or dist <= 0:
		return false

	# 4. Target must be orthogonally adjacent to at least one tile owned by the attacker (Frontier Rule D196)
	var has_friendly_frontier: bool = false
	for neighbor_coords: Vector2i in board.get_orthogonal_neighbors(target_coords):
		var neighbor: TileInstance = board.get_tile(neighbor_coords)
		if neighbor != null and neighbor.owner_id == attacker_player_id:
			has_friendly_frontier = true
			break

	return has_friendly_frontier


## Authoritative shared calculation for both preview and execution (Section 6, D199).
static func calculate_offensive_resolution(
	board: BoardState,
	attacker_player_id: int,
	source_coords: Vector2i,
	target_coords: Vector2i,
	catalog: TileCatalog
) -> Dictionary:
	var result := {
		"is_valid": false,
		"failure_reason": "",
		"pillar": ResourceType.Type.MILITARY,
		"cost_military": 0,
		"cost_faith": 0,
		"current_gauge": 0,
		"max_gauge": 0,
		"post_gauge": 0,
		"post_conversion_gauge": 0,
		"actual_damage": 0,
		"outcome": "", # "damage" | "destruction" | "weakening" | "conversion"
		"target_definition_id": &"",
		"target_orientation": 0,
		"target_owner_id": 0,
		"target_coords": target_coords,
		"source_coords": source_coords,
	}

	var source_tile: TileInstance = board.get_tile(source_coords)
	if source_tile == null or source_tile.owner_id != attacker_player_id:
		result.failure_reason = "Invalid source tile"
		return result

	var def: TileDefinition = catalog.get_definition(source_tile.definition_id)
	if def == null or not def.has_offensive_ability:
		result.failure_reason = "Source tile has no offensive ability"
		return result

	if def.offensive_pillar != ResourceType.Type.MILITARY and def.offensive_pillar != ResourceType.Type.FAITH:
		result.failure_reason = "Unsupported offensive pillar"
		return result

	if source_tile.offensive_cooldown_turns > 0 or source_tile.is_active_ability_locked:
		result.failure_reason = "Ability is on cooldown or locked"
		return result

	if not is_valid_target(board, attacker_player_id, source_coords, target_coords, def.offensive_range):
		result.failure_reason = "Target is invalid or out of range"
		return result

	var target_tile: TileInstance = board.get_tile(target_coords)
	var target_def: TileDefinition = catalog.get_definition(target_tile.definition_id)
	var gauges: Dictionary = calculate_effective_max_gauges(board, target_coords, catalog)

	result.is_valid = true
	result.pillar = def.offensive_pillar
	result.cost_military = def.offensive_cost_military
	result.cost_faith = def.offensive_cost_faith
	result.target_definition_id = target_tile.definition_id
	result.target_orientation = target_tile.orientation
	result.target_owner_id = target_tile.owner_id

	if def.offensive_pillar == ResourceType.Type.MILITARY:
		result.current_gauge = target_tile.physical_integrity
		result.max_gauge = gauges.max_physical
		result.post_gauge = maxi(0, target_tile.physical_integrity - def.offensive_power)
		result.actual_damage = target_tile.physical_integrity - result.post_gauge

		if result.post_gauge == 0:
			result.outcome = "destruction"
		else:
			result.outcome = "damage"
	elif def.offensive_pillar == ResourceType.Type.FAITH:
		result.current_gauge = target_tile.religious_loyalty
		result.max_gauge = gauges.max_loyalty
		result.post_gauge = maxi(0, target_tile.religious_loyalty - def.offensive_power)
		result.actual_damage = target_tile.religious_loyalty - result.post_gauge

		if result.post_gauge == 0:
			result.outcome = "conversion"
			var intrinsic_rel: int = target_def.religious_resistance if target_def != null else 1
			result.post_conversion_gauge = intrinsic_rel
		else:
			result.outcome = "weakening"

	return result


static func preview_offensive_action(
	board: BoardState,
	attacker_player_id: int,
	source_coords: Vector2i,
	target_coords: Vector2i,
	catalog: TileCatalog
) -> Dictionary:
	return calculate_offensive_resolution(board, attacker_player_id, source_coords, target_coords, catalog)
