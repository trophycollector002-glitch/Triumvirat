class_name ProvinceActivationEffect
extends Node2D

## Visual feedback component for exceptional province activation (D151, D157).
## Renders a 3-stage non-blocking presentation:
## - Stage A (0.0–0.40s): Luminous wave propagating across cells from triggering cell.
## - Stage B (0.40–0.90s): Complete territorial illumination, boundary accent & sparkles.
## - Stage C (0.90–1.50s): Floating recurring reward revelation near representative anchor.

signal completed(province_id: StringName)

const TOTAL_DURATION: float = 1.50
const STAGE_A_DURATION: float = 0.40
const STAGE_B_DURATION: float = 0.50
const STAGE_C_DURATION: float = 0.60
const CELL_SIZE: float = 128.0

var definition: ProvinceDefinition
var act_record: Dictionary
var controller_color: Color
var game_theme: Theme

var cell_distances: Dictionary = {} # Vector2i -> int
var max_distance: int = 1
var _wave_progress: float = 0.0
var _territorial_intensity: float = 0.0
var _sparkles: Array[Vector2] = []
var _tween: Tween
var _reward_banner: PanelContainer
var _banner_tween: Tween
var _is_cancelled: bool = false


func _ready() -> void:
	z_index = 3


func play(def: ProvinceDefinition, record: Dictionary, p_color: Color, theme: Theme) -> void:
	definition = def
	act_record = record
	controller_color = p_color
	game_theme = theme

	_compute_cell_distances()
	_generate_sparkles()
	_create_reward_banner()

	_tween = create_tween()
	# Stage A: Wave propagation (0.0 to 0.40s)
	_tween.tween_method(_set_wave_progress, 0.0, 1.0, STAGE_A_DURATION)

	# Stage B: Territorial illumination & boundary glow (0.40 to 0.90s)
	_tween.parallel().tween_method(_set_territorial_intensity, 0.0, 1.0, STAGE_B_DURATION * 0.4).set_delay(STAGE_A_DURATION)
	_tween.parallel().tween_method(_set_territorial_intensity, 1.0, 0.0, STAGE_B_DURATION * 0.6).set_delay(STAGE_A_DURATION + STAGE_B_DURATION * 0.4)

	# Stage C: Reward revelation popup (0.90 to 1.50s)
	_tween.parallel().tween_callback(_reveal_reward_banner).set_delay(STAGE_A_DURATION + STAGE_B_DURATION)

	# Finish
	_tween.tween_callback(_on_finished).set_delay(TOTAL_DURATION)


func cancel() -> void:
	if _is_cancelled:
		return
	_is_cancelled = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
		_tween = null
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
		_banner_tween = null
	if _reward_banner != null and is_instance_valid(_reward_banner):
		_reward_banner.queue_free()
		_reward_banner = null
	queue_free()


func get_province_id() -> StringName:
	return definition.id if definition != null else &""


func get_controller_id() -> int:
	return act_record.get("controller_id", 0)


func get_triggering_cell() -> Vector2i:
	return act_record.get("triggering_cell", Vector2i(-1, -1))


func is_active() -> bool:
	return not _is_cancelled and is_inside_tree()


func get_wave_progress() -> float:
	return _wave_progress


func get_territorial_intensity() -> float:
	return _territorial_intensity


func _set_wave_progress(val: float) -> void:
	_wave_progress = val
	queue_redraw()


func _set_territorial_intensity(val: float) -> void:
	_territorial_intensity = val
	queue_redraw()


func _compute_cell_distances() -> void:
	cell_distances.clear()
	if definition == null or definition.cells.is_empty():
		return

	var trigger: Vector2i = act_record.get("triggering_cell", definition.representative_anchor)
	var cells_set: Dictionary = {}
	for c: Vector2i in definition.cells:
		cells_set[c] = true

	# Breadth-first traversal over constituent province cells
	var queue: Array[Vector2i] = [trigger]
	cell_distances[trigger] = 0
	var max_dist: int = 0

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		var dist: int = cell_distances[current]
		max_dist = maxi(max_dist, dist)
		for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var neighbor: Vector2i = current + offset
			if cells_set.has(neighbor) and not cell_distances.has(neighbor):
				cell_distances[neighbor] = dist + 1
				queue.append(neighbor)

	for c: Vector2i in definition.cells:
		if not cell_distances.has(c):
			cell_distances[c] = max_dist

	max_distance = maxi(1, max_dist)


func _generate_sparkles() -> void:
	_sparkles.clear()
	if definition == null:
		return
	# Place sparkles at corner vertices along the province contour
	for cell: Vector2i in definition.cells:
		var p := Vector2(cell * CELL_SIZE)
		_sparkles.append(p + Vector2(12.0, 12.0))
		_sparkles.append(p + Vector2(CELL_SIZE - 12.0, CELL_SIZE - 12.0))


