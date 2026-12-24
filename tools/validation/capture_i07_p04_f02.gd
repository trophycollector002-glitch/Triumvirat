extends SceneTree

## Tool script to capture representative Full HD review screenshots for I07-P04-F02.
## Run via: godot --rendering-driver opengl3 --path . -s tools/validation/capture_i07_p04_f02.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i07-p04-f02"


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

	# Switch to Province View
	screen._on_view_requested(true)
	await _wait(18)

	# -------------------------------------------------------------------------
	# Screenshot 1: Single-resource province hover card (west_haven)
	# -------------------------------------------------------------------------
	board.update_hover_province(Vector2i(1, 4))
	await _wait(10)
	await _save_screenshot("01_single_resource_province_hover_card.png")

	# -------------------------------------------------------------------------
	# Screenshot 2: Mixed-resource province hover card (central_crossing)
	# -------------------------------------------------------------------------
	board.update_hover_province(Vector2i(5, 7))
	await _wait(10)
	await _save_screenshot("02_mixed_resource_province_hover_card.png")

	print("ALL I07-P04-F02 SCREENSHOTS CAPTURED SUCCESSFULLY.")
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
