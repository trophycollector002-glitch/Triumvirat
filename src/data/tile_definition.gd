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
@export var base_gold_production: int = 0
@export var placement_cost: int = 0

@export var edge_north: StringName = EDGE_GRASS
@export var edge_east: StringName = EDGE_GRASS
@export var edge_south: StringName = EDGE_GRASS
@export var edge_west: StringName = EDGE_GRASS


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


func get_edge(direction: int) -> StringName:
	match direction:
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
	if not is_valid_edge(edge_north) or not is_valid_edge(edge_east):
		return false
	if not is_valid_edge(edge_south) or not is_valid_edge(edge_west):
		return false
	return true


func has_description() -> bool:
	return description_key != &""
