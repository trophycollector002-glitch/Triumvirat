class_name ConstructionPanel
extends PanelContainer

signal slot_selected(slot_index: int)
signal rotation_requested(step: int)
signal end_turn_requested
signal quit_requested
signal selection_requested(building_id: StringName)
signal catalog_entry_requested(building_id: StringName)
signal consult_offers_requested(coords: Vector2i)
signal attack_requested(coords: Vector2i)

enum PlacementRestriction {
	NONE = 0,
	INSUFFICIENT_GOLD = 1,
	ALLOWANCE_EXHAUSTED = 2,
	NO_COMPATIBLE_CELL = 3,
	INSUFFICIENT_RESOURCES = 4,
}

var _reserve_definitions: Array[TileDefinition] = []
var _capacity: int = 6
var _selected_slot: int = -1
var _orientation: int = 0
var _can_rotate: bool = false
var _allowance: int = 1
var _player_gold: int = 0
var _player_military: int = 0
var _player_faith: int = 0
var _is_active_turn: bool = false
var _is_acquiring: bool = false
var _is_resolving: bool = false
var _province_view: bool = false
var _province_info: ProvinceInformation
var _slot_buttons: Array[Button] = []
var _reserve_compatibility: Dictionary = {}
var _construction_compatibility: int = -1

# D108 Placement restriction state
var _restriction: PlacementRestriction = PlacementRestriction.NONE
var _missing_gold: int = 0
var _missing_military: int = 0
var _missing_faith: int = 0

# Board inspection state (D091, D092)
var _inspected_tile: TileInstance = null
var _inspected_def: TileDefinition = null
var _inspected_condition_met: bool = false
var _inspected_owner_name: String = ""
var _inspected_owner_color: Color = Color.WHITE
var _inspected_is_owned: bool = false
var _inspected_can_act: bool = false
var _inspected_owner_military: int = -1
var _inspected_owner_faith: int = -1
var _inspected_province_key: StringName

var _style_empty: StyleBoxFlat
var _style_occupied: StyleBoxFlat
var _style_hover: StyleBoxFlat
var _style_selected: StyleBoxFlat

@onready var _card_style: StyleBoxFlat = $Sidebar/Card.get_theme_stylebox(&"panel")
@onready var _title: Label = %Title
@onready var _phase_label: Label = %PhaseLabel
@onready var _grid: GridContainer = %ReserveGrid
@onready var _selected_tile_info: TileInformation = %SelectedTileInfo
@onready var _empty_selection: VBoxContainer = %EmptySelection
@onready var _empty_title: Label = %EmptyTitle
@onready var _empty_hint: Label = %EmptyHint
@onready var _help: Label = %Help
@onready var _feedback: Label = %Feedback
@onready var _end_turn: Button = %EndTurn
@onready var _quit_button: Button = %QuitButton


func _init() -> void:
	_style_empty = StyleBoxFlat.new()
	_style_empty.bg_color = Color(0.12, 0.10, 0.09, 0.5)
	_style_empty.border_color = Color(0.28, 0.23, 0.18, 0.5)
	_style_empty.set_border_width_all(1)
	_style_empty.set_corner_radius_all(4)
	_style_empty.set_content_margin_all(4)

	_style_occupied = StyleBoxFlat.new()
	_style_occupied.bg_color = Color(0.1882, 0.1569, 0.1333, 1.0)
	_style_occupied.border_color = Color(0.3647, 0.2980, 0.2314, 1.0)
	_style_occupied.set_border_width_all(1)
	_style_occupied.set_corner_radius_all(4)
	_style_occupied.set_content_margin_all(4)

	_style_hover = StyleBoxFlat.new()
	_style_hover.bg_color = Color(0.25, 0.21, 0.17, 1.0)
	_style_hover.border_color = Color(0.55, 0.46, 0.36, 1.0)
	_style_hover.set_border_width_all(1)
	_style_hover.set_corner_radius_all(4)
	_style_hover.set_content_margin_all(4)

	_style_selected = StyleBoxFlat.new()
	_style_selected.bg_color = Color(0.26, 0.23, 0.17, 1.0)
	_style_selected.border_color = Color("#e5ba68")
	_style_selected.set_border_width_all(2)
	_style_selected.set_corner_radius_all(4)
	_style_selected.set_content_margin_all(4)


