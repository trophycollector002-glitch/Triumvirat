class_name TileDefinition
extends Resource

const EDGE_GRASS: StringName = &"grass"
const EDGE_ROAD: StringName = &"road"
const SUPPORTED_EDGES: Array[StringName] = [EDGE_GRASS, EDGE_ROAD]

enum Direction {
	NORTH = 0,
	EAST = 1,
	SOUTH = 2,
	WEST = 3,
}

enum OwnershipMode {
	ANY = 0,
	OWN = 1,
	OPPONENT = 2,
}

const DIRECTIONS: Array[int] = [
	Direction.NORTH,
	Direction.EAST,
	Direction.SOUTH,
	Direction.WEST,
]

const DIRECTION_OFFSETS: Array[Vector2i] = [
	Vector2i(0, -1), # NORTH
	Vector2i(1, 0),  # EAST
	Vector2i(0, 1),  # SOUTH
	Vector2i(-1, 0), # WEST
]

const OPPOSITE_DIRECTIONS: Array[int] = [
	Direction.SOUTH, # 0 -> 2
	Direction.WEST,  # 1 -> 3
	Direction.NORTH, # 2 -> 0
	Direction.EAST,  # 3 -> 1
]

@export var id: StringName
@export var display_name: String
@export var name_key: StringName
@export var description_key: StringName
@export var texture_path: String
# Zero uses texture_path. Each additional quarter-turn has a dedicated image.
@export var orientation_textures: Dictionary[int, String] = {}

@export_group("Construction Costs")
@export var placement_cost_gold: int = 0
@export var placement_cost_military: int = 0
@export var placement_cost_faith: int = 0

@export_group("Production")
@export var production_gold: int = 0
@export var production_military: int = 0
@export var production_faith: int = 0

# Transitional compatibility forwarding accessors (D140, I06-P02; to be retired in future milestone)
var placement_cost: int:
	get:
		return placement_cost_gold
	set(val):
		placement_cost_gold = val

var base_gold_production: int:
	get:
		return production_gold
	set(val):
		production_gold = val

@export_group("Intrinsic Resistances")
@export var military_resistance: int = 1
@export var religious_resistance: int = 1

@export_group("Offensive Ability")
@export var has_offensive_ability: bool = false
@export var offensive_pillar: int = ResourceType.Type.MILITARY # MILITARY or FAITH
@export var offensive_power: int = 0
@export var offensive_range: int = 0 # Manhattan diamond distance
@export var offensive_cost_military: int = 0
@export var offensive_cost_faith: int = 0
@export var offensive_cooldown_turns: int = 0 # Measured in owner turns

@export_group("Topology")
@export var edge_north: StringName = EDGE_GRASS
@export var edge_east: StringName = EDGE_GRASS
@export var edge_south: StringName = EDGE_GRASS
@export var edge_west: StringName = EDGE_GRASS

# Conditional production metadata (D088, D089, D090)
@export var requires_road_connection: bool = false
@export var road_connection_edge: int = Direction.SOUTH
@export var road_connection_edges: Array[int] = []
@export var road_connection_ownership: int = OwnershipMode.ANY

# Periodic production metadata (D079, D080)
@export var is_periodic: bool = false
@export var periodic_cycle_turns: int = 0
@export var periodic_interest_rate_percent: int = 0

# Merchant ability and pricing metadata (D109, D114, D119, D123)
@export var purchase_price: int = 0
@export var is_merchant: bool = false
@export var merchant_catalog_ids: Array[StringName] = []


static func is_valid_edge(edge: StringName) -> bool:
	return edge in SUPPORTED_EDGES


static func get_opposite_direction(direction: int) -> int:
	if direction >= 0 and direction < OPPOSITE_DIRECTIONS.size():
		return OPPOSITE_DIRECTIONS[direction]
	return -1


static func get_direction_offset(direction: int) -> Vector2i:
	if direction >= 0 and direction < DIRECTION_OFFSETS.size():
		return DIRECTION_OFFSETS[direction]
	return Vector2i.ZERO


