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
var _prod_heading: Label
var _occ_heading: Label
var _name_key: StringName
var _state: ProvinceState


func setup(compact: bool) -> void:
	_compact = compact
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if compact:
		_setup_hover_card()
	else:
		_setup_sidebar()


func _setup_hover_card() -> void:
	add_theme_constant_override(&"separation", 6)

	# --- Section 1: Province Identity ---
	_controller = _add_label("Controller", 13)
	_controller.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controller.modulate = Color("#a89b88")

	_name_label = _add_label("ProvinceName", 26)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.modulate = Color("#f4ecd8")

	_create_separator()

	# --- Section 2: Resource Production ---
	_prod_heading = _add_label("ProductionHeading", 13)
	_prod_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prod_heading.modulate = Color("#c4b49d")

	_rewards = ResourceAmountsBar.new()
	_rewards.name = "Rewards"
	_rewards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rewards.alignment = BoxContainer.ALIGNMENT_CENTER
	_rewards.add_theme_constant_override(&"separation", 24)
	add_child(_rewards)

	_production = _add_label("Production", 14)
	_production.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_create_separator()

	# --- Section 3: Occupation Progress ---
	var occ_header := HBoxContainer.new()
	occ_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(occ_header)

	_occ_heading = Label.new()
	_occ_heading.name = "OccupationHeading"
	_occ_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_occ_heading.add_theme_font_size_override(&"font_size", 13)
	_occ_heading.modulate = Color("#c4b49d")
	_occ_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	occ_header.add_child(_occ_heading)

	var bar_row := HBoxContainer.new()
	bar_row.name = "OccupationRow"
	bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.add_theme_constant_override(&"separation", 10)
	add_child(bar_row)

	_bar = SegmentedOccupationBar.new()
	_bar.name = "OccupationBar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.custom_minimum_size.y = 11.0
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_row.add_child(_bar)

	_occupation = _add_label("Occupation", 14, bar_row)
	_occupation.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_condition = _add_label("Condition", 13)
	_condition.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_condition.theme_type_variation = &"LabelMuted"


func _setup_sidebar() -> void:
	add_theme_constant_override(&"separation", 7)
	_name_label = _add_label("ProvinceName", 24)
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

	_occupation = _add_label("Occupation", 17, self)
	_production = _add_label("Production", 18)

	_rewards = ResourceAmountsBar.new()
	_rewards.name = "Rewards"
	add_child(_rewards)

	_condition = _add_label("Condition", 17)
	_condition.theme_type_variation = &"LabelMuted"


func show_province(definition: ProvinceDefinition, state: ProvinceState,
		p1_color: Color, p2_color: Color) -> void:
	_name_key = definition.name_key
	_state = state
	_bar.show_occupation(state, p1_color, p2_color)
	var font_size: int = 28 if _compact else 20
	_rewards.set_resources(definition.reward_gold, definition.reward_military, definition.reward_faith,
		-1, -1, -1, true, font_size)
	_rewards.modulate = Color.WHITE if state.is_productive else Color(1.0, 1.0, 1.0, 0.88)
	_update_text(p1_color, p2_color)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _state != null:
		_update_text(Color("#4a82c2"), Color("#c24a4a"))


func _create_separator() -> HSeparator:
	var sep := HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxLine.new()
	style.color = Color("#4a3e33")
	style.thickness = 1
	sep.add_theme_stylebox_override(&"separator", style)
	add_child(sep)
	return sep


func _add_label(node_name: String, font_size: int, parent: Control = null) -> Label:
	var label := Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if _compact else HORIZONTAL_ALIGNMENT_LEFT
	if not _compact:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var container: Control = parent if parent != null else self
	container.add_child(label)
	return label


func _update_text(p1_color: Color = Color("#4a82c2"), p2_color: Color = Color("#c24a4a")) -> void:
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
	_production.modulate = Color("#b7ed83") if _state.is_productive else Color("#dfcca9")

	if _prod_heading != null:
		_prod_heading.text = tr(&"PROVINCE_PRODUCTION_HEADER").to_upper()
	if _occ_heading != null:
		_occ_heading.text = tr(&"PROVINCE_OCCUPATION_HEADER").to_upper()

	if _controller != null:
		if _state.controller_id == 0:
			_controller.text = tr(&"PROVINCE_NEUTRAL").to_upper() if _compact else tr(&"PROVINCE_NEUTRAL").format(values)
			_controller.modulate = Color("#a89b88")
		elif _state.controller_id == 1:
			_controller.text = tr(&"PROVINCE_CONTROLLED").format(values).to_upper() if _compact else tr(&"PROVINCE_CONTROLLED").format(values)
			_controller.modulate = p1_color.lightened(0.2)
		else:
			_controller.text = tr(&"PROVINCE_CONTROLLED").format(values).to_upper() if _compact else tr(&"PROVINCE_CONTROLLED").format(values)
			_controller.modulate = p2_color.lightened(0.2)

	var condition_key: StringName
	if _state.is_productive:
		condition_key = &"PROVINCE_ACTIVE"
	elif _state.controller_id == 0:
		condition_key = &"PROVINCE_NEEDS_MAJORITY" if _state.empty_cells == 0 else &"PROVINCE_NEEDS_BOTH"
	else:
		condition_key = &"PROVINCE_NEEDS_ONE_CELL" if _state.empty_cells == 1 else &"PROVINCE_NEEDS_CELLS"

	if _condition != null:
		_condition.text = tr(condition_key).format(values)
		if _compact:
			_condition.visible = true
			_condition.modulate = Color("#b7ed83") if _state.is_productive else Color("#c7b9a2")
		else:
			_condition.visible = not _state.is_productive

	if _compact:
		return

	_breakdown.text = tr(&"PROVINCE_BREAKDOWN").format(values)
	_majority.text = tr(&"PROVINCE_MAJORITY").format(values)
