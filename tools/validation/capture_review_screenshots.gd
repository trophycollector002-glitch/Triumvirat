extends SceneTree

## Tool script to capture representative Full HD review screenshots for I04-P05.
## Run via: godot --headless --path . -s tools/validation/capture_review_screenshots.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i04-p05"


func _init() -> void:
	pass


func _initialize() -> void:
	_capture_all.call_deferred()


func _capture_all() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://" + _OUT_DIR)
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)

	# --- FRENCH CAPTURES ---
	TranslationServer.set_locale("fr")
	var screen: MatchScreen = _SCENE.instantiate() as MatchScreen
	root.add_child(screen)
	await _wait(4)

	# 1. Draw cards with construction costs (FR)
	_save_screenshot("01_draw_cards_construction_costs_fr.png")

	# Skip draw to enter actions
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(2)

	# 2. Unaffordable Trading Post in reserve (PO Regression scenario: 2 gold, cost 4)
	var p1: PlayerState = screen._match._players[1]
	p1.gold = 2
	p1.clear_reserve()
	p1.add_to_reserve(&"trading_post", 6)
	p1.add_to_reserve(&"bank", 6)
	screen._refresh()
	await _wait(2)
	screen._construction.select_slot(0) # Trading Post
	await _wait(2)
	_save_screenshot("02_unaffordable_trading_post_fr.png")

	# 3. Affordable Trading Post (4 gold) with placement highlights
	p1.gold = 4
	# Place vertical road East of starting house at (1, 5) so Trading Post has a legal cell at (1, 4)
	screen._match._board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(1, 5), 1))
	screen._refresh()
	await _wait(2)
	screen._construction.select_slot(0) # Re-select Trading Post with 4 gold
	await _wait(2)
	_save_screenshot("03_affordable_trading_post_placement_fr.png")

	# Confirm placement of Trading Post at (1, 4): South touches North of road at (1, 5)
	var place_pos: Vector2 = screen._board._cell_rect(Vector2i(1, 4)).get_center()
	screen._board.update_preview(place_pos)
	screen._board.confirm_placement(place_pos)
	await _wait(2)

	# Place a disconnected Trading Post at (3, 5) (cell South (3, 6) is empty -> desaturated!)
	var disconnected_post := TileInstance.new(&"trading_post", 1, Vector2i(3, 5))
	screen._match._board.place_tile(disconnected_post)

	# Place a Bank with cycle progress 2 at (1, 3)
	var bank_tile := TileInstance.new(&"bank", 1, Vector2i(1, 3))
	bank_tile.periodic_cycle_progress = 2
	screen._match._board.place_tile(bank_tile)
	screen._refresh()
	await _wait(2)

	# 4. Disconnected and connected Trading Posts (showing true desaturation & saturation recovery)
	_save_screenshot("04_disconnected_and_connected_trading_posts_fr.png")

	# 5. Bank cycle indicators and forecast HUD
	_save_screenshot("05_bank_cycle_indicators_and_forecast_fr.png")

	# 6. Friendly tile inspection (House at (0, 5))
	screen._construction.clear_selection()
	screen._board.cancel_construction()
	screen._board.inspect_cell(Vector2i(0, 5))
	await _wait(2)
	_save_screenshot("06_friendly_tile_inspection_fr.png")

	# 7. Opposing tile inspection (Player 2 House at (11, 5))
	screen._board.inspect_cell(Vector2i(11, 5))
	await _wait(2)
	_save_screenshot("07_opposing_tile_inspection_fr.png")

	screen.free()
	await _wait(2)

	# --- ENGLISH CAPTURES ---
	TranslationServer.set_locale("en")
	var screen_en: MatchScreen = _SCENE.instantiate() as MatchScreen
	root.add_child(screen_en)
	await _wait(4)

	# EN 1. Draw cards
	_save_screenshot("en_01_draw_cards_en.png")

	screen_en._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(2)

	# EN 2. Unaffordable Trading Post in reserve
	var p1_en: PlayerState = screen_en._match._players[1]
	p1_en.gold = 2
	p1_en.clear_reserve()
	p1_en.add_to_reserve(&"trading_post", 6)
	screen_en._refresh()
	await _wait(2)
	screen_en._construction.select_slot(0)
	await _wait(2)
	_save_screenshot("en_02_unaffordable_trading_post_en.png")

	# EN 3. Tile Inspection
	screen_en._construction.clear_selection()
	screen_en._board.inspect_cell(Vector2i(0, 5))
	await _wait(2)
	_save_screenshot("en_06_friendly_tile_inspection_en.png")

	screen_en.free()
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
