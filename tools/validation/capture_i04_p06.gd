extends SceneTree

## Run with the graphical renderer at 1920x1080 and --fixed-fps 60.
## Optionally pass --write-movie build/previews/i04-p06/economic-feedback.avi.

const MATCH_SCENE := preload("res://src/scenes/match/match.tscn")
const OUTPUT := "res://build/previews/i04-p06"
var _capture_failed: bool = false


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)
	await _capture_economy("fr")
	await _capture_restrictions("fr")
	await _capture_economy("en")
	await _capture_restrictions("en")
	quit(1 if _capture_failed else 0)


func _capture_economy(locale: String) -> void:
	TranslationServer.set_locale(locale)
	var screen := MATCH_SCENE.instantiate() as MatchScreen
	screen.match_config.starting_gold = 92
	screen.match_config.victory_gold_threshold = 98
	root.add_child(screen)
	await _frames(3)
	var engine: MatchController = screen._match
	var player: PlayerState = engine._players[1]
	player.add_to_reserve(&"trading_post", engine.get_reserve_capacity())
	_place_fixture(engine, &"house", Vector2i(1, 5), 3)
	_place_fixture(engine, &"straight_road", Vector2i(2, 6), 4, 1)
	var bank_cell := Vector2i(4, 5)
	_place_fixture(engine, &"bank", bank_cell, 5, 0, 2)
	engine._next_placement_sequence = 6
	screen._acquisition._skip.pressed.emit()
	await _frames(3)

	var post_cell := Vector2i(2, 5)
	screen._construction.select_slot(0)
	var post_point: Vector2 = screen._board._cell_rect(post_cell).get_center()
	if not screen._board.confirm_placement(screen._board.get_global_transform_with_canvas() * post_point):
		push_error("Cannot place Trading Post in capture fixture")
		_capture_failed = true
		screen.free()
		return
	await _frames(9)
	await _save("01_spending_" + locale)
	await _frames(9)
	await _save("02_spending_rise_" + locale)
	await _frames(22)

	screen._construction.end_turn_requested.emit()
	await _frames(9)
	await _save("03_house_production_" + locale)
	await _frames(25)
	await _save("04_trading_post_treasury_" + locale)
	screen._board.inspect_cell(bank_cell)
	await _frames(14)
	await _save("05_interest_and_inspection_" + locale)
	await _frames(16)
	await _save("06_interest_fade_" + locale)
	await _frames(18)
	if not screen._victory.visible:
		push_error("Victory modal did not open after the capture resolution")
		_capture_failed = true
	await _save("07_victory_" + locale)
	await _frames(30)
	screen.free()


func _capture_restrictions(locale: String) -> void:
	var screen := MATCH_SCENE.instantiate() as MatchScreen
	screen.match_config.starting_gold = 8
	root.add_child(screen)
	await _frames(3)
	var engine: MatchController = screen._match
	var player: PlayerState = engine._players[1]
	player.add_to_reserve(&"bank", engine.get_reserve_capacity())
	player.add_to_reserve(&"straight_road", engine.get_reserve_capacity())
	engine._board._tiles.clear()
	_place_fixture(engine, &"trading_post", Vector2i(1, 5), 1)
	for cell: Vector2i in [Vector2i(0, 5), Vector2i(1, 4), Vector2i(2, 5), Vector2i(2, 6)]:
		engine._board.place_tile(TileInstance.new(&"house", 2, cell))
	for cell: Vector2i in [Vector2i(1, 7), Vector2i(0, 6)]:
		engine._board.place_tile(TileInstance.new(&"straight_road", 2, cell, 1))
	screen._acquisition._skip.pressed.emit()
	await _frames(3)
	screen._construction.select_slot(0)
	await _frames(3)
	await _save("08_fixed_restriction_" + locale)
	await _frames(30)
	screen._construction.select_slot(1)
	await _frames(3)
	await _save("09_rotatable_restriction_" + locale)
	await _frames(30)
	screen.free()


func _place_fixture(engine: MatchController, id: StringName, cell: Vector2i,
		sequence: int, orientation: int = 0, cycle: int = 0) -> void:
	var tile := TileInstance.new(id, 1, cell, orientation)
	tile.placement_sequence = sequence
	tile.periodic_cycle_progress = cycle
	if not engine._board.place_tile(tile):
		push_error("Cannot place capture fixture tile at %s" % cell)
		_capture_failed = true


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var frame: Image = root.get_texture().get_image()
	var path: String = OUTPUT.path_join(name + ".png")
	if frame.get_size() != Vector2i(1920, 1080) or frame.save_png(path) != OK:
		push_error("Could not save Full HD capture: %s (%s)" % [path, frame.get_size()])
		_capture_failed = true
	else:
		print(path)


func _frames(count: int) -> void:
	for index: int in range(count):
		await process_frame
