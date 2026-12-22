class_name ProvinceDefinition
extends Resource

## Declarative definition of a province on the game board (D144, D148, D149).
## Rewards must be non-negative integers; anchor is computed deterministically.

@export var id: StringName = &""
@export var name_key: StringName = &""
@export var cells: Array[Vector2i] = []
@export var reward_gold: int = 0
@export var reward_military: int = 0
@export var reward_faith: int = 0

var cell_count: int:
	get:
		return cells.size()

var majority_threshold: int:
	get:
		return (cells.size() / 2) + 1

var representative_anchor: Vector2i:
	get:
		return compute_representative_anchor(cells)


static func compute_representative_anchor(cell_list: Array[Vector2i]) -> Vector2i:
	if cell_list.is_empty():
		return Vector2i.ZERO

	# 1. Calculate arithmetic mean of constituent cell centers (Section 4.3)
	var sum := Vector2.ZERO
	for c: Vector2i in cell_list:
		sum += Vector2(c) + Vector2(0.5, 0.5)
	var mean: Vector2 = sum / float(cell_list.size())

	# 2. Select province cell whose center is closest to that mean
	# 3. Resolve ties using stable coordinate order (lower y, then lower x)
	var best_cell: Vector2i = cell_list[0]
	var best_dist_sq: float = INF

	for c: Vector2i in cell_list:
		var center := Vector2(c) + Vector2(0.5, 0.5)
		var dist_sq: float = center.distance_squared_to(mean)
		if dist_sq < best_dist_sq - 0.00001:
			best_dist_sq = dist_sq
			best_cell = c
		elif absf(dist_sq - best_dist_sq) <= 0.00001:
			if c.y < best_cell.y or (c.y == best_cell.y and c.x < best_cell.x):
				best_cell = c

	return best_cell


func has_cell(coords: Vector2i) -> bool:
	return cells.has(coords)


func get_total_reward() -> int:
	return reward_gold + reward_military + reward_faith


func is_valid_definition() -> bool:
	if id.is_empty():
		return false
	if cells.is_empty():
		return false
	if reward_gold < 0 or reward_military < 0 or reward_faith < 0:
		return false

	# Ensure no duplicate cells within this province
	var seen: Dictionary = {}
	for c: Vector2i in cells:
		if seen.has(c):
			return false
		seen[c] = true

	# Ensure orthogonal connectivity via BFS (D144)
	var coord_set: Dictionary = seen
	var visited: Dictionary = {}
	var queue: Array[Vector2i] = [cells[0]]
	visited[cells[0]] = true

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for offset: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var neighbor: Vector2i = current + offset
			if coord_set.has(neighbor) and not visited.has(neighbor):
				visited[neighbor] = true
				queue.append(neighbor)

	return visited.size() == cells.size()


func copy() -> ProvinceDefinition:
	var dup := ProvinceDefinition.new()
	dup.id = id
	dup.name_key = name_key
	dup.cells = cells.duplicate()
	dup.reward_gold = reward_gold
	dup.reward_military = reward_military
	dup.reward_faith = reward_faith
	return dup
