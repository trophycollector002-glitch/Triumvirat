class_name ProvinceActivationEffect
extends Node2D

## Timeline and recurring reward banner for exceptional province activation (D157).

signal completed(province_id: StringName)
signal terrain_frame_changed

const TOTAL_DURATION := 1.60
const LIFT_START := 0.15
const LIFT_DURATION := 0.28
const PROPAGATION := 0.22
const DESCENT_START := 0.65
const LANDING_STAGGER := 0.12
const DESCENT_DURATION := 0.19
const SETTLE_DURATION := 0.09
const LANDING_ACCENT_START := 0.79
const LANDING_ACCENT_PEAK := 0.94
const LANDING_ACCENT_END := 1.17
const SETTLE_LIFT := 2.0
const REWARD_START := 0.94
const REWARD_FADE_IN := 0.13
const REWARD_FADE_OUT := 0.12
const REWARD_RISE := 24.0

const MAX_LIFT := 18.0
const EDGE_DEPTH := 5.0
const SHADOW_COLOR := Color(0.10, 0.075, 0.03, 0.42)
const SHADOW_LAYERS := 4
const SHADOW_INSET := 3.0
const SHADOW_FALLOFF := 2.0
const SHADOW_OFFSET := 2.0
const IMPULSE_INSET := 3.0
const EDGE_COLOR := Color("#49432b")
const LANDMARK_EMPHASIS := 0.55
const TINT_REDUCTION := 0.25
const LIFT_LIGHT := Color(1.13, 1.085, 1.025)
const IVORY := Color("#fff1cc")
const GOLD := Color("#f3c363")
const CONTOUR_WIDTH := 4.5
const IMPULSE_WIDTH := 3.0
const CELL_SIZE := 128.0

var definition: ProvinceDefinition
var act_record: Dictionary
var game_theme: Theme

var cell_distances: Dictionary[Vector2i, int] = {}
var max_distance: int = 1
var _elapsed := 0.0
var _tween: Tween
var _reward_banner: PanelContainer
var _banner_origin := Vector2.ZERO
var _active := false


func play(def: ProvinceDefinition, record: Dictionary, theme: Theme) -> void:
	definition = def
	act_record = record
	game_theme = theme
	_active = true
	z_index = 3

	_compute_cell_distances()
	_create_reward_banner()
	_tween = create_tween()
	_tween.tween_method(_advance, 0.0, TOTAL_DURATION, TOTAL_DURATION)
	_tween.finished.connect(_on_finished)


func cancel() -> void:
	_close()


func _close() -> void:
	if not _active:
		return
	_active = false
	hide()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	terrain_frame_changed.emit()
	queue_free()


func get_province_id() -> StringName:
	return definition.id if definition != null else &""


func get_controller_id() -> int:
	return act_record.get("controller_id", 0)


func get_triggering_cell() -> Vector2i:
	return act_record.get("triggering_cell", Vector2i(-1, -1))


func is_active() -> bool:
	return _active and is_inside_tree()


func get_tile_lift(cell: Vector2i) -> float:
	if not _active or not cell_distances.has(cell):
		return 0.0
	var distance := float(cell_distances[cell]) / float(max_distance)
	var descent_time := _elapsed - DESCENT_START - LANDING_STAGGER * distance
	if descent_time < 0.0:
		var rise := clampf((_elapsed - LIFT_START - PROPAGATION * distance) / LIFT_DURATION, 0.0, 1.0)
		return MAX_LIFT * smoothstep(0.0, 1.0, rise)
	if descent_time < DESCENT_DURATION:
		return MAX_LIFT * (1.0 - pow(descent_time / DESCENT_DURATION, 2.4))
	var settle := clampf((descent_time - DESCENT_DURATION) / SETTLE_DURATION, 0.0, 1.0)
	return SETTLE_LIFT * sin(PI * settle) * (1.0 - settle) if settle < 1.0 else 0.0


func get_impulse() -> float:
	return sin(PI * _elapsed / LIFT_START) if _elapsed < LIFT_START else 0.0


func get_contour_intensity() -> float:
	var landing := smoothstep(LANDING_ACCENT_START, LANDING_ACCENT_PEAK, _elapsed) \
		* (1.0 - smoothstep(LANDING_ACCENT_PEAK, LANDING_ACCENT_END, _elapsed))
	return maxf(0.75 * get_impulse(), landing)


func _advance(elapsed: float) -> void:
	var redraw_terrain := _elapsed < LANDING_ACCENT_END
	_elapsed = elapsed
	if redraw_terrain:
		terrain_frame_changed.emit()
	if _elapsed >= REWARD_START:
		_update_reward_banner()


func _compute_cell_distances() -> void:
	cell_distances.clear()
	if definition == null or definition.cells.is_empty():
		return

	var trigger: Vector2i = act_record.get("triggering_cell", definition.representative_anchor)
	var cells_set: Dictionary = {}
	for c: Vector2i in definition.cells:
		cells_set[c] = true

	# Breadth-first traversal over constituent province cells
	if not cells_set.has(trigger):
		trigger = definition.representative_anchor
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


func _update_reward_banner() -> void:
	if not _reward_banner.visible:
		var anchor_pixel := Vector2(definition.representative_anchor * CELL_SIZE) + Vector2(CELL_SIZE * 0.5, CELL_SIZE * 0.35)
		_reward_banner.size = _reward_banner.get_minimum_size()
		_banner_origin = (anchor_pixel - _reward_banner.size * 0.5).round()
		_reward_banner.show()

	var age := _elapsed - REWARD_START
	var progress := clampf(age / (TOTAL_DURATION - REWARD_START), 0.0, 1.0)
	_reward_banner.position = _banner_origin - Vector2(0, REWARD_RISE * (1.0 - pow(1.0 - progress, 2.0)))
	_reward_banner.modulate.a = smoothstep(0.0, REWARD_FADE_IN, age) \
		* (1.0 - smoothstep(TOTAL_DURATION - REWARD_FADE_OUT, TOTAL_DURATION, _elapsed))


func _on_finished() -> void:
	_tween = null
	_close()
	completed.emit(get_province_id())
