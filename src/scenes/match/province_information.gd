class_name ProvinceInformation
extends VBoxContainer

var _compact: bool
var _name_label: Label
var _controller: Label
var _breakdown: Label
var _majority: Label
var _occupation: Label
var _bar: SegmentedOccupationBar
var _production: Label
var _rewards: ResourceAmountsBar
var _condition: Label
var _name_key: StringName
var _state: ProvinceState


func setup(compact: bool) -> void:
	_compact = compact
	add_theme_constant_override(&"separation", 2 if compact else 7)
	_name_label = _add_label("ProvinceName", 20 if compact else 24)
	if not compact:
		_controller = _add_label("Controller", 19)
		_breakdown = _add_label("Breakdown", 17)
		_majority = _add_label("Majority", 17)
	var bar_row := HBoxContainer.new()
	bar_row.name = "OccupationRow"
	bar_row.add_theme_constant_override(&"separation", 6)
	add_child(bar_row)
	_bar = SegmentedOccupationBar.new()
	_bar.name = "OccupationBar"
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_row.add_child(_bar)
	_occupation = _add_label("Occupation", 18 if compact else 17, bar_row if compact else self)
	_production = _add_label("Production", 18)
	_rewards = ResourceAmountsBar.new()
	_rewards.name = "Rewards"
	add_child(_rewards)
	if not compact:
		_condition = _add_label("Condition", 17)
		_condition.theme_type_variation = &"LabelMuted"


func show_province(definition: ProvinceDefinition, state: ProvinceState,
		p1_color: Color, p2_color: Color) -> void:
	_name_key = definition.name_key
	_state = state
	_bar.show_occupation(state, p1_color, p2_color)
	_rewards.set_resources(definition.reward_gold, definition.reward_military, definition.reward_faith,
		-1, -1, -1, true, 19 if _compact else 20)
	_rewards.modulate = Color.WHITE if state.is_productive else Color(1.0, 1.0, 1.0, 0.68)
	_update_text()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _state != null:
		_update_text()


func _add_label(node_name: String, font_size: int, parent: Control = null) -> Label:
	var label := Label.new()
	label.name = node_name
	label.add_theme_font_size_override(&"font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if _compact else HORIZONTAL_ALIGNMENT_LEFT
	if not _compact:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var container: Control = parent if parent != null else self
	container.add_child(label)
	return label


func _update_text() -> void:
	var values := {
		"occupied": _state.p1_cells + _state.p2_cells,
		"total": _state.total_cells,
		"p1": _state.p1_cells,
		"p2": _state.p2_cells,
		"empty": _state.empty_cells,
		"majority": _state.majority_threshold,
		"player": _state.controller_id,
	}
	_name_label.text = tr(_name_key)
	_occupation.text = tr(&"PROVINCE_OCCUPATION_SHORT" if _compact else &"PROVINCE_OCCUPATION").format(values)
	var production_key := &"PROVINCE_ACTIVE" if _state.is_productive else &"PROVINCE_INACTIVE"
	if _compact:
		production_key = &"PROVINCE_ACTIVE_SHORT" if _state.is_productive else &"PROVINCE_INACTIVE_SHORT"
	_production.text = tr(production_key)
	_production.modulate = Color("#d0e6b3") if _state.is_productive else Color("#c7b9a2")
	if _compact:
		return
	_controller.text = tr(&"PROVINCE_NEUTRAL" if _state.controller_id == 0 else &"PROVINCE_CONTROLLED").format(values)
	_breakdown.text = tr(&"PROVINCE_BREAKDOWN").format(values)
	_majority.text = tr(&"PROVINCE_MAJORITY").format(values)
	_condition.visible = not _state.is_productive
	if not _state.is_productive:
		var condition_key: StringName
		if _state.controller_id == 0:
			condition_key = &"PROVINCE_NEEDS_MAJORITY" if _state.empty_cells == 0 else &"PROVINCE_NEEDS_BOTH"
		else:
			condition_key = &"PROVINCE_NEEDS_ONE_CELL" if _state.empty_cells == 1 else &"PROVINCE_NEEDS_CELLS"
		_condition.text = tr(condition_key).format(values)
