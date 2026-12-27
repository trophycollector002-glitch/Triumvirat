class_name AcquisitionModal
extends ColorRect

signal offer_requested(player_id: int, turn_id: int, index: int)
signal skip_requested(player_id: int, turn_id: int)

const _TILE_INFORMATION := preload("res://src/scenes/match/tile_information.tscn")

var _player_id: int
var _player_gold: int = 0
var _player_military: int = 0
var _player_faith: int = 0
var _turn_id: int
var _reserve_count: int
var _capacity: int
var _preferred_focus: Button

@onready var _offers: HBoxContainer = %Offers
@onready var _skip: Button = %Skip


func _ready() -> void:
	_skip.pressed.connect(func() -> void: skip_requested.emit(_player_id, _turn_id))


func present(player: PlayerState, turn_id: int, capacity: int, definitions: Array[TileDefinition],
		compatibility: Array[bool]) -> void:
	_player_id = player.id
	_player_gold = player.gold
	_player_military = player.military
	_player_faith = player.faith
	_turn_id = turn_id
	_reserve_count = player.get_reserve_count()
	_capacity = capacity
	_preferred_focus = _skip
	for child: Node in _offers.get_children():
		_offers.remove_child(child)
		child.queue_free()
	for index: int in range(definitions.size()):
		_add_offer(definitions[index], compatibility[index], index)
	%Empty.visible = definitions.is_empty()
	%Feedback.hide()
	_update_text()


func open() -> void:
	show()
	_preferred_focus.grab_focus()


func show_rejection() -> void:
	%Feedback.show()


func _add_offer(definition: TileDefinition, placeable: bool, index: int) -> void:
	var surface := PanelContainer.new()
	surface.theme_type_variation = &"TileOffer"
	surface.custom_minimum_size.x = 354
	_offers.add_child(surface)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	surface.add_child(column)

	var information := _TILE_INFORMATION.instantiate() as TileInformation
	information.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(information)
	information.show_tile(definition, 0, false, _player_gold, _player_military, _player_faith, TileInformation.Context.DRAFT)
	TileInformation.show_compatibility(surface, placeable)

	var button := Button.new()
	button.text = "BTN_REPLACE" if _reserve_count >= _capacity else "BTN_ACQUIRE"
	button.theme_type_variation = &"PrimaryAction"
	button.custom_minimum_size.y = 48
	var player_id: int = _player_id
	var turn_id: int = _turn_id
	button.pressed.connect(_request_offer.bind(player_id, turn_id, index))
	column.add_child(button)
	if index == 0:
		_preferred_focus = button


func _request_offer(player_id: int, turn_id: int, index: int) -> void:
	var focused := get_viewport().gui_get_focus_owner() as Button
	if turn_id == _turn_id and focused != null and _offers.is_ancestor_of(focused):
		_preferred_focus = focused
	offer_requested.emit(player_id, turn_id, index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_text()


func _update_text() -> void:
	%Title.text = tr(&"ACQUISITION_TITLE")
	%Skip.text = tr(&"ACQUISITION_SKIP")
	%Player.text = tr(&"ACTIVE_PLAYER").format({"player": _player_id})
	%Capacity.text = tr(&"RESERVE_TITLE").format({"count": _reserve_count, "capacity": _capacity})
