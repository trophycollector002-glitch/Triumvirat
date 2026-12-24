extends SceneTree

## Tool script to capture representative Full HD review screenshots for I07-P03.
## Run via: godot --rendering-driver opengl3 --path . -s tools/validation/capture_i07_p03.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i07-p03"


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

	# Skip draw phase to enter ACTIONS phase
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(2)

	var engine: MatchController = screen._match
	var board: BoardView = screen._board
	var camera: CameraController = screen._viewport.get_node("Viewport/Camera") as CameraController

	# Center camera around P1 home area (x: 0..4, y: 3..7)
	camera.position = Vector2(0, 464)
	await _wait(3)

	# -------------------------------------------------------------------------
	# Screenshot 1: Initial board showing neutral province boundaries
	# -------------------------------------------------------------------------
	await _save_screenshot("01_initial_board_neutral_provinces.png")

	# -------------------------------------------------------------------------
	# Screenshot 2: Multi-cell friendly territory with continuous outer boundary
	# (no internal ownership outlines between connected houses)
	# -------------------------------------------------------------------------
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 5)))
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 5)))
	board.queue_redraw()
	await _wait(3)
	await _save_screenshot("02_multi_cell_friendly_territory.png")

	# -------------------------------------------------------------------------
	# Screenshot 3: Adjacent opposing territories showing both ownership colors
	# (P1 blue territory touching P2 red territory, both boundaries visible)
	# -------------------------------------------------------------------------
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(3, 5)))
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(4, 5)))
	board.queue_redraw()
	await _wait(3)
	await _save_screenshot("03_adjacent_opposing_territories.png")

	# -------------------------------------------------------------------------
	# Screenshot 4: Controlled but incomplete province showing subtle controller tint
	# (P1 owns 3/5 cells in west_haven -> majority control achieved!)
	# -------------------------------------------------------------------------
	# Reset board and establish P1 control over west_haven with 3 tiles: (0,5), (1,5), (1,4)
	engine.restart_match()
	await _wait(3)
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(2)

	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 5)))
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4)))
	engine._province_states = ProvinceService.evaluate_province_states(engine._board, engine.get_province_map())
	board.queue_redraw()
	await _wait(3)
	await _save_screenshot("04_controlled_incomplete_province.png")

	# -------------------------------------------------------------------------
	# Screenshot 5: Mixed-ownership controlled province
	# (P1 owns 3 cells, P2 owns 2 cells in west_haven: province has blue tint,
	# but P2's houses at (2,4) and (3,4) retain red ownership borders!)
	# -------------------------------------------------------------------------
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(2, 4)))
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(3, 4)))
	engine._province_states = ProvinceService.evaluate_province_states(engine._board, engine.get_province_map())
	board.queue_redraw()
	await _wait(3)
	await _save_screenshot("05_mixed_ownership_controlled_province.png")

	# -------------------------------------------------------------------------
	# Screenshot 6: Active construction preview with territorial and provincial boundaries visible
	# -------------------------------------------------------------------------
	engine._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	board.select_reserve_slot(0)
	board._preview_cell = Vector2i(0, 4)
	board._refresh_preview_diagnostics()
	board.queue_redraw()
	await _wait(3)
	await _save_screenshot("06_active_construction_preview.png")
	board.cancel_construction()
	await _wait(2)

	# -------------------------------------------------------------------------
	# Screenshot 7: Zoomed-out board overview showing overall readability of the 12 provinces
	# -------------------------------------------------------------------------
	camera.zoom = Vector2(0.42, 0.42)
	camera.position = Vector2(520, 620)
	board.queue_redraw()
	await _wait(4)
	await _save_screenshot("07_zoomed_out_board_overview.png")

	print("ALL I07-P03 SCREENSHOTS CAPTURED SUCCESSFULLY.")
	quit(0)


func _save_screenshot(filename: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	var path: String = _OUT_DIR + "/" + filename
	img.save_png(path)
	print("Saved review screenshot: ", path)


func _wait(frames: int) -> void:
	for i in range(frames):
		await process_frame
