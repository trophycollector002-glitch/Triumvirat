class_name ProvinceState
extends RefCounted

## Detached snapshot representing the dynamic control and activation state of a province (D150, D151).

enum LifecycleState {
	NEUTRAL = 0,
	CONTROLLED_INACTIVE = 1,
	CONTROLLED_PRODUCTIVE = 2,
}

var province_id: StringName = &""
var total_cells: int = 0
var p1_cells: int = 0
var p2_cells: int = 0
var empty_cells: int = 0
var majority_threshold: int = 0
var controller_id: int = 0 # 0: Neutral, 1: Player 1, 2: Player 2
var is_productive: bool = false
var lifecycle_state: LifecycleState = LifecycleState.NEUTRAL


func copy() -> ProvinceState:
	var dup := ProvinceState.new()
	dup.province_id = province_id
	dup.total_cells = total_cells
	dup.p1_cells = p1_cells
	dup.p2_cells = p2_cells
	dup.empty_cells = empty_cells
	dup.majority_threshold = majority_threshold
	dup.controller_id = controller_id
	dup.is_productive = is_productive
	dup.lifecycle_state = lifecycle_state
	return dup


func to_dict() -> Dictionary:
	return {
		"province_id": province_id,
		"total_cells": total_cells,
		"p1_cells": p1_cells,
		"p2_cells": p2_cells,
		"empty_cells": empty_cells,
		"majority_threshold": majority_threshold,
		"controller_id": controller_id,
		"is_productive": is_productive,
		"lifecycle_state": lifecycle_state,
	}
