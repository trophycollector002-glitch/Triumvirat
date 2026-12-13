extends SceneTree

## Tool script to capture representative Full HD review screenshots for I03-P04.
## Run via: godot --headless --path . -s tools/validation/capture_review_screenshots.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/screenshots"


func _init() -> void:
	pass


func _initialize() -> void:
	_capture_all.call_deferred()


func _capture_all() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://" + _OUT_DIR)
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)

	# 1. French: Acquisition Modal
	TranslationServer.set_locale("fr")
	var screen: MatchScreen = _SCENE.instantiate() as MatchScreen
	root.add_child(screen)
	await _wait(4)
	_save_screenshot("01_acquisition_modal_fr.png")

	# 2. Replacement Modal (FR)
	var p1: PlayerState = screen._match._players[1]
	for def: StringName in [&"house", &"straight_road", &"road_curve", &"road_end", &"house", &"straight_road"]:
		p1.add_to_reserve(def, 6)
	screen._queue_refresh()
	await _wait(2)
	var offer_btn: Button = screen._acquisition._offers.get_child(0).get_child(0).get_child(1)
	offer_btn.emit_signal(&"pressed")
	await _wait(2)
	_save_screenshot("02_replacement_modal_fr.png")

	# Cancel replacement
	screen._replacement.cancel()
	await _wait(2)

	# 3. Reserve with occupied and empty slots (FR)
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	p1.clear_reserve()
	p1.add_to_reserve(&"house", 6)
	p1.add_to_reserve(&"straight_road", 6)
	p1.add_to_reserve(&"road_curve", 6)
	screen._construction.clear_selection()
	screen._refresh()
	await _wait(2)
	_save_screenshot("03_reserve_grid_occupied_empty_fr.png")

	# 4. Selected reserve tile and board placement highlights (FR)
	screen._construction.select_slot(2) # road_curve
	await _wait(2)
	_save_screenshot("04_placement_highlights_fr.png")

	# 5. Invalid placement and edge mismatch feedback (FR)
	screen._construction.select_slot(1) # straight_road
	await _wait(2)
	var invalid_pos: Vector2 = screen._board._cell_rect(Vector2i(1, 5)).get_center()
	screen._board.update_preview(invalid_pos)
	screen._board.confirm_placement(invalid_pos)
	await _wait(2)
	_save_screenshot("05_invalid_placement_feedback_fr.png")

	# 6. Consultation after placement allowance exhaustion (FR)
	screen._construction.select_slot(2) # road_curve
	await _wait(2)
	var valid_pos: Vector2 = screen._board._cell_rect(Vector2i(1, 5)).get_center()
	screen._board.confirm_placement(valid_pos)
	await _wait(2)
	# Allowance is now 0. Select remaining house in slot 0 for consultation
	screen._construction.select_slot(0)
	await _wait(2)
	_save_screenshot("06_consultation_allowance_exhausted_fr.png")

	screen.free()
	await _wait(2)

	# English captures
	TranslationServer.set_locale("en")
	var screen_en: MatchScreen = _SCENE.instantiate() as MatchScreen
	root.add_child(screen_en)
	await _wait(4)
	_save_screenshot("en_01_acquisition_modal.png")

	screen_en._acquisition.get_node("%Skip").emit_signal(&"pressed")
	var p1_en: PlayerState = screen_en._match._players[1]
	p1_en.add_to_reserve(&"road_curve", 6)
	p1_en.add_to_reserve(&"straight_road", 6)
	screen_en._refresh()
	await _wait(2)
	screen_en._construction.select_slot(0)
	await _wait(2)
	_save_screenshot("en_04_placement_highlights.png")

	screen_en.free()
	print("Screenshots captured successfully in res://" + _OUT_DIR)
	quit(0)


func _save_screenshot(filename: String) -> void:
	var img: Image = root.get_texture().get_image()
	var path: String = "res://" + _OUT_DIR + "/" + filename
	var global_path: String = ProjectSettings.globalize_path(path)
	img.save_png(global_path)
	print("Saved screenshot: ", global_path)


func _wait(frames: int) -> void:
	for i in range(frames):
		await process_frame
