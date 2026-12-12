extends Control

## Minimal startup scene for Triumvirat project initialization.
## Demonstrates clean engine boot, neutral background, and technical pixel-art scaling verification.

@onready var _pattern_rect: TextureRect = $CenterContainer/VBoxContainer/PatternContainer/TestPatternRect
@onready var _status_label: Label = $CenterContainer/VBoxContainer/StatusLabel


func _ready() -> void:
	_generate_technical_test_pattern()


func _generate_technical_test_pattern() -> void:
	# 16x16 pixel technical pattern to verify nearest-neighbor filtering and sharp pixel edges.
	const PATTERN_SIZE: int = 16
	var img: Image = Image.create(PATTERN_SIZE, PATTERN_SIZE, false, Image.FORMAT_RGBA8)

	var c_border: Color = Color(0.85, 0.85, 0.85, 1.0)
	var c_quad_tl: Color = Color(0.18, 0.35, 0.55, 1.0) # Slate blue
	var c_quad_tr: Color = Color(0.72, 0.50, 0.20, 1.0) # Ochre
	var c_quad_bl: Color = Color(0.25, 0.45, 0.25, 1.0) # Forest green
	var c_quad_br: Color = Color(0.55, 0.20, 0.25, 1.0) # Dark crimson
	var c_check_a: Color = Color(0.95, 0.95, 0.95, 1.0)
	var c_check_b: Color = Color(0.10, 0.10, 0.12, 1.0)

	for y in range(PATTERN_SIZE):
		for x in range(PATTERN_SIZE):
			var pixel_color: Color

			# 1-pixel border
			if x == 0 or x == PATTERN_SIZE - 1 or y == 0 or y == PATTERN_SIZE - 1:
				pixel_color = c_border
			# Center 4x4 checkerboard (x in 6..9, y in 6..9)
			elif x >= 6 and x <= 9 and y >= 6 and y <= 9:
				pixel_color = c_check_a if ((x + y) % 2 == 0) else c_check_b
			# 4 quadrants
			elif x < 8 and y < 8:
				pixel_color = c_quad_tl
			elif x >= 8 and y < 8:
				pixel_color = c_quad_tr
			elif x < 8 and y >= 8:
				pixel_color = c_quad_bl
			else:
				pixel_color = c_quad_br

			img.set_pixel(x, y, pixel_color)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	if _pattern_rect:
		_pattern_rect.texture = tex
