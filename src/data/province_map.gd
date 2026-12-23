class_name ProvinceMap
extends Resource

## Declarative collection of provinces partitioning a board (D144, D145, D160).
## Provides partition validation, cell lookup, and the reference map factory.

@export var map_id: StringName = &""
@export var provinces: Array[ProvinceDefinition] = []

var last_validation_error: String = ""
var _cell_to_province: Dictionary = {} # Vector2i -> ProvinceDefinition
var _id_to_province: Dictionary = {} # StringName -> ProvinceDefinition
var _indexed: bool = false
var _is_partition_valid: bool = false


func get_last_validation_error() -> String:
	return last_validation_error


func invalidate_index() -> void:
	_cell_to_province.clear()
	_id_to_province.clear()
	_indexed = false
	_is_partition_valid = false


func _rebuild_index() -> void:
	_cell_to_province.clear()
	_id_to_province.clear()
	for prov: ProvinceDefinition in provinces:
		if prov == null:
			continue
		if not prov.id.is_empty():
			_id_to_province[prov.id] = prov
		for c: Vector2i in prov.cells:
			_cell_to_province[c] = prov
	_indexed = true


func get_province_at(coords: Vector2i) -> ProvinceDefinition:
	if not _is_partition_valid:
		return null
	if not _indexed:
		_rebuild_index()
	return _cell_to_province.get(coords, null)


func get_province_by_id(target_id: StringName) -> ProvinceDefinition:
	if not _is_partition_valid:
		return null
	if not _indexed:
		_rebuild_index()
	return _id_to_province.get(target_id, null)


func get_province_count() -> int:
	return provinces.size()


func get_all_provinces() -> Array[ProvinceDefinition]:
	return provinces.duplicate()


## Generic partition validator: validates any supplied partition against supplied board dimensions (Section 4.2, 6).
## Does NOT hardcode 12 provinces or 12x12 board.
func validate_partition(board_dimensions: Vector2i) -> bool:
	invalidate_index()
	last_validation_error = ""

	if board_dimensions.x <= 0 or board_dimensions.y <= 0:
		last_validation_error = "Board dimensions must be positive, got (%d, %d)" % [board_dimensions.x, board_dimensions.y]
		return false
	if provinces.is_empty():
		last_validation_error = "Province collection is empty"
		return false

	var seen_ids: Dictionary = {}
	var seen_cells: Dictionary = {}

	for prov: ProvinceDefinition in provinces:
		if prov == null:
			last_validation_error = "Null province definition encountered"
			return false
		if prov.id.is_empty():
			last_validation_error = "Province identifier cannot be empty"
			return false
		if seen_ids.has(prov.id):
			last_validation_error = "Duplicate province identifier: '%s'" % str(prov.id)
			return false
		seen_ids[prov.id] = true

		if not prov.is_valid_definition():
			last_validation_error = "Province '%s' has an invalid definition (empty cells, negative rewards, or disconnected territory)" % str(prov.id)
			return false

		# Ensure anchor belongs to the province
		var anchor: Vector2i = prov.representative_anchor
		if not prov.has_cell(anchor):
			last_validation_error = "Representative anchor (%d, %d) does not belong to province '%s'" % [anchor.x, anchor.y, str(prov.id)]
			return false

		for c: Vector2i in prov.cells:
			# Within board bounds
			if c.x < 0 or c.x >= board_dimensions.x or c.y < 0 or c.y >= board_dimensions.y:
				last_validation_error = "Cell (%d, %d) in province '%s' is outside board bounds (%d, %d)" % [c.x, c.y, str(prov.id), board_dimensions.x, board_dimensions.y]
				return false
			# No cell shared by multiple provinces
			if seen_cells.has(c):
				last_validation_error = "Cell (%d, %d) in province '%s' overlaps with province '%s'" % [c.x, c.y, str(prov.id), str(seen_cells[c])]
				return false
			seen_cells[c] = prov.id

	# Every board cell must belong to exactly one province
	var total_expected_cells: int = board_dimensions.x * board_dimensions.y
	if seen_cells.size() != total_expected_cells:
		last_validation_error = "Incomplete partition: covered %d cells, expected %d cells for board (%d, %d)" % [seen_cells.size(), total_expected_cells, board_dimensions.x, board_dimensions.y]
		return false

	_is_partition_valid = true
	_rebuild_index()
	return true