func _create_reward_banner() -> void:
	if _reward_banner != null and is_instance_valid(_reward_banner):
		return

	_reward_banner = PanelContainer.new()
	_reward_banner.name = "RewardRevelationBanner"
	_reward_banner.theme = game_theme
	_reward_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reward_banner.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_reward_banner.z_index = 4

	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#1e1a16", 0.95)
	surface.border_color = Color("#b89c74")
	surface.set_border_width_all(2)
	surface.set_corner_radius_all(6)
	surface.set_content_margin_all(10)
	surface.shadow_color = Color(0, 0, 0, 0.55)
	surface.shadow_size = 12
	surface.shadow_offset = Vector2(0, 4)
	_reward_banner.add_theme_stylebox_override(&"panel", surface)

	var layout := VBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_theme_constant_override(&"separation", 4)
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	_reward_banner.add_child(layout)

	# 1. Activation Title
	var title_label := Label.new()
	title_label.name = "Title"
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override(&"font_size", 16)
	title_label.modulate = Color("#f4ecd8")

	var ctrl_id: int = act_record.get("controller_id", 0)
	if ctrl_id > 0:
		title_label.text = tr(&"PROVINCE_ACTIVATED_CONTROLLER").format({"player": ctrl_id})
	else:
		title_label.text = tr(&"PROVINCE_ACTIVATED_TITLE")
	layout.add_child(title_label)

	# 2. Rewards Row
	var rewards_row := HBoxContainer.new()
	rewards_row.name = "RewardsRow"
	rewards_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rewards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rewards_row.add_theme_constant_override(&"separation", 16)
	layout.add_child(rewards_row)

	var r_gold: int = act_record.get("reward_gold", 0)
	var r_mil: int = act_record.get("reward_military", 0)
	var r_faith: int = act_record.get("reward_faith", 0)

	_add_reward_entry(rewards_row, ResourceType.Type.GOLD, r_gold)
	_add_reward_entry(rewards_row, ResourceType.Type.MILITARY, r_mil)
	_add_reward_entry(rewards_row, ResourceType.Type.FAITH, r_faith)

	add_child(_reward_banner)
	_reward_banner.modulate.a = 0.0
	_reward_banner.hide()


func _add_reward_entry(parent: HBoxContainer, res_type: ResourceType.Type, amount: int) -> void:
	if amount <= 0:
		return
	var entry := HBoxContainer.new()
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.add_theme_constant_override(&"separation", 4)
	entry.alignment = BoxContainer.ALIGNMENT_CENTER

	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(22, 22)
	icon.size = Vector2(22, 22)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var icon_path: String = ResourceType.get_icon_path(res_type)
	if ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path) as Texture2D
	entry.add_child(icon)

	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", 15)
	label.modulate = ResourceType.get_pop_gain_color(res_type)
	label.text = "+%d %s" % [amount, tr(&"PROVINCE_PER_TURN")]
	entry.add_child(label)

	parent.add_child(entry)


func _reveal_reward_banner() -> void:
	if _reward_banner == null or not is_instance_valid(_reward_banner) or _is_cancelled:
		return

	var anchor: Vector2i = definition.representative_anchor
	var anchor_pixel := Vector2(anchor * CELL_SIZE) + Vector2(CELL_SIZE * 0.5, CELL_SIZE * 0.35)
	_reward_banner.size = _reward_banner.get_minimum_size()
	_reward_banner.position = (anchor_pixel - _reward_banner.size * 0.5).round()
	_reward_banner.modulate.a = 0.0
	_reward_banner.show()

	_banner_tween = create_tween().set_parallel()
	# Smoothly rise by 24px and fade out over Stage C
	_banner_tween.tween_property(_reward_banner, "position:y", _reward_banner.position.y - 24.0, STAGE_C_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(_reward_banner, "modulate:a", 1.0, 0.18) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(_reward_banner, "modulate:a", 0.0, STAGE_C_DURATION * 0.45) \
		.set_delay(STAGE_C_DURATION * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _draw() -> void:
	if definition == null or _is_cancelled:
		return

	# Stage A: Wave propagation across cells
	if _wave_progress > 0.0 and _territorial_intensity <= 0.01:
		for cell: Vector2i in definition.cells:
			var dist: int = cell_distances.get(cell, 0)
			var norm: float = float(dist) / float(max_distance)
			if _wave_progress >= norm:
				var rect := Rect2(Vector2(cell * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE))
				var wave_factor: float = clampf((_wave_progress - norm) * 2.5, 0.0, 1.0)
				draw_rect(rect, Color(1.0, 0.96, 0.88, 0.36 * wave_factor))

	# Stage B: Territorial illumination & boundary glow
	if _territorial_intensity > 0.01:
		for cell: Vector2i in definition.cells:
			var rect := Rect2(Vector2(cell * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE))
			draw_rect(rect, Color(controller_color.r, controller_color.g, controller_color.b, 0.22 * _territorial_intensity))

		_draw_external_contour(Color("#f3c363", 0.90 * _territorial_intensity), 4.5)

		# Sparkles
		for pos: Vector2 in _sparkles:
			_draw_star_sparkle(pos, 6.0, Color("#fff4d6", 0.85 * _territorial_intensity))


func _draw_external_contour(color: Color, width: float) -> void:
	var cells_set: Dictionary = {}
	for c: Vector2i in definition.cells:
		cells_set[c] = true

	const NEIGHBORS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for cell: Vector2i in definition.cells:
		var rect := Rect2(Vector2(cell * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE))
		var corners: Array[Vector2] = [
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y)
		]
		for side: int in range(4):
			var neighbor: Vector2i = cell + NEIGHBORS[side]
			if not cells_set.has(neighbor):
				draw_line(corners[side], corners[(side + 1) % 4], color, width)


func _draw_star_sparkle(center: Vector2, radius: float, color: Color) -> void:
	draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), color, 1.5)
	draw_line(center - Vector2(0, radius), center + Vector2(0, radius), color, 1.5)


func _on_finished() -> void:
	if not _is_cancelled:
		completed.emit(get_province_id())
		queue_free()
