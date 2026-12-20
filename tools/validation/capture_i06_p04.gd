extends SceneTree

## Tool script to capture representative Full HD review screenshots for I06-P04.
## Run via: godot --rendering-driver opengl3 --path . -s tools/validation/capture_i06_p04.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i06-p04"


func _init() -> void:
	pass


func _initialize() -> void:
	_capture_all.call_deferred()


func _capture_all() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://" + _OUT_DIR)
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)

	TranslationServer.set_locale("fr")
	var screen: MatchScreen = _SCENE.instantiate() as MatchScreen
	screen.economy_animation_scale = 1.0
	root.add_child(screen)
	await _wait(4)

	# 1. Standard draw containing Barracks and Church
	# Inject barracks and church into draw proposals to guarantee capture
	screen._match._current_proposals = [&"barracks", &"church", &"house"]
	screen._show_acquisition(screen._match.get_turn_id())
	await _wait(3)
	_save_screenshot("02_standard_draw_barracks_and_church.png")

	# Skip draw to enter ACTIONS phase
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(2)

	var engine: MatchController = screen._match
	var board: BoardView = screen._board
	var p1: PlayerState = engine._players[1]

	# Setup board:
	# House at (0, 5)
	# Road NS at (1, 5)
	# Barracks at (0, 4)
	# Church at (0, 6)
	var road_15 := TileInstance.new(&"straight_road", 1, Vector2i(1, 5), 1)
	engine._board.place_tile(road_15)

	var barracks := TileInstance.new(&"barracks", 1, Vector2i(0, 4), 0)
	engine._board.place_tile(barracks)

	var church := TileInstance.new(&"church", 1, Vector2i(0, 6), 0)
	engine._board.place_tile(church)

	# General Market (connected, ready) at (1, 4)
	var gm := TileInstance.new(&"general_market", 1, Vector2i(1, 4), 0)
	gm.purchase_allowance = 1
	gm.merchant_offers = [&"barracks", &"church", &"trading_post"]
	engine._board.place_tile(gm)

	p1.gold = 10
	p1.military = 4
	p1.faith = 6
	screen._queue_refresh()
	await _wait(3)

	# 1. Both player HUD areas with all three resources and active forecasts
	_save_screenshot("01_hud_three_resources_both_players.png")

	# 3. Selected reserve tile information
	p1.reserve = [&"barracks", &"church"]
	screen._queue_refresh()
	await _wait(2)
	screen._construction.select_slot(0)
	await _wait(2)
	_save_screenshot("03_reserve_tile_information_barracks.png")

	# 4. Placed Barracks and Church inspection
	board.inspect_cell(Vector2i(0, 4))
	await _wait(2)
	_save_screenshot("04_placed_barracks_and_church_inspection.png")

	# 5. Merchant offers with separate purchase and construction costs
	board.inspect_cell(Vector2i(1, 4))
	await _wait(2)
	screen._construction.get_node("%SelectedTileInfo/%ConsultOffersButton").emit_signal(&"pressed")
	await _wait(3)
	_save_screenshot("05_merchant_modal_separate_purchase_and_construction_costs.png")
	screen._merchant_modal.get_node("%CloseButton").emit_signal(&"pressed")
	await _wait(2)

	# 6. Insufficient-resource feedback
	p1.gold = 1 # Barracks costs 3 gold
	screen._queue_refresh()
	await _wait(2)
	screen._construction.select_slot(0)
	await _wait(2)
	_save_screenshot("06_insufficient_resource_feedback.png")

	# 7. Production feedback involving all three resources
	p1.gold = 10
	screen._queue_refresh()
	await _wait(2)
	screen._construction.get_node("%EndTurn").emit_signal(&"pressed")
	await process_frame
	_save_screenshot("07_multi_resource_production_feedback_pops.png")

	if screen._economy_tween != null:
		screen._economy_tween.custom_step(5.0)
	await _wait(3)

	# 8. Mixed-resource cost presentation using synthetic definition
	var mixed_def := TileDefinition.new()
	mixed_def.id = &"preview_mixed"
	mixed_def.display_name = "Forteresse sainte"
	mixed_def.texture_path = "res://assets/tiles/house.png"
	mixed_def.placement_cost_gold = 5
	mixed_def.placement_cost_military = 3
	mixed_def.placement_cost_faith = 2
	mixed_def.production_gold = 2
	mixed_def.production_faith = 1
	engine._catalog._register_definition(mixed_def)

	p1.reserve = [&"preview_mixed"]
	screen._queue_refresh()
	await _wait(2)
	screen._construction.select_slot(0)
	await _wait(2)
	_save_screenshot("08_mixed_resource_cost_presentation_fixture.png")

	screen.free()
	await _wait(2)
	quit()


func _save_screenshot(filename: String) -> void:
	var img: Image = root.get_texture().get_image()
	var path: String = _OUT_DIR.path_join(filename)
	img.save_png(path)
	print("Saved Full HD screenshot: %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _wait(frames: int) -> void:
	for i: int in range(frames):
		await process_frame