## Validates reference-map-specific requirements (12 provinces, 144 cells, sizes 4x5, 5x11, 3x23, starting fiefs).
func validate_reference_map() -> bool:
	if not validate_partition(Vector2i(12, 12)):
		return false
	if provinces.size() != 12:
		last_validation_error = "Reference map must contain exactly 12 provinces, got %d" % provinces.size()
		invalidate_index()
		return false

	var small_count: int = 0
	var medium_count: int = 0
	var large_count: int = 0

	for prov: ProvinceDefinition in provinces:
		match prov.cell_count:
			5:
				small_count += 1
			11:
				medium_count += 1
			23:
				large_count += 1
			_:
				last_validation_error = "Province '%s' has unexpected cell count %d (expected 5, 11, or 23)" % [str(prov.id), prov.cell_count]
				invalidate_index()
				return false

	if small_count != 4 or medium_count != 5 or large_count != 3:
		last_validation_error = "Reference map size distribution mismatch: expected 4 small, 5 medium, 3 large, got %d small, %d medium, %d large" % [small_count, medium_count, large_count]
		invalidate_index()
		return false

	# Verify starting positions
	var p1_prov: ProvinceDefinition = get_province_at(Vector2i(0, 5))
	var p2_prov: ProvinceDefinition = get_province_at(Vector2i(11, 5))
	if p1_prov == null or p1_prov.id != &"west_haven":
		last_validation_error = "Starting position (0, 5) must belong to 'west_haven', got '%s'" % (str(p1_prov.id) if p1_prov != null else "null")
		invalidate_index()
		return false
	if p2_prov == null or p2_prov.id != &"east_march":
		last_validation_error = "Starting position (11, 5) must belong to 'east_march', got '%s'" % (str(p2_prov.id) if p2_prov != null else "null")
		invalidate_index()
		return false

	return true


