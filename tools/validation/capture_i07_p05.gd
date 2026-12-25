extends SceneTree

## Full HD review captures for I07-P05-F01 and the existing recurring-production cascade.
## Run with --fixed-fps 60 to sample the same animation frames each time.

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i07-p05-f01"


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

	# West Haven at native zoom, with both a rotated road and an inactive Trading Post.
	camera.position = Vector2(0, 280)
	engine._board.place_tile(TileInstance.new(&"straight_road", 2, Vector2i(1, 5), 1))
	engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4)))
	engine._board.place_tile(TileInstance.new(&"trading_post", 1, Vector2i(2, 4)))
	engine._province_states = ProvinceService.evaluate_province_states(engine._board, engine.get_province_map())
	board.queue_redraw()
	await _wait(8)

	var tid: int = engine.get_turn_id()
	engine._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	var placed := engine.try_place_from_reserve(1, tid, Vector2i(3, 4), 0, engine.get_reserve_revision(1))
	assert(placed)
	var effect := board.get_active_province_activations()[0] as ProvinceActivationEffect
	await _capture_activation(effect, "campaign")

	# Activate the 11-cell Central Crossing fixture at board overview zoom.
	var cc: ProvinceDefinition = engine.get_province_map().get_province_by_id(&"central_crossing")
	for cell: Vector2i in cc.cells:
		if cell != Vector2i(6, 5):
			var owner := 2 if cell.x == 3 else 1
			engine._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, owner, cell))
	engine._province_states = ProvinceService.evaluate_province_states(engine._board, engine.get_province_map())
	engine._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	engine._players[1].placement_allowance = 1
	board.set_visualization_mode(BoardView.VisualizationMode.PROVINCE)
	camera.zoom_at(Vector2(640, 480), -20.0, true)
	await _wait(24)
	placed = engine.try_place_from_reserve(1, tid, Vector2i(6, 5), 0, engine.get_reserve_revision(1))
	assert(placed)
	effect = board.get_active_province_activations()[0] as ProvinceActivationEffect
	await _capture_activation(effect, "overview")

	# Return to native zoom and capture the preserved recurring cascade.
	board.set_visualization_mode(BoardView.VisualizationMode.CAMPAIGN)
	camera.zoom = Vector2.ONE
	camera.position = Vector2(300, 450)
	await _wait(24)

	# End turn to trigger resolution cascade
	screen._on_end_turn_requested()
	# Wait for step 2 provincial pulse and floating pops to appear (~15-20 frames)
	await _wait(20)
	await _save_screenshot("recurring_provincial_production.png")

	print("ALL I07-P05-F01 SCREENSHOTS CAPTURED SUCCESSFULLY.")
	quit(0)


func _capture_activation(effect: ProvinceActivationEffect, prefix: String) -> void:
	var stages := {
		"01_impulse": 0.075,
		"02_lift": 0.50,
		"03_landing": 0.86,
		"04_reward": 1.18,
	}
	for stage: String in stages:
		while is_instance_valid(effect) and effect._elapsed < stages[stage]:
			await process_frame
		await _save_screenshot("%s_%s.png" % [prefix, stage])
	while is_instance_valid(effect):
		await process_frame
	await _save_screenshot("%s_05_restored.png" % prefix)


func _save_screenshot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var path: String = _OUT_DIR + "/" + filename
	var error := img.save_png(path)
	assert(error == OK)
	print("Saved review screenshot: ", path)


func _wait(frames: int) -> void:
	for i in range(frames):
		await process_frame
