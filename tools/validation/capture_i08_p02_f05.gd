extends SceneTree

## Tool script to capture representative Full HD review screenshots for I08-P02-F05.
## Run via: godot --headless --path . -s tools/validation/capture_i08_p02_f05.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i08-p02-f05"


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
	root.add_child(screen)
	await _wait(6)

	var p1: PlayerState = screen._match._players[1]
	p1.gold = 10
	p1.military = 10
	p1.faith = 10

	# 1. Unplaced Barracks in reserve: full segmented gauges (3 red Defense, 1 violet Fervor), compatible (green illustration outline), neutral card border
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(4)

	p1.clear_reserve()
	p1.add_to_reserve(&"barracks", 6)
	p1.add_to_reserve(&"straight_road", 6)
	screen._refresh()
	await _wait(4)

	# Select Barracks (compatible adjacent to starting house at (0, 5))
	screen._construction.select_slot(0)
	await _wait(4)
	_save_screenshot("01_unplaced_barracks_full_segmented_gauges.png")

	# 2. Damaged placed building: placed Barracks damaged to 1/3 physical integrity
	# Placed tile inspection has NO compatibility outline, neutral card border, and shows 1 filled + 2 empty segments
	screen._construction.clear_selection()
	var barracks_inst := TileInstance.new(&"barracks", 1, Vector2i(1, 5), 0)
	barracks_inst.physical_integrity = 1
	screen._match._board.place_tile(barracks_inst)
	screen._refresh()
	await _wait(4)

	screen._board.inspect_cell(Vector2i(1, 5))
	await _wait(4)
	_save_screenshot("02_damaged_placed_barracks_segments.png")

	# 3. Compatible tile with green illustration outline and neutral card border
	screen._construction.clear_selection()
	p1.clear_reserve()
	p1.add_to_reserve(&"house", 6)
	screen._refresh()
	await _wait(4)
	screen._construction.select_slot(0)
	await _wait(4)
	_save_screenshot("03_compatible_tile_green_illustration_outline.png")

	# 4. Incompatible tile with red illustration outline and neutral card border
	# Block all surroundings or select straight road oriented so it cannot connect
	screen._construction.clear_selection()
	p1.clear_reserve()
	p1.add_to_reserve(&"straight_road", 6)
	# Surround target cell with incompatible contacts
	screen._match._board._tiles.clear()
	for tile: TileInstance in [
		TileInstance.new(&"trading_post", 1, Vector2i(1, 0)),
		TileInstance.new(&"house", 2, Vector2i(0, 0)),
		TileInstance.new(&"house", 2, Vector2i(2, 0)),
		TileInstance.new(&"house", 2, Vector2i(2, 1)),
		TileInstance.new(&"straight_road", 2, Vector2i(1, 2), 1),
		TileInstance.new(&"straight_road", 2, Vector2i(0, 1), 1),
	]:
		screen._match._board.place_tile(tile)
	screen._refresh()
	await _wait(4)
	screen._construction.select_slot(0)
	await _wait(4)
	_save_screenshot("04_incompatible_tile_red_illustration_outline.png")

	screen.free()
	await _wait(2)
	quit()


func _save_screenshot(filename: String) -> void:
	var img: Image = root.get_texture().get_image()
	var path: String = _OUT_DIR.path_join(filename)
	img.save_png(path)
	print("Saved screenshot: %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _wait(frames: int) -> void:
	for i: int in range(frames):
		await process_frame
