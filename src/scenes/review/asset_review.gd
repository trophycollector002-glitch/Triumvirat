extends Control

## Standalone native-size review for the grassland, House and I02 roads.

@onready var ground_tex: Texture2D = preload("res://assets/tiles/ground.png")
@onready var house_tex: Texture2D = preload("res://assets/tiles/house.png")
@onready var straight_tex: Texture2D = preload("res://assets/tiles/straight_road.png")
@onready var curve_tex: Texture2D = preload("res://assets/tiles/road_curve.png")
@onready var end_tex: Texture2D = preload("res://assets/tiles/road_end.png")
@onready var grid_container: GridContainer = $CenterContainer/HBoxContainer/BoardPanel/Margin/VBox/GridContainer


func _ready() -> void:
	_populate_test_grid()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()


func _populate_test_grid() -> void:
	if not grid_container:
		return

	var rows: Array[Array] = [
		[house_tex, curve_tex, straight_tex, end_tex, house_tex],
		[ground_tex, ground_tex, ground_tex, ground_tex, ground_tex],
		[ground_tex, straight_tex, straight_tex, straight_tex, ground_tex],
		[ground_tex, ground_tex, house_tex, house_tex, ground_tex],
	]
	for row: Array in rows:
		for texture: Texture2D in row:
			var cell := TextureRect.new()
			cell.custom_minimum_size = Vector2(128, 128)
			cell.stretch_mode = TextureRect.STRETCH_KEEP
			cell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

			cell.texture = texture
			grid_container.add_child(cell)
