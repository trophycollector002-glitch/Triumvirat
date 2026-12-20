class_name ResourceTracker
extends VBoxContainer

var resource_type: ResourceType.Type = ResourceType.Type.GOLD
var current_value: int = 0
var target_threshold: int = 100
var forecast_gain: int = 0

var _icon: TextureRect
var _balance: Label
var _progress: ProgressBar
var _forecast_progress: ProgressBar


func _init() -> void:
	add_theme_constant_override(&"separation", 4)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override(&"separation", 6)
	add_child(row)

	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.custom_minimum_size = Vector2(20, 20)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(_icon)

	_balance = Label.new()
	_balance.name = "Balance"
	_balance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_balance.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_balance.add_theme_font_size_override(&"font_size", 18)
	_balance.text = "0 / 100"
	row.add_child(_balance)

	_progress = ProgressBar.new()
	_progress.name = "Progress"
	_progress.custom_minimum_size = Vector2(0, 6)
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.show_percentage = false

	var empty_bg := StyleBoxEmpty.new()
	_progress.add_theme_stylebox_override(&"background", empty_bg)

	_forecast_progress = ProgressBar.new()
	_forecast_progress.name = "ForecastProgress"
	_forecast_progress.show_behind_parent = true
	_forecast_progress.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_forecast_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_forecast_progress.show_percentage = false
	_forecast_progress.visible = false
	_forecast_progress.add_theme_stylebox_override(&"background", empty_bg)
	_progress.add_child(_forecast_progress)

	add_child(_progress)


func setup(type: ResourceType.Type) -> void:
	resource_type = type
	var icon_path: String = ResourceType.get_icon_path(type)
	if ResourceLoader.exists(icon_path):
		_icon.texture = load(icon_path) as Texture2D

	var res_color: Color = ResourceType.get_color(type)

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = res_color
	fill_style.set_corner_radius_all(3)
	_progress.add_theme_stylebox_override(&"fill", fill_style)

	var forecast_style := StyleBoxFlat.new()
	var fc_color := res_color.lightened(0.2)
	fc_color.a = 0.65
	forecast_style.bg_color = fc_color
	forecast_style.set_corner_radius_all(3)
	_forecast_progress.add_theme_stylebox_override(&"fill", forecast_style)


func set_values(current: int, target: int, forecast: int = 0) -> void:
	current_value = current
	target_threshold = target
	forecast_gain = forecast

	var unit_name := ResourceType.get_display_name(resource_type).to_lower()
	if forecast > 0:
		_balance.text = "%d / %d (+%d)" % [current, target, forecast]
	else:
		_balance.text = "%d / %d" % [current, target]

	_progress.max_value = target
	_progress.set_value_no_signal(clampi(current, 0, target))

	if _forecast_progress != null:
		_forecast_progress.max_value = target
		_forecast_progress.set_value_no_signal(clampi(current + forecast, 0, target))
		_forecast_progress.visible = forecast > 0


func get_balance_label() -> Label:
	return _balance


func get_progress_bar() -> ProgressBar:
	return _progress


func get_forecast_progress_bar() -> ProgressBar:
	return _forecast_progress


func get_icon() -> TextureRect:
	return _icon