static func create_reference_map() -> ProvinceMap:
	var pmap := ProvinceMap.new()
	pmap.map_id = &"reference_12x12"

	# Helper to create province definition
	var defs: Array[ProvinceDefinition] = []

	# 01: west_haven (5 cells)
	var p01 := ProvinceDefinition.new()
	p01.id = &"west_haven"
	p01.name_key = &"PROVINCE_WEST_HAVEN"
	p01.cells = [Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4), Vector2i(0, 5), Vector2i(1, 5)]
	p01.reward_gold = 2
	p01.reward_military = 0
	p01.reward_faith = 0
	defs.append(p01)

	# 02: east_march (5 cells)
	var p02 := ProvinceDefinition.new()
	p02.id = &"east_march"
	p02.name_key = &"PROVINCE_EAST_MARCH"
	p02.cells = [Vector2i(8, 5), Vector2i(9, 5), Vector2i(10, 5), Vector2i(11, 5), Vector2i(11, 6)]
	p02.reward_gold = 2
	p02.reward_military = 0
	p02.reward_faith = 0
	defs.append(p02)

	# 03: north_glade (5 cells)
	var p03 := ProvinceDefinition.new()
	p03.id = &"north_glade"
	p03.name_key = &"PROVINCE_NORTH_GLADE"
	p03.cells = [Vector2i(8, 0), Vector2i(5, 1), Vector2i(6, 1), Vector2i(7, 1), Vector2i(8, 1)]
	p03.reward_gold = 0
	p03.reward_military = 0
	p03.reward_faith = 2
	defs.append(p03)

	# 04: south_fen (5 cells)
	var p04 := ProvinceDefinition.new()
	p04.id = &"south_fen"
	p04.name_key = &"PROVINCE_SOUTH_FEN"
	p04.cells = [Vector2i(6, 10), Vector2i(3, 11), Vector2i(4, 11), Vector2i(5, 11), Vector2i(6, 11)]
	p04.reward_gold = 0
	p04.reward_military = 2
	p04.reward_faith = 0
	defs.append(p04)

	# 05: northwest_ridge (11 cells)
	var p05 := ProvinceDefinition.new()
	p05.id = &"northwest_ridge"
	p05.name_key = &"PROVINCE_NORTHWEST_RIDGE"
	p05.cells = [
		Vector2i(0, 0), Vector2i(1, 0),
		Vector2i(0, 1), Vector2i(1, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3),
		Vector2i(0, 4)
	]
	p05.reward_gold = 2
	p05.reward_military = 3
	p05.reward_faith = 0
	defs.append(p05)

	# 06: northeast_reach (11 cells)
	var p06 := ProvinceDefinition.new()
	p06.id = &"northeast_reach"
	p06.name_key = &"PROVINCE_NORTHEAST_REACH"
	p06.cells = [
		Vector2i(10, 0), Vector2i(11, 0),
		Vector2i(10, 1), Vector2i(11, 1),
		Vector2i(11, 2),
		Vector2i(8, 3), Vector2i(9, 3), Vector2i(10, 3), Vector2i(11, 3),
		Vector2i(10, 4), Vector2i(11, 4)
	]
	p06.reward_gold = 2
	p06.reward_military = 3
	p06.reward_faith = 0
	defs.append(p06)

	# 07: southwest_valley (11 cells)
	var p07 := ProvinceDefinition.new()
	p07.id = &"southwest_valley"
	p07.name_key = &"PROVINCE_SOUTHWEST_VALLEY"
	p07.cells = [
		Vector2i(0, 6), Vector2i(1, 6), Vector2i(2, 6),
		Vector2i(0, 7), Vector2i(1, 7),
		Vector2i(0, 8), Vector2i(1, 8),
		Vector2i(0, 9), Vector2i(1, 9), Vector2i(2, 9),
		Vector2i(1, 10)
	]
	p07.reward_gold = 2
	p07.reward_military = 0
	p07.reward_faith = 3
	defs.append(p07)

	# 08: southeast_hills (11 cells)
	var p08 := ProvinceDefinition.new()
	p08.id = &"southeast_hills"
	p08.name_key = &"PROVINCE_SOUTHEAST_HILLS"
	p08.cells = [
		Vector2i(10, 6),
		Vector2i(10, 7), Vector2i(11, 7),
		Vector2i(10, 8), Vector2i(11, 8),
		Vector2i(10, 9), Vector2i(11, 9),
		Vector2i(8, 10), Vector2i(9, 10), Vector2i(10, 10), Vector2i(11, 10)
	]
	p08.reward_gold = 2
	p08.reward_military = 0
	p08.reward_faith = 3
	defs.append(p08)

	# 09: central_crossing (11 cells)
	var p09 := ProvinceDefinition.new()
	p09.id = &"central_crossing"
	p09.name_key = &"PROVINCE_CENTRAL_CROSSING"
	p09.cells = [
		Vector2i(6, 5),
		Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 6),
		Vector2i(4, 7), Vector2i(5, 7),
		Vector2i(4, 8), Vector2i(5, 8), Vector2i(6, 8),
		Vector2i(3, 9), Vector2i(4, 9)
	]
	p09.reward_gold = 2
	p09.reward_military = 2
	p09.reward_faith = 2
	defs.append(p09)

	# 10: northern_highlands (23 cells)
	var p10 := ProvinceDefinition.new()
	p10.id = &"northern_highlands"
	p10.name_key = &"PROVINCE_NORTHERN_HIGHLANDS"
	p10.cells = [
		Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0), Vector2i(7, 0), Vector2i(9, 0),
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(9, 1),
		Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2), Vector2i(7, 2), Vector2i(8, 2), Vector2i(9, 2), Vector2i(10, 2),
		Vector2i(3, 3), Vector2i(4, 3), Vector2i(6, 3), Vector2i(7, 3)
	]
	p10.reward_gold = 0
	p10.reward_military = 5
	p10.reward_faith = 4
	defs.append(p10)

	# 11: grand_bastion (23 cells)
	var p11 := ProvinceDefinition.new()
	p11.id = &"grand_bastion"
	p11.name_key = &"PROVINCE_GRAND_BASTION"
	p11.cells = [
		Vector2i(5, 3),
		Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4), Vector2i(7, 4), Vector2i(8, 4), Vector2i(9, 4),
		Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5), Vector2i(7, 5),
		Vector2i(3, 6), Vector2i(7, 6), Vector2i(8, 6), Vector2i(9, 6),
		Vector2i(2, 7), Vector2i(3, 7), Vector2i(8, 7), Vector2i(9, 7),
		Vector2i(2, 8), Vector2i(3, 8), Vector2i(8, 8)
	]
	p11.reward_gold = 4
	p11.reward_military = 4
	p11.reward_faith = 2
	defs.append(p11)

	# 12: southern_plains (23 cells)
	var p12 := ProvinceDefinition.new()
	p12.id = &"southern_plains"
	p12.name_key = &"PROVINCE_SOUTHERN_PLAINS"
	p12.cells = [
		Vector2i(6, 7), Vector2i(7, 7),
		Vector2i(7, 8), Vector2i(9, 8),
		Vector2i(5, 9), Vector2i(6, 9), Vector2i(7, 9), Vector2i(8, 9), Vector2i(9, 9),
		Vector2i(0, 10), Vector2i(2, 10), Vector2i(3, 10), Vector2i(4, 10), Vector2i(5, 10), Vector2i(7, 10),
		Vector2i(0, 11), Vector2i(1, 11), Vector2i(2, 11), Vector2i(7, 11), Vector2i(8, 11), Vector2i(9, 11), Vector2i(10, 11), Vector2i(11, 11)
	]
	p12.reward_gold = 5
	p12.reward_military = 0
	p12.reward_faith = 4
	defs.append(p12)

	pmap.provinces = defs
	pmap.validate_reference_map()
	return pmap


func copy() -> ProvinceMap:
	var dup := ProvinceMap.new()
	dup.map_id = map_id
	var cloned_defs: Array[ProvinceDefinition] = []
	for p: ProvinceDefinition in provinces:
		cloned_defs.append(p.copy() if p != null else null)
	dup.provinces = cloned_defs
	dup._is_partition_valid = _is_partition_valid
	if _is_partition_valid:
		dup._rebuild_index()
	return dup
