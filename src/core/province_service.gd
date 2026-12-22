class_name ProvinceService
extends RefCounted

## Pure static domain evaluation of province control, occupancy, and activation (D150, D151).


static func evaluate_single_province_state(board: BoardState, prov: ProvinceDefinition) -> ProvinceState:
	var state := ProvinceState.new()
	if prov == null:
		return state

	state.province_id = prov.id
	state.total_cells = prov.cell_count
	state.majority_threshold = prov.majority_threshold

	var p1_count: int = 0
	var p2_count: int = 0

	if board != null:
		for cell: Vector2i in prov.cells:
			var tile: TileInstance = board.get_tile(cell)
			if tile != null:
				if tile.owner_id == 1:
					p1_count += 1
				elif tile.owner_id == 2:
					p2_count += 1

	state.p1_cells = p1_count
	state.p2_cells = p2_count
	state.empty_cells = maxi(0, state.total_cells - (p1_count + p2_count))

	# Control rule (D150): strictly > 50% of total province cells
	if p1_count >= state.majority_threshold:
		state.controller_id = 1
	elif p2_count >= state.majority_threshold:
		state.controller_id = 2
	else:
		state.controller_id = 0

	# Production activation (D151): controller > 0 AND 100% occupied
	state.is_productive = (state.controller_id > 0 and state.empty_cells == 0)

	if state.is_productive:
		state.lifecycle_state = ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE
	elif state.controller_id > 0:
		state.lifecycle_state = ProvinceState.LifecycleState.CONTROLLED_INACTIVE
	else:
		state.lifecycle_state = ProvinceState.LifecycleState.NEUTRAL

	return state


static func evaluate_province_states(board: BoardState, pmap: ProvinceMap) -> Dictionary:
	var results: Dictionary = {} # StringName -> ProvinceState
	if pmap == null:
		return results

	for prov: ProvinceDefinition in pmap.provinces:
		if prov == null or prov.id.is_empty():
			continue
		results[prov.id] = evaluate_single_province_state(board, prov)

	return results


## Detects provinces that transitioned from non-productive to CONTROLLED_PRODUCTIVE (D151, D157).
static func detect_activation_transitions(previous_states: Dictionary, current_states: Dictionary) -> Array[StringName]:
	var activated: Array[StringName] = []
	for pid: Variant in current_states:
		var curr: ProvinceState = current_states[pid]
		if curr == null:
			continue
		var prev: ProvinceState = previous_states.get(pid, null)
		var was_productive: bool = (prev != null and prev.lifecycle_state == ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE)
		var is_now_productive: bool = (curr.lifecycle_state == ProvinceState.LifecycleState.CONTROLLED_PRODUCTIVE)
		if not was_productive and is_now_productive:
			activated.append(StringName(pid))
	return activated
