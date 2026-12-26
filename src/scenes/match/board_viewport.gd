class_name BoardViewport
extends SubViewportContainer

var _match: MatchController
var input_blocked: bool = false

@onready var _viewport: SubViewport = $Viewport
@onready var _board: BoardView = $Viewport/Board
@onready var _camera: CameraController = $Viewport/Camera


func _ready() -> void:
	_board.board_reset.connect(_on_board_reset)
	_viewport.size_changed.connect(_update_camera_bounds)
	mouse_exited.connect(_on_mouse_exited)
	_update_camera_bounds()


func _on_mouse_exited() -> void:
	if _board != null and is_instance_valid(_board) and _board.is_inside_tree():
		_board.update_preview(Vector2(BoardView.NO_CELL))


func bind_match(match_engine: MatchController) -> void:
	_match = match_engine
	_board.bind_match(match_engine)
	_update_camera_bounds()


func get_board_view() -> BoardView:
	return _board


func _process(delta: float) -> void:
	if not _allows_board_input():
		return
	if get_window().has_focus() and get_viewport().gui_get_hovered_control() == self:
		var pointer := get_local_mouse_position()
		var before: Vector2 = _camera.position
		_camera.scroll_at(pointer, delta)
		if _camera.position != before:
			_board.update_preview(pointer)


func _gui_input(event: InputEvent) -> void:
	if not _allows_board_input() or not get_window().has_focus():
		return
	if event is InputEventMouseMotion:
		_board.update_preview(event.position)
		return
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		if _board.get_visualization_mode() == BoardView.VisualizationMode.OFFENSIVE_TARGETING:
			_board.confirm_offensive_target(event.position)
			accept_event()
		elif _board.is_constructing():
			_board.confirm_placement(event.position)
			accept_event()
		else:
			var cell: Vector2i = _board.pick_cell(event.position)
			if cell != BoardView.NO_CELL and _board.inspect_cell(cell):
				accept_event()
			elif cell != BoardView.NO_CELL:
				_board.clear_inspection()
				accept_event()
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		if _board.get_visualization_mode() == BoardView.VisualizationMode.OFFENSIVE_TARGETING:
			_board.cancel_offensive_targeting()
			accept_event()
		elif _board.is_constructing():
			_board.cancel_construction()
			accept_event()
	elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var step: int = 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
		var strategic: bool = _board.get_visualization_mode() == BoardView.VisualizationMode.PROVINCE
		if strategic or _match.get_turn_phase() == MatchController.TurnPhase.RESOLUTION or event.ctrl_pressed:
			_camera.zoom_at(event.position, step * maxf(1.0, event.factor), strategic)
			accept_event()
		elif _board.pick_cell(event.position) != BoardView.NO_CELL and _board.can_rotate_selection():
			_board.update_preview(event.position)
			_board.rotate_selection(step * maxi(1, roundi(event.factor)))
			accept_event()


func _propagate_input_event(_event: InputEvent) -> bool:
	return _allows_board_input()


func _allows_board_input() -> bool:
	return not input_blocked and is_visible_in_tree() and _match != null \
		and _match.get_state() == MatchController.State.PLAYER_TURN \
		and _match.get_turn_phase() != MatchController.TurnPhase.DRAW


func _on_board_reset(house_center: Vector2) -> void:
	_update_camera_bounds()
	_camera.reset_to_player_one(house_center)


func _update_camera_bounds() -> void:
	_camera.set_navigation_bounds(Vector2(_board.get_board_pixel_size()), Vector2(_viewport.size))