func _ready() -> void:
	_province_info = ProvinceInformation.new()
	_province_info.name = "ProvinceInspection"
	_province_info.setup(false)
	_province_info.hide()
	_selected_tile_info.get_parent().add_child(_province_info)
	_selected_tile_info.rotation_requested.connect(func(step: int) -> void: rotation_requested.emit(step))
	_selected_tile_info.consult_offers_requested.connect(func(coords: Vector2i) -> void: consult_offers_requested.emit(coords))
	_selected_tile_info.attack_requested.connect(func(coords: Vector2i) -> void: attack_requested.emit(coords))
	_end_turn.pressed.connect(func() -> void: end_turn_requested.emit())
	_quit_button.pressed.connect(func() -> void: quit_requested.emit())
	_rebuild_grid_if_needed()
	_update_display()


func update_reserve(definitions: Array[TileDefinition], capacity: int, allowance: int,
		can_act: bool, is_acquiring: bool = false, player_gold: int = 0, is_resolving: bool = false,
		player_military: int = 0, player_faith: int = 0,
		compatibility: Dictionary = {}) -> void:
	_reserve_definitions = definitions
	_reserve_compatibility = compatibility
	_capacity = capacity
	_allowance = allowance
	_is_active_turn = can_act
	_is_acquiring = is_acquiring
	_is_resolving = is_resolving
	_player_gold = player_gold
	_player_military = player_military
	_player_faith = player_faith

	if _selected_slot >= definitions.size():
		_selected_slot = -1
		_restriction = PlacementRestriction.NONE
		_missing_gold = 0
		_missing_military = 0
		_missing_faith = 0

	_rebuild_grid_if_needed()
	_update_display()


func select_slot(index: int) -> bool:
	if _is_resolving or index < 0 or index >= _reserve_definitions.size():
		return false
	_inspected_tile = null
	_inspected_def = null
	_province_info.hide()
	if index != _selected_slot:
		_construction_compatibility = -1
		_orientation = 0
		_can_rotate = false
	_selected_slot = index
	_feedback.text = ""
	_update_display()
	slot_selected.emit(index)
	return true


func show_inspected_tile(
	tile: TileInstance,
	def: TileDefinition,
	condition_met: bool,
	owner_name: String,
	owner_color: Color,
	is_owned: bool = false,
	can_act: bool = false,
	province_key: StringName = &"",
	owner_military: int = -1,
	owner_faith: int = -1
) -> void:
	_province_info.hide()
	_inspected_tile = tile
	_inspected_def = def
	_inspected_condition_met = condition_met
	_inspected_owner_name = owner_name
	_inspected_owner_color = owner_color
	_inspected_is_owned = is_owned
	_inspected_can_act = can_act
	_inspected_owner_military = owner_military
	_inspected_owner_faith = owner_faith
	_inspected_province_key = province_key
	_construction_compatibility = -1
	_selected_slot = -1
	_restriction = PlacementRestriction.NONE
	_missing_gold = 0
	_missing_military = 0
	_missing_faith = 0
	_feedback.text = ""
	_update_display()


func clear_inspection() -> void:
	_inspected_tile = null
	_inspected_def = null
	_province_info.hide()
	_update_display()


func set_province_view(enabled: bool) -> void:
	_province_view = enabled
	_update_display()


func show_inspected_province(definition: ProvinceDefinition, state: ProvinceState,
		p1_color: Color, p2_color: Color) -> void:
	clear_selection()
	_feedback.text = ""
	_province_info.show_province(definition, state, p1_color, p2_color)
	_province_info.show()
	_update_display()


func is_inspecting_board() -> bool:
	return _inspected_tile != null


func set_restriction(restriction: PlacementRestriction, missing_gold: int = 0, missing_military: int = 0, missing_faith: int = 0) -> void:
	_restriction = restriction
	_missing_gold = missing_gold
	_missing_military = missing_military
	_missing_faith = missing_faith
	_update_display()


func clear_selection() -> void:
	_selected_slot = -1
	_construction_compatibility = -1
	_orientation = 0
	_can_rotate = false
	_restriction = PlacementRestriction.NONE
	_missing_gold = 0
	_missing_military = 0
	_missing_faith = 0
	_inspected_tile = null
	_inspected_def = null
	_province_info.hide()
	_update_display()


func show_construction_orientation(orientation: int, can_rotate: bool, compatibility: int = -1) -> void:
	_orientation = orientation
	_can_rotate = can_rotate
	_construction_compatibility = compatibility
	_update_display()


func get_selected_slot() -> int:
	return _selected_slot


func get_building_id() -> StringName:
	if _selected_slot >= 0 and _selected_slot < _reserve_definitions.size():
		return _reserve_definitions[_selected_slot].id
	return &""


func get_selected_definition() -> TileDefinition:
	if _selected_slot >= 0 and _selected_slot < _reserve_definitions.size():
		return _reserve_definitions[_selected_slot]
	return null


