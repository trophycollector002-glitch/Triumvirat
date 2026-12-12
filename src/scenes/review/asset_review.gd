extends Control

## Standalone Asset Review Scene for Iteration I01-P03.
## Displays ground and house tiles at native 128x128 scale and in a 4x4 test grid.

@onready var ground_tex: Texture2D = preload("res://assets/tiles/ground.png")
@onready var house_tex: Texture2D = preload("res://assets/tiles/house.png")
@onready var grid_container: GridContainer = $CenterContainer/HBoxContainer/BoardPanel/Margin/VBox/GridContainer


func _ready() -> void:
	_populate_test_grid()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()


func _populate_test_grid() -> void:
	if not grid_container:
		return

	# Houses at (0, 0), (2, 0), (3, 0), (1, 2), (2, 2), (1, 3), (2, 3)
	var house_cells: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(2, 0),
		Vector2i(3, 0),
		Vector2i(1, 2),
		Vector2i(2, 2),
		Vector2i(1, 3),
		Vector2i(2, 3)
	]

	for y in range(4):
		for x in range(4):
			var cell := TextureRect.new()
			cell.custom_minimum_size = Vector2(128, 128)
			cell.stretch_mode = TextureRect.STRETCH_KEEP
			cell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

			if Vector2i(x, y) in house_cells:
				cell.texture = house_tex
			else:
				cell.texture = ground_tex

			grid_container.add_child(cell)
