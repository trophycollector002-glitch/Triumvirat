class_name BoardViewport
extends SubViewportContainer

var _match: MatchController

@onready var _viewport: SubViewport = $Viewport
@onready var _board: BoardView = $Viewport/Board
@onready var _camera: CameraController = $Viewport/Camera


func _ready() -> void:
	_board.board_reset.connect(_on_board_reset)
	_viewport.size_changed.connect(_update_camera_bounds)
	_update_camera_bounds()


func bind_match(match_engine: MatchController) -> void:
	_match = match_engine
	_board.bind_match(match_engine)
	_update_camera_bounds()


func get_board_view() -> BoardView:
	return _board


func _process(delta: float) -> void:
	var pointer := Vector2(BoardView.NO_CELL)
	if is_visible_in_tree() and get_window().has_focus() and get_viewport().gui_get_hovered_control() == self:
		pointer = get_local_mouse_position()
		if _match != null and _match.get_state() == MatchController.State.PLAYER_TURN:
			_camera.scroll_at(pointer, delta)
	_board.update_preview(pointer)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or not get_window().has_focus():
		return
	if event.button_index == MOUSE_BUTTON_LEFT and _board.is_constructing():
		_board.confirm_placement(event.position)
		accept_event()
	elif event.button_index == MOUSE_BUTTON_RIGHT and _board.is_constructing():
		_board.cancel_construction()
		accept_event()


func _on_board_reset(house_center: Vector2) -> void:
	_update_camera_bounds()
	_camera.reset_to_player_one(house_center)


func _update_camera_bounds() -> void:
	_camera.set_navigation_bounds(Vector2(_board.get_board_pixel_size()), Vector2(_viewport.size))
