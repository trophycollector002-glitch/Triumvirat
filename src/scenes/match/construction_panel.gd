class_name ConstructionPanel
extends PanelContainer

signal selection_requested(building_id: StringName)
signal end_turn_requested
signal quit_requested

var _building_id: StringName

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


func show_building(definition: TileDefinition) -> void:
	_building_id = definition.id
	_portrait.texture = load(definition.texture_path) as Texture2D
	_building_name.text = definition.display_name
	_production.text = "Production  +%d or / tour" % definition.base_gold_production
	_cost.text = "Coût  Gratuit" if definition.placement_cost == 0 else "Coût  %d or" % definition.placement_cost


func get_building_id() -> StringName:
	return _building_id


func show_turn(playing: bool, selected: bool, available: bool) -> void:
	_selection.disabled = not available
	_selection.set_pressed_no_signal(selected)
	_selection.text = "Annuler la construction" if selected else "Construire"
	_end_turn.disabled = not playing


func show_placement_result(_cell: Vector2i, accepted: bool) -> void:
	_feedback.text = "Maison construite." if accepted else "Placement impossible sur cette case."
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
