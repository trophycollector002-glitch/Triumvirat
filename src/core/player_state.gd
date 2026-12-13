class_name PlayerState
extends RefCounted

var id: int
var display_name: String
var color: Color
var gold: int
var placement_allowance: int = 0
var reserve_revision: int = 0
var reserve: Array[StringName] = []


func _init(player_id: int, player_color: Color, starting_gold: int) -> void:
	id = player_id
	display_name = "Joueur %d" % player_id
	color = player_color
	gold = starting_gold
	reserve = []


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
