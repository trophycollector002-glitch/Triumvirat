class_name CameraController
extends Camera2D

const ZOOM_STEP: float = 1.15
const MAX_ZOOM: float = 2.0

@export_range(0.0, 100.0, 1.0, "or_greater") var edge_margin: float = 30.0
@export_range(0.0, 1200.0, 1.0, "or_greater") var scroll_speed: float = 600.0

var _board_size: Vector2
var _viewport_size: Vector2
var _offset: Vector2
var _home_y: float
var _at_home: bool = false


func set_navigation_bounds(board_size: Vector2, viewport_size: Vector2) -> void:
	_board_size = board_size
	_viewport_size = viewport_size
	if _at_home:
		_set_offset(Vector2(0.0, _home_y - _viewport_size.y * 0.5 / zoom.y))
	else:
		_set_offset(_offset)


func reset_to_player_one(house_center: Vector2) -> void:
	zoom = Vector2.ONE
	_home_y = house_center.y
	_at_home = true
	_set_offset(Vector2(0.0, _home_y - _viewport_size.y * 0.5))


func zoom_at(pointer: Vector2, steps: float, allow_overview: bool = false) -> void:
	var before: float = zoom.x
	# Campaign retains the current framing if the player returns from an overview.
	var minimum: float = minf(1.0, before)
	if allow_overview and _board_size.x > 0.0 and _board_size.y > 0.0:
		minimum = minf(minimum, minf(_viewport_size.x / _board_size.x, _viewport_size.y / _board_size.y))
	var after: float = clampf(before * pow(ZOOM_STEP, steps), minimum, MAX_ZOOM)
	if is_equal_approx(before, after):
		return
	zoom = Vector2.ONE * after
	_at_home = false
	_set_offset(position + pointer / before - pointer / after)


func scroll_at(pointer: Vector2, delta: float) -> void:
	if not Rect2(Vector2.ZERO, _viewport_size).has_point(pointer):
		return
	var direction := Vector2(
		_edge_direction(pointer.x, _viewport_size.x) if _board_size.x > _viewport_size.x / zoom.x else 0.0,
		_edge_direction(pointer.y, _viewport_size.y) if _board_size.y > _viewport_size.y / zoom.y else 0.0,
	)
	if direction != Vector2.ZERO:
		var before: Vector2 = _offset
		_set_offset(_offset + direction.normalized() * scroll_speed * delta)
		if _offset != before:
			_at_home = false


func _edge_direction(pointer: float, extent: float) -> float:
	var margin: float = minf(edge_margin, extent * 0.5)
	if pointer < margin:
		return -1.0
	if pointer >= extent - margin:
		return 1.0
	return 0.0


func _set_offset(next: Vector2) -> void:
	_offset = Vector2(
		_clamp_axis(next.x, _board_size.x - _viewport_size.x / zoom.x),
		_clamp_axis(next.y, _board_size.y - _viewport_size.y / zoom.y),
	)
	# Keep the canvas on whole logical pixels while retaining subpixel movement.
	position = _offset.round()
	if is_inside_tree():
		force_update_scroll()


static func _clamp_axis(value: float, available: float) -> float:
	return available * 0.5 if available <= 0.0 else clampf(value, 0.0, available)
