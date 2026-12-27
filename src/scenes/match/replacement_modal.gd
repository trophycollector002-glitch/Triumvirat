class_name ReplacementModal
extends ColorRect

signal replacement_requested(player_id: int, turn_id: int, offer: int, slot: int)
signal cancellation_requested

const _TILE_INFORMATION := preload("res://src/scenes/match/tile_information.tscn")

var _player_id: int
var _turn_id: int
var _proposal_index: int
var _discard_index: int = -1
var _capacity: int
var _reserve: Array[TileDefinition] = []
var _information: TileInformation

@onready var _slots: GridContainer = %Slots
@onready var _confirm: Button = %Confirm
@onready var _cancel: Button = %Cancel


func _ready() -> void:
	_information = _TILE_INFORMATION.instantiate() as TileInformation
	%IncomingContent.add_child(_information)
	_confirm.pressed.connect(_confirm_selection)
	_cancel.pressed.connect(cancel)


func open(player_id: int, turn_id: int, proposal_index: int, definition: TileDefinition,
		reserve: Array[TileDefinition], capacity: int) -> void:
	_player_id = player_id
	_turn_id = turn_id
	_proposal_index = proposal_index
	_discard_index = -1
	_reserve = reserve
	_capacity = capacity
	_confirm.disabled = true
	%Feedback.hide()
	_information.show_tile(definition, 0, false, -1, -1, -1, TileInformation.Context.DRAFT)
	for child: Node in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()

	var group := ButtonGroup.new()
	for index: int in range(reserve.size()):
		var button := Button.new()
		button.custom_minimum_size = Vector2(196, 152)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_constant_override(&"icon_max_width", 76)
		button.icon = load(reserve[index].texture_path) as Texture2D
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(_select_slot.bind(index))
		_slots.add_child(button)
	_update_text()
	show()
	%Scroll.scroll_vertical = 0
	_cancel.grab_focus()


func cancel() -> void:
	if visible:
		cancellation_requested.emit()


func show_rejection() -> void:
	%Feedback.show()


func _select_slot(index: int) -> void:
	if visible:
		_discard_index = index
		_confirm.disabled = false
		%Feedback.hide()


func _confirm_selection() -> void:
	if visible and _discard_index >= 0:
		replacement_requested.emit(_player_id, _turn_id, _proposal_index, _discard_index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_text()


func _update_text() -> void:
	%Capacity.text = tr(&"RESERVE_TITLE").format({"count": _reserve.size(), "capacity": _capacity})
	for index: int in range(_reserve.size()):
		var slot: Button = _slots.get_child(index)
		var slot_name: String = tr(&"RESERVE_SLOT").format({"slot": index + 1})
		slot.text = "%s\n%s" % [tr(_reserve[index].name_key), slot_name]
