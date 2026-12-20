class_name ResourcePop
extends Label

const RISE: float = 32.0
const GAIN_COLOR := Color("#b7ed83")
const SPEND_COLOR := Color("#ffb59c")

var source_cell: Vector2i
var resource_type: ResourceType.Type = ResourceType.Type.GOLD
var _icon: TextureRect = null


func play(
	cell: Vector2i,
	anchor: Vector2,
	amount: int,
	duration: float,
	game_theme: Theme,
	res_type: ResourceType.Type = ResourceType.Type.GOLD
) -> void:
	source_cell = cell
	resource_type = res_type
	text = "%+d" % amount
	theme = game_theme
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 2

	var font_color: Color
	if amount > 0:
		font_color = ResourceType.get_pop_gain_color(res_type)
	else:
		font_color = ResourceType.get_pop_spend_color(res_type)

	add_theme_font_size_override(&"font_size", 28)
	add_theme_color_override(&"font_color", font_color)
	add_theme_color_override(&"font_outline_color", Color("#151921"))
	add_theme_constant_override(&"outline_size", 6)

	size = get_minimum_size()
	position = (anchor - Vector2(size.x * 0.5, size.y)).round()

	var icon_path: String = ResourceType.get_icon_path(res_type)
	if ResourceLoader.exists(icon_path):
		_icon = TextureRect.new()
		_icon.texture = load(icon_path) as Texture2D
		_icon.custom_minimum_size = Vector2(24, 24)
		_icon.size = Vector2(24, 24)
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon.position = Vector2(-28, (size.y - 24) * 0.5)
		add_child(_icon)

	var motion := create_tween().set_parallel()
	motion.tween_property(self, "position:y", position.y - RISE, duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	motion.tween_property(self, "modulate:a", 0.0, duration * 0.7).set_delay(duration * 0.3) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	motion.finished.connect(queue_free)
