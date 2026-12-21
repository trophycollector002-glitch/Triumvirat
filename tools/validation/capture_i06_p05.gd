extends SceneTree

## Tool script to capture representative Full HD review screenshots for I06-P05.
## Run via: godot --rendering-driver opengl3 --path . -s tools/validation/capture_i06_p05.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i06-p05"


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

	# Skip draw to enter ACTIONS phase
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(2)

	var engine: MatchController = screen._match
	var board: BoardView = screen._board
	var p1: PlayerState = engine._players[1]
	var thresholds: Dictionary = {
		ResourceType.Type.GOLD: 100,
		ResourceType.Type.MILITARY: 100,
		ResourceType.Type.FAITH: 100,
	}

	# 1. Economic Victory Modal
	p1.gold = 105
	p1.military = 12
	p1.faith = 8
	screen._victory.show_winner(p1, 6, [ResourceType.Type.GOLD], thresholds)
	await _wait(4)
	_save_screenshot("01_economic_victory.png")
	screen._victory.hide()
	await _wait(2)

	# 2. Military Victory Modal
	p1.gold = 25
	p1.military = 102
	p1.faith = 14
	screen._victory.show_winner(p1, 7, [ResourceType.Type.MILITARY], thresholds)
	await _wait(4)
	_save_screenshot("02_military_victory.png")
	screen._victory.hide()
	await _wait(2)

	# 3. Religious Victory Modal
	p1.gold = 18
	p1.military = 30
	p1.faith = 101
	screen._victory.show_winner(p1, 8, [ResourceType.Type.FAITH], thresholds)
	await _wait(4)
	_save_screenshot("03_religious_victory.png")
	screen._victory.hide()
	await _wait(2)

	# 4. Double Victory (Military + Faith)
	p1.gold = 35
	p1.military = 104
	p1.faith = 100
	screen._victory.show_winner(p1, 9, [ResourceType.Type.MILITARY, ResourceType.Type.FAITH], thresholds)
	await _wait(4)
	_save_screenshot("04_double_victory_military_faith.png")
	screen._victory.hide()
	await _wait(2)

	# 5. Three-Pillar Triumph (Gold + Military + Faith)
	p1.gold = 110
	p1.military = 105
	p1.faith = 102
	screen._victory.show_winner(p1, 10, [ResourceType.Type.GOLD, ResourceType.Type.MILITARY, ResourceType.Type.FAITH], thresholds)
	await _wait(4)
	_save_screenshot("05_three_pillar_triumph.png")
	screen._victory.hide()
	await _wait(2)

	# 6. Dense production cascade
	# Setup board with productive cluster
	var road_15 := TileInstance.new(&"straight_road", 1, Vector2i(1, 5), 1)
	engine._board.place_tile(road_15)
	var barracks := TileInstance.new(&"barracks", 1, Vector2i(0, 4), 0)
	engine._board.place_tile(barracks)
	var church := TileInstance.new(&"church", 1, Vector2i(0, 6), 0)
	engine._board.place_tile(church)
	var trading_post := TileInstance.new(&"trading_post", 1, Vector2i(1, 4), 0)
	engine._board.place_tile(trading_post)
	var extra_house := TileInstance.new(&"house", 1, Vector2i(1, 6), 0)
	engine._board.place_tile(extra_house)

	screen._queue_refresh()
	await _wait(2)

	# Show simultaneous overlapping pops
	board.show_resource_pop(Vector2i(0, 5), 1, 1.2, screen.theme, ResourceType.Type.GOLD)
	board.show_resource_pop(Vector2i(1, 6), 1, 1.2, screen.theme, ResourceType.Type.GOLD)
	board.show_resource_pop(Vector2i(1, 4), 3, 1.2, screen.theme, ResourceType.Type.GOLD)
	board.show_resource_pop(Vector2i(0, 4), 2, 1.2, screen.theme, ResourceType.Type.MILITARY)
	board.show_resource_pop(Vector2i(0, 6), 2, 1.2, screen.theme, ResourceType.Type.FAITH)
	await _wait(2)
	_save_screenshot("06_dense_production_cascade.png")
	board.clear_resource_pops()

	# 7. Mixed-resource tile information
	# Display synthetic multi-resource cost & production definition
	var mixed_def := TileDefinition.new()
	mixed_def.id = &"synth_preview"
	mixed_def.display_name = "Bastion Sacré"
	mixed_def.name_key = &"Bastion Sacré"
	mixed_def.texture_path = "res://assets/tiles/barracks.png"
	mixed_def.placement_cost_gold = 5
	mixed_def.placement_cost_military = 3
	mixed_def.placement_cost_faith = 2
	mixed_def.production_gold = 2
	mixed_def.production_faith = 1
	mixed_def.edge_north = TileDefinition.EDGE_GRASS
	mixed_def.edge_east = TileDefinition.EDGE_GRASS
	mixed_def.edge_south = TileDefinition.EDGE_GRASS
	mixed_def.edge_west = TileDefinition.EDGE_GRASS

	p1.gold = 5
	p1.military = 1 # Missing military -> highlighted red!
	p1.faith = 2
	screen._construction._selected_tile_info.show_tile(mixed_def, 0, false, p1.gold, p1.military, p1.faith)
	screen._construction._selected_tile_info.show()
	screen._construction._empty_selection.hide()
	await _wait(2)
	_save_screenshot("07_mixed_resource_tile_information.png")

	print("ALL PREVIEWS CAPTURED SUCCESSFULLY in " + _OUT_DIR)
	quit(0)


func _save_screenshot(filename: String) -> void:
	var image: Image = root.get_viewport().get_texture().get_image()
	var path: String = _OUT_DIR + "/" + filename
	var err: Error = image.save_png(path)
	if err == OK:
		print("  -> Saved: " + path)
	else:
		printerr("  -> FAILED to save: " + path + " (err: %d)" % err)


func _wait(frames: int) -> void:
	for i: int in range(frames):
		await process_frame
