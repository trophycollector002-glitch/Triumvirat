class_name ConstructionPanel
extends PanelContainer

signal selection_requested(building_id: StringName)
signal catalog_entry_requested(building_id: StringName)
signal end_turn_requested
signal quit_requested

var _building_id: StringName
var _definitions: Dictionary[StringName, TileDefinition] = {}
var _catalog_buttons: Dictionary[StringName, Button] = {}

@onready var _catalog_list: VBoxContainer = %Catalog
@onready var _portrait: TextureRect = %Portrait
@onready var _building_name: Label = %BuildingName
@onready var _production: Label = %Production
@onready var _cost: Label = %Cost
@onready var _selection: Button = %Selection
@onready var _end_turn: Button = %EndTurn
@onready var _quit_button: Button = %QuitButton
@onready var _feedback: Label = %Feedback


func _ready() -> void:
	_selection.pressed.connect(func() -> void: selection_requested.emit(_building_id))
	_end_turn.pressed.connect(func() -> void: end_turn_requested.emit())
	_quit_button.pressed.connect(func() -> void: quit_requested.emit())


func show_catalog(definitions: Array[TileDefinition]) -> void:
	var group := ButtonGroup.new()
	for definition: TileDefinition in definitions:
		var id: StringName = definition.id
		var button := Button.new()
		button.text = "%s\n%s" % [definition.display_name, _production_text(definition)]
		button.icon = load(definition.texture_path) as Texture2D
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 56
		button.add_theme_constant_override(&"icon_max_width", 48)
		button.add_theme_constant_override(&"h_separation", 12)
		button.add_theme_font_size_override(&"font_size", 17)
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(func() -> void: catalog_entry_requested.emit(id))
		_catalog_list.add_child(button)
		_definitions[id] = definition
		_catalog_buttons[id] = button


func show_building(id: StringName) -> void:
	if _building_id != id and _catalog_buttons.has(_building_id):
		_catalog_buttons[_building_id].set_pressed_no_signal(false)
	_building_id = id
	var definition: TileDefinition = _definitions[id]
	var button: Button = _catalog_buttons[id]
	button.set_pressed_no_signal(true)
	_portrait.texture = button.icon
	_building_name.text = definition.display_name
	_production.text = _production_text(definition)
	_cost.text = "Coût  Gratuit" if definition.placement_cost == 0 else "Coût  %d or" % definition.placement_cost


func get_building_id() -> StringName:
	return _building_id


func show_turn(playing: bool, selected: bool, available: bool) -> void:
	for button: Button in _catalog_buttons.values():
		button.disabled = not playing
	_selection.disabled = not available
	_selection.set_pressed_no_signal(selected)
	_selection.text = "Annuler la construction" if selected else "Construire"
	_end_turn.disabled = not playing
	_quit_button.disabled = not playing


func show_placement_result(_cell: Vector2i, accepted: bool) -> void:
	_feedback.text = "Tuile placée." if accepted else "Placement impossible sur cette case."
	_feedback.modulate = Color("#d9cbaa") if accepted else Color("#ffb59c")


func clear_feedback() -> void:
	_feedback.text = ""


static func _production_text(definition: TileDefinition) -> String:
	if definition.base_gold_production == 0:
		return "Aucune production"
	return "Production  +%d or / tour" % definition.base_gold_production


func is_end_turn_double_click(event: InputEvent) -> bool:
	if not event is InputEventMouseButton or _end_turn.disabled:
		return false
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed or not event.double_click:
		return false
	var local_event := _end_turn.make_input_local(event) as InputEventMouseButton
	return Rect2(Vector2.ZERO, _end_turn.size).has_point(local_event.position)
