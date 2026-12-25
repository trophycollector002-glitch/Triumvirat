extends SceneTree

## Tool script to capture representative Full HD review screenshots for I07-P05.
## Run via: godot --rendering-driver opengl3 --path . -s tools/validation/capture_i07_p05.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i07-p05"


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

	# Setup P1 near-completion of west_haven (4/5 cells occupied)
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 5), 0))
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4), 0))
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(2, 4), 0))
	engine._province_states = ProvinceService.evaluate_province_states(engine._board, engine.get_province_map())
	board.queue_redraw()
	await _wait(4)

	# -------------------------------------------------------------------------
	# Screenshot 1: Stage B Territorial Illumination & Boundary Accent
	# Trigger final cell placement via public command
	# -------------------------------------------------------------------------
	var tid: int = engine.get_turn_id()
	engine._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	assert(engine.try_place_from_reserve(1, tid, Vector2i(3, 4), 0, engine.get_reserve_revision(1)))
	# Wait for wave to reach territorial illumination (approx 450-600ms = ~30 frames)
	await _wait(30)
	await _save_screenshot("01_province_activation_wave_and_glow.png")

	# -------------------------------------------------------------------------
	# Screenshot 2: Stage C Floating Reward Revelation Banner at Anchor
	# (approx 1050ms = ~35 more frames)
	# -------------------------------------------------------------------------
	await _wait(35)
	await _save_screenshot("02_province_activation_reward_revelation.png")

	# Settle remaining activation animation
	await _wait(40)

	# -------------------------------------------------------------------------
	# Screenshot 3: Recurring Provincial Production Cascade Step 2
	# Complete a mixed-resource province (central_crossing) and end turn
	# -------------------------------------------------------------------------
	var cc: ProvinceDefinition = engine.get_province_map().get_province_by_id(&"central_crossing")
	for cell: Vector2i in cc.cells:
		engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, cell, 0))
	engine._province_states = ProvinceService.evaluate_province_states(engine._board, engine.get_province_map())

	camera.position = Vector2(300, 600)
	board.queue_redraw()
	await _wait(4)

	# End turn to trigger resolution cascade
	screen._on_end_turn_requested()
	# Wait for step 2 provincial pulse and floating pops to appear (~15-20 frames)
	await _wait(20)
	await _save_screenshot("03_recurring_provincial_production_cascade.png")

	print("ALL I07-P05 SCREENSHOTS CAPTURED SUCCESSFULLY.")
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