func get_road_connection_edges() -> Array[int]:
	if not road_connection_edges.is_empty():
		return road_connection_edges.duplicate()
	if requires_road_connection:
		return [road_connection_edge]
	return []


func allows_orientation(orientation: int) -> bool:
	return orientation == 0 or orientation_textures.has(orientation)


func get_allowed_orientations() -> Array[int]:
	var allowed: Array[int] = [0]
	allowed.append_array(orientation_textures.keys())
	allowed.sort()
	return allowed


func next_orientation(orientation: int, step: int) -> int:
	var allowed := get_allowed_orientations()
	var index := allowed.find(orientation)
	return allowed[posmod(index + step, allowed.size())] if index >= 0 else 0


func get_texture_path(orientation: int = 0) -> String:
	return texture_path if orientation == 0 else orientation_textures.get(orientation, "")


func get_edge(direction: int, orientation: int = 0) -> StringName:
	if direction not in DIRECTIONS or not allows_orientation(orientation):
		return &""
	match posmod(direction - orientation, DIRECTIONS.size()):
		Direction.NORTH:
			return edge_north
		Direction.EAST:
			return edge_east
		Direction.SOUTH:
			return edge_south
		Direction.WEST:
			return edge_west
		_:
			return &""


func is_valid_definition() -> bool:
	if id.is_empty() or display_name.is_empty() or texture_path.is_empty():
		return false
	var paths: Array[String] = [texture_path]
	for orientation: int in orientation_textures:
		var path: String = orientation_textures[orientation]
		if orientation < 1 or orientation > 3 or path.is_empty() or path in paths:
			return false
		paths.append(path)
	if not is_valid_edge(edge_north) or not is_valid_edge(edge_east):
		return false
	if not is_valid_edge(edge_south) or not is_valid_edge(edge_west):
		return false
	if placement_cost_gold < 0 or placement_cost_military < 0 or placement_cost_faith < 0:
		return false
	if production_gold < 0 or production_military < 0 or production_faith < 0:
		return false
	if purchase_price < 0:
		return false
	if is_periodic:
		if periodic_cycle_turns <= 0 or periodic_interest_rate_percent <= 0 or periodic_interest_rate_percent > 1000:
			return false
	elif periodic_cycle_turns < 0 or periodic_interest_rate_percent < 0:
		return false
	if requires_road_connection:
		if not (road_connection_ownership in [OwnershipMode.ANY, OwnershipMode.OWN, OwnershipMode.OPPONENT]):
			return false
		var edges_to_check := get_road_connection_edges()
		if edges_to_check.is_empty():
			return false
		var seen_edges := {}
		for edge: int in edges_to_check:
			if not (edge in DIRECTIONS) or seen_edges.has(edge):
				return false
			seen_edges[edge] = true
			if get_edge(edge) != EDGE_ROAD:
				return false
	else:
		if not road_connection_edges.is_empty():
			return false
	if is_merchant:
		if merchant_catalog_ids.is_empty():
			return false
		var seen_ids := {}
		for cat_id: StringName in merchant_catalog_ids:
			if cat_id.is_empty() or seen_ids.has(cat_id):
				return false
			seen_ids[cat_id] = true
	else:
		if not merchant_catalog_ids.is_empty():
			return false
	return true


func has_description() -> bool:
	return description_key != &""


func get_placement_cost(type: ResourceType.Type) -> int:
	match type:
		ResourceType.Type.GOLD:
			return placement_cost_gold
		ResourceType.Type.MILITARY:
			return placement_cost_military
		ResourceType.Type.FAITH:
			return placement_cost_faith
		_:
			return 0


func get_ordinary_production(type: ResourceType.Type) -> int:
	match type:
		ResourceType.Type.GOLD:
			return production_gold
		ResourceType.Type.MILITARY:
			return production_military
		ResourceType.Type.FAITH:
			return production_faith
		_:
			return 0
