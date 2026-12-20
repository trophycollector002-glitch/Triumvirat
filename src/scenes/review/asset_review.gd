extends Control

## Standalone native-size review for the production tile textures.

@onready var ground_tex: Texture2D = preload("res://assets/tiles/ground.png")
@onready var house_tex: Texture2D = preload("res://assets/tiles/house.png")
@onready var straight_tex: Texture2D = preload("res://assets/tiles/straight_road.png")
@onready var curve_tex: Texture2D = preload("res://assets/tiles/road_curve.png")
@onready var end_tex: Texture2D = preload("res://assets/tiles/road_end.png")
@onready var bank_tex: Texture2D = preload("res://assets/tiles/bank.png")
@onready var trading_post_tex: Texture2D = preload("res://assets/tiles/trading_post.png")
@onready var general_market_tex: Texture2D = preload("res://assets/tiles/general_market.png")
@onready var materials_merchant_tex: Texture2D = preload("res://assets/tiles/materials_merchant.png")
@onready var merchants_guild_tex: Texture2D = preload("res://assets/tiles/merchants_guild.png")
@onready var barracks_tex: Texture2D = preload("res://assets/tiles/barracks.png")
@onready var church_tex: Texture2D = preload("res://assets/tiles/church.png")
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
		[ground_tex, null, ground_tex, barracks_tex, church_tex],
		[house_tex, bank_tex, bank_tex, trading_post_tex, ground_tex],
		[general_market_tex, materials_merchant_tex, merchants_guild_tex, null, ground_tex],
	]
	for row: Array in rows:
		for texture: Texture2D in row:
			var cell := TextureRect.new()
			cell.custom_minimum_size = Vector2(128, 128)
			cell.stretch_mode = TextureRect.STRETCH_KEEP
			cell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

			cell.texture = texture
			grid_container.add_child(cell)
