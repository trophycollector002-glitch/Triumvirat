class_name SegmentedOccupationBar
extends Control

const EMPTY_COLOR := Color("#4b4742")
const THRESHOLD_COLOR := Color("#f6ead7")

var _shares := Vector2.ZERO
var _p1_color: Color
var _p2_color: Color


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 12.0
	resized.connect(queue_redraw)


func show_occupation(state: ProvinceState, p1_color: Color, p2_color: Color) -> void:
	_shares = Vector2(state.p1_cells, state.p2_cells) / maxi(1, state.total_cells)
	_p1_color = p1_color
	_p2_color = p2_color
	queue_redraw()


func get_segment_rects() -> Array[Rect2]:
	var left: float = size.x * _shares.x
	var right: float = size.x * (1.0 - _shares.y)
	return [
		Rect2(0, 2, left, size.y - 4),
		Rect2(right, 2, size.x - right, size.y - 4),
		Rect2(left, 2, right - left, size.y - 4),
	]


func _draw() -> void:
	var segments: Array[Rect2] = get_segment_rects()
	draw_rect(segments[2], EMPTY_COLOR)
	draw_rect(segments[0], _p1_color)
	draw_rect(segments[1], _p2_color)
	var middle: float = size.x * 0.5
	draw_line(Vector2(middle, 0), Vector2(middle, size.y), THRESHOLD_COLOR, 2.0)
