extends SceneTree

## Tool script to capture representative Full HD review screenshots for I07-P04-F01.
## Run via: godot --rendering-driver opengl3 --path . -s tools/validation/capture_i07_p04_f01.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i07-p04-f01"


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

	# Center camera around P1 home area (x: 0..5, y: 3..8)
	camera.position = Vector2(0, 464)

	# Place representative tiles: P1 road and houses in west_haven
	engine._board.place_tile(TileInstance.new(TileCatalog.STRAIGHT_ROAD_ID, 1, Vector2i(1, 5), 0))
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4), 0))
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 4), 0))
	engine._province_states = ProvinceService.evaluate_province_states(engine._board, engine.get_province_map())
	board.queue_redraw()
	await _wait(4)

	# -------------------------------------------------------------------------
	# Screenshot 1: Campaign View showing clearly visible dual-stroke boundaries
	# -------------------------------------------------------------------------
	await _save_screenshot("01_campaign_view_dual_stroke_boundaries.png")

	# -------------------------------------------------------------------------
	# Screenshot 2: Province View with no hovered province and no floating cards
	# (shows geographic continuity: terrain ~25%, buildings ~22%, dominant colors)
	# -------------------------------------------------------------------------
	screen._on_view_requested(true)
	# Wait for 220ms view transition tween to settle
	await _wait(18)
	board.clear_hover_province()
	await _wait(2)
	await _save_screenshot("02_province_view_uncluttered_no_hover.png")

	# -------------------------------------------------------------------------
	# Screenshot 3: Province View with hovered province (west_haven)
	# (shows highlighted cells, emphasized contour, and single information card)
	# -------------------------------------------------------------------------
	board.update_hover_province(Vector2i(1, 4))
	await _wait(6)
	await _save_screenshot("03_province_view_hovered_province_with_card.png")

	print("ALL I07-P04-F01 SCREENSHOTS CAPTURED SUCCESSFULLY.")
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
