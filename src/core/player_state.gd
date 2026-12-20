class_name PlayerState
extends RefCounted

var id: int
var display_name: String
var color: Color
var gold: int = 0
var military: int = 0
var faith: int = 0
var placement_allowance: int = 0
var reserve_revision: int = 0
var reserve: Array[StringName] = []


func _init(player_id: int, player_color: Color, starting_gold: int = 0,
		starting_military: int = 0, starting_faith: int = 0) -> void:
	id = player_id
	display_name = "Joueur %d" % player_id
	color = player_color
	gold = starting_gold
	military = starting_military
	faith = starting_faith
	reserve = []


func copy() -> PlayerState:
	var snapshot := PlayerState.new(id, color, gold, military, faith)
	snapshot.display_name = display_name
	snapshot.placement_allowance = placement_allowance
	snapshot.reserve_revision = reserve_revision
	snapshot.reserve = get_reserve()
	return snapshot


func get_resource(type: ResourceType.Type) -> int:
	match type:
		ResourceType.Type.GOLD:
			return gold
		ResourceType.Type.MILITARY:
			return military
		ResourceType.Type.FAITH:
			return faith
		_:
			return 0


func set_resource(type: ResourceType.Type, amount: int) -> void:
	match type:
		ResourceType.Type.GOLD:
			gold = maxi(0, amount)
		ResourceType.Type.MILITARY:
			military = maxi(0, amount)
		ResourceType.Type.FAITH:
			faith = maxi(0, amount)


func has_resource(type: ResourceType.Type, amount: int) -> bool:
	return get_resource(type) >= amount


func get_reserve() -> Array[StringName]:
	return reserve.duplicate()


func get_reserve_count() -> int:
	return reserve.size()


func is_reserve_full(capacity: int) -> bool:
	return reserve.size() >= capacity


func add_to_reserve(definition_id: StringName, capacity: int) -> bool:
	if is_reserve_full(capacity):
		return false
	reserve.append(definition_id)
	reserve_revision += 1
	return true


func replace_reserve_slot(slot_index: int, new_definition_id: StringName) -> bool:
	if slot_index < 0 or slot_index >= reserve.size():
		return false
	reserve[slot_index] = new_definition_id
	reserve_revision += 1
	return true


func remove_from_reserve(slot_index: int) -> StringName:
	if slot_index < 0 or slot_index >= reserve.size():
		return &""
	var removed: StringName = reserve[slot_index]
	reserve.remove_at(slot_index)
	reserve_revision += 1
	return removed


func clear_reserve() -> void:
	if not reserve.is_empty():
		reserve.clear()
		reserve_revision += 1