func get_slot_button(index: int) -> Button:
	if index >= 0 and index < _slot_buttons.size():
		return _slot_buttons[index]
	return null


func get_slot_count() -> int:
	return _slot_buttons.size()


func show_turn(playing: bool, selected: bool, available: bool) -> void:
	_is_active_turn = playing and not _is_acquiring
	if not selected and _selected_slot != -1 and _allowance > 0 and _restriction == PlacementRestriction.NONE:
		_selected_slot = -1
	_update_display()


func show_placement_result(_cell: Vector2i, accepted: bool) -> void:
	_feedback.text = tr(&"PLACEMENT_SUCCESS") if accepted else tr(&"PLACEMENT_INVALID")
	_feedback.modulate = Color("#d9cbaa") if accepted else Color("#ffb59c")


func clear_feedback() -> void:
	_feedback.text = ""


func is_end_turn_double_click(event: InputEvent) -> bool:
	if not event is InputEventMouseButton or _end_turn.disabled:
		return false
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed or not event.double_click:
		return false
	var local_event := _end_turn.make_input_local(event) as InputEventMouseButton
	return Rect2(Vector2.ZERO, _end_turn.size).has_point(local_event.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_display()


func _rebuild_grid_if_needed() -> void:
	if not is_node_ready():
		return
	var needed: int = maxi(_capacity, 1)
	if _slot_buttons.size() == needed:
		return
	for button: Button in _slot_buttons:
		_grid.remove_child(button)
		button.queue_free()
	_slot_buttons.clear()

	var group := ButtonGroup.new()
	for index: int in range(needed):
		var button := Button.new()
		button.custom_minimum_size = Vector2(92, 60)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		button.add_theme_constant_override(&"icon_max_width", 48)
		button.add_theme_font_size_override(&"font_size", 14)
		button.pressed.connect(_on_slot_button_pressed.bind(index))
		_grid.add_child(button)
		_slot_buttons.append(button)


func _on_slot_button_pressed(index: int) -> void:
	if not _is_active_turn or index < 0 or index >= _reserve_definitions.size():
		return
	select_slot(index)


func _update_display() -> void:
	if not is_node_ready():
		return

	_title.text = tr(&"RESERVE_TITLE").format({"count": _reserve_definitions.size(), "capacity": _capacity})
	if _is_acquiring:
		_phase_label.text = tr(&"PHASE_ACQUISITION")
	elif _is_resolving:
		_phase_label.text = tr(&"PHASE_RESOLUTION")
	else:
		_phase_label.text = tr(&"PHASE_ACTIONS")

	for i: int in range(_slot_buttons.size()):
		var button: Button = _slot_buttons[i]
		if i < _reserve_definitions.size():
			var def: TileDefinition = _reserve_definitions[i]
			button.icon = load(def.texture_path) as Texture2D
			button.text = ""
			button.disabled = not _is_active_turn
			var is_selected: bool = (i == _selected_slot)
			button.set_pressed_no_signal(is_selected)
			var compatibility: Variant = _reserve_compatibility.get(def.id)
			button.tooltip_text = tr(def.name_key)
			if compatibility != null:
				button.tooltip_text += "
" + tr(&"STATUS_COMPATIBLE" if compatibility else &"STATUS_INCOMPATIBLE")
			_apply_slot_style(button, true, is_selected, compatibility)
		else:
			button.tooltip_text = ""
			button.icon = null
			button.text = "%s\n%s" % [tr(&"RESERVE_SLOT").format({"slot": i + 1}), tr(&"RESERVE_SLOT_EMPTY")]
			button.disabled = true
			button.set_pressed_no_signal(false)
			_apply_slot_style(button, false, false)

	var card: PanelContainer = $Sidebar/Card
	card.add_theme_stylebox_override(&"panel", _card_style)
	if _province_info.visible:
		_selected_tile_info.clear_tile()
		_empty_selection.hide()
		_selected_tile_info.hide()
		_help.text = ""
	elif _inspected_tile != null and _inspected_def != null:
		# Board tile inspection mode (D091, D092)
		_empty_selection.hide()
		_selected_tile_info.show()
		_selected_tile_info.show_inspected_tile(
			_inspected_tile, _inspected_def, _inspected_condition_met,
			_inspected_owner_name, _inspected_owner_color,
			_inspected_is_owned, _inspected_can_act, _inspected_owner_military,
			_inspected_province_key, _inspected_tile.has_initial_attack_delay,
			_inspected_owner_faith
		)
		_help.text = ""
	elif _selected_slot >= 0 and _selected_slot < _reserve_definitions.size():
		# Reserve slot selected mode
		var def: TileDefinition = _reserve_definitions[_selected_slot]
		_empty_selection.hide()
		_selected_tile_info.show()
		var compatibility: Variant = _reserve_compatibility.get(def.id)
		if _construction_compatibility >= 0:
			compatibility = _construction_compatibility == 1
		_selected_tile_info.show_tile(def, _orientation, _can_rotate and _is_active_turn,
			_player_gold, _player_military, _player_faith, TileInformation.Context.RESERVE, _selected_slot,
			compatibility)

		# Prioritized placement restriction feedback (D108, D140)
		if _province_view:
			_feedback.text = ""
			_help.text = tr(&"PROVINCE_VIEW_HINT")
		else:
			_update_placement_help()
	else:
		# Empty selection mode
		_selected_tile_info.clear_tile()
		_selected_tile_info.hide()
		_empty_selection.show()
		_empty_title.text = tr(&"RESERVE_NO_SELECTION")
		_empty_hint.text = tr(&"RESERVE_NO_SELECTION_HINT")
		if _province_view:
			_empty_title.text = tr(&"VIEW_PROVINCES")
			_empty_hint.text = tr(&"PROVINCE_VIEW_HINT")
			_help.text = ""
		elif _is_resolving:
			_empty_hint.text = tr(&"RESOLUTION_INSPECTION_HINT")
			_help.text = ""
		elif _allowance > 0:
			_help.text = ""
		else:
			_help.text = tr(&"PLACEMENT_CONSULTATION_HELP")

	_end_turn.disabled = not _is_active_turn
	_end_turn.text = tr(&"BTN_END_TURN")
	_quit_button.disabled = not _is_active_turn
	_quit_button.text = tr(&"BTN_QUIT_GAME")


func _update_placement_help() -> void:
	match _restriction:
		PlacementRestriction.INSUFFICIENT_GOLD:
			_feedback.text = tr(&"RESTRICTION_INSUFFICIENT_GOLD").format({"missing": _missing_gold})
			_feedback.modulate = Color("#ffb59c")
			_help.text = ""
		PlacementRestriction.INSUFFICIENT_RESOURCES:
			var details: Array[String] = []
			if _missing_gold > 0:
				details.append(tr(&"RESTRICTION_MISSING_GOLD").format({"missing": _missing_gold}))
			if _missing_military > 0:
				details.append(tr(&"RESTRICTION_MISSING_MILITARY").format({"missing": _missing_military}))
			if _missing_faith > 0:
				details.append(tr(&"RESTRICTION_MISSING_FAITH").format({"missing": _missing_faith}))
			_feedback.text = tr(&"RESTRICTION_INSUFFICIENT_RESOURCES").format({"details": ", ".join(details)})
			_feedback.modulate = Color("#ffb59c")
			_help.text = ""
		PlacementRestriction.ALLOWANCE_EXHAUSTED:
			_feedback.text = tr(&"RESTRICTION_ALLOWANCE_EXHAUSTED")
			_feedback.modulate = Color("#ffb59c")
			_help.text = tr(&"PLACEMENT_CONSULTATION_HELP")
		PlacementRestriction.NO_COMPATIBLE_CELL:
			_feedback.text = ""
			_help.text = ""
		_:
			_feedback.text = ""
			if _allowance > 0 and _is_active_turn:
				_help.text = tr(&"CARD_PLACEMENT_HELP")
			else:
				_help.text = tr(&"PLACEMENT_CONSULTATION_HELP")


func _apply_slot_style(button: Button, occupied: bool, selected: bool, compatibility: Variant = null) -> void:
	var normal: StyleBoxFlat = _style_empty
	var hover: StyleBoxFlat = _style_empty
	if occupied:
		normal = _style_selected if selected else _style_occupied
		hover = _style_selected if selected else _style_hover
		if compatibility != null:
			normal = normal.duplicate() as StyleBoxFlat
			hover = hover.duplicate() as StyleBoxFlat
			var outline: Color = TileInformation.compatibility_color(compatibility)
			normal.border_color = outline
			hover.border_color = outline
			normal.set_border_width_all(2)
			hover.set_border_width_all(2)
	# The selected fill distinguishes the active slot even when outlines match.
	button.add_theme_stylebox_override(&"normal", normal)
	button.add_theme_stylebox_override(&"disabled", normal)
	button.add_theme_stylebox_override(&"hover", hover)
	button.add_theme_stylebox_override(&"pressed", normal)
	button.add_theme_stylebox_override(&"hover_pressed", hover)
