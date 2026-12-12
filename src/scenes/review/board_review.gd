extends Control

const _HOUSE_ID: StringName = &"house"

var _match := MatchController.new()
var _board: BoardView
var _displayed_turn_id: int = 0

@onready var _viewport: BoardViewport = %BoardViewport
@onready var _status: Label = %Status
@onready var _selection: Button = %Selection
@onready var _end_turn: Button = %EndTurn
@onready var _feedback: Label = %Feedback


func _ready() -> void:
	_board = _viewport.get_board_view()
	_viewport.bind_match(_match)
	_board.construction_selection_changed.connect(_refresh_controls)
	_board.placement_result.connect(_on_placement_result)
	_match.state_changed.connect(_refresh_controls, CONNECT_DEFERRED)
	_selection.pressed.connect(_on_selection_pressed)
	_end_turn.pressed.connect(_on_end_turn_pressed)
	%Restart.pressed.connect(_match.restart_match)
	_match.initialize_match(MatchConfig.new())


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _board.is_constructing():
		_board.cancel_construction()
		get_viewport().set_input_as_handled()
		return
	# Block the second press of a platform-recognized double-click before GUI dispatch.
	if event is InputEventMouseButton and event.pressed and event.double_click:
		if event.button_index == MOUSE_BUTTON_LEFT and _end_turn.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()


func _on_selection_pressed() -> void:
	_feedback.text = ""
	if _board.is_constructing():
		_board.cancel_construction()
	else:
		_board.select_building(_HOUSE_ID)


func _on_end_turn_pressed() -> void:
	_match.end_turn(_displayed_turn_id)


func _on_placement_result(cell: Vector2i, accepted: bool) -> void:
	var prefix: String = "Maison construite" if accepted else "Placement refusé"
	_feedback.text = "%s en (%d, %d)." % [prefix, cell.x, cell.y]


func _refresh_controls() -> void:
	var turn_id: int = _match.get_turn_id()
	if _displayed_turn_id != turn_id:
		_feedback.text = ""
		_displayed_turn_id = turn_id
	var player_one: PlayerState = _match.get_player(1)
	var player_two: PlayerState = _match.get_player(2)
	var winner: int = _match.get_winner_id()
	var turn_text: String
	if winner != 0:
		turn_text = "Victoire du joueur %d" % winner
	else:
		turn_text = "Tour du joueur %d" % _match.get_active_player_id()
	_status.text = "Manche %d  ·  %s     |     J1 %d or     J2 %d or" % [
		_match.get_round_number(), turn_text, player_one.gold, player_two.gold,
	]
	_selection.disabled = not _board.can_select_building(_HOUSE_ID)
	_selection.text = "Annuler la construction" if _board.is_constructing() else "Construire une maison"
	_end_turn.disabled = _match.get_state() != MatchController.State.PLAYER_TURN
