extends SceneTree

## Tool script to capture representative Full HD review screenshots for I08-P03 Playable Religious Confrontation.
## Run via: godot --path . -s tools/validation/capture_i08_p03.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i08-p03"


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
	await _wait(8)

	var p1: PlayerState = screen._match._players[1]
	var p2: PlayerState = screen._match._players[2]
	p1.gold = 20
	p1.military = 10
	p1.faith = 24
	p2.gold = 20

	# Skip initial draft to reach ACTIONS phase
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(6)

	# Place an allied Church at (1, 5) ready to act (cooldown 0)
	var church_tile := TileInstance.new(&"church", 1, Vector2i(1, 5), 0)
	church_tile.offensive_cooldown_turns = 0
	church_tile.has_initial_attack_delay = false
	screen._match._board.place_tile(church_tile)

	# Place an enemy Church at (2, 5) with full 3/3 Fervor
	var enemy_church := TileInstance.new(&"church", 2, Vector2i(2, 5), 0)
	enemy_church.religious_loyalty = 3
	enemy_church.physical_integrity = 1
	screen._match._board.place_tile(enemy_church)

	screen._refresh()
	await _wait(6)

	# 1. Church inspection: Power 2, Range 2, Cooldown 3, Cost 8 Faith, "Convertir · 8"
	screen._board.inspect_cell(Vector2i(1, 5))
	await _wait(6)
	_save_screenshot("01_church_inspection_religious_offensive_stats.png")

	# 2. Religious targeting mode: violet range tint and target reticle
	screen._board.start_offensive_targeting(Vector2i(1, 5))
	await _wait(6)
	_save_screenshot("02_religious_targeting_mode_range_and_reticles.png")

	# 3. Deterministic religious target preview card: hovering (2, 5)
	var preview: Dictionary = ConfrontationService.preview_offensive_action(
		screen._match._board, 1, Vector2i(1, 5), Vector2i(2, 5), screen._match._catalog
	)
	screen._board._show_offensive_preview_card(preview)
	await _wait(6)
	_save_screenshot("03_deterministic_religious_preview_card.png")
	screen._board.cancel_offensive_targeting()
	await _wait(4)

	# 4. Weaken enemy Church (3 -> 1 Fervor) and inspect it
	var t: int = screen._match.get_turn_id()
	screen._match.try_activate_offensive_ability(1, t, Vector2i(1, 5), Vector2i(2, 5))
	screen._refresh()
	await _wait(6)
	screen._board.inspect_cell(Vector2i(2, 5))
	await _wait(6)
	_save_screenshot("04_weakened_enemy_building_empty_fervor_segments.png")

	# 5. Convert building: reset cooldown on P1 church and execute terminal conversion
	church_tile.offensive_cooldown_turns = 0
	screen._match.try_activate_offensive_ability(1, t, Vector2i(1, 5), Vector2i(2, 5))
	screen._refresh()
	await _wait(6)
	screen._board.inspect_cell(Vector2i(2, 5))
	await _wait(6)
	_save_screenshot("05_converted_building_restored_fervor_and_new_ownership.png")

	# 6. Territorial victory through conversion: remove all other P2 tiles, leave only 1 at (3, 5), then convert it
	screen._match._board.remove_tile(Vector2i(11, 5)) # Remove P2's starting house
	var p2_sole := TileInstance.new(&"house", 2, Vector2i(3, 5), 0)
	p2_sole.religious_loyalty = 1
	screen._match._board.place_tile(p2_sole)
	church_tile.offensive_cooldown_turns = 0
	p1.faith = 10
	screen._refresh()
	await _wait(4)

	screen._match.try_activate_offensive_ability(1, t, Vector2i(1, 5), Vector2i(3, 5))
	screen._refresh()
	await _wait(10)
	_save_screenshot("06_territorial_victory_through_conversion.png")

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
