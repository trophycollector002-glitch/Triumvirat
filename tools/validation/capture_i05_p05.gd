extends SceneTree

## Tool script to capture representative Full HD review screenshots for I05-P05.
## Run via: godot --rendering-driver opengl3 --path . -s tools/validation/capture_i05_p05.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i05-p05"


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

	# Skip initial draw to enter ACTIONS phase
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(2)

	var engine: MatchController = screen._match
	var board: BoardView = screen._board
	var p1: PlayerState = engine._players[1]

	# Setup board:
	# House at (0, 5)
	# Road NS at (1, 5)
	# General Market (connected, ready) at (1, 4)
	var road_15 := TileInstance.new(&"straight_road", 1, Vector2i(1, 5), 1)
	engine._board.place_tile(road_15)

	var gm := TileInstance.new(&"general_market", 1, Vector2i(1, 4), 0)
	gm.purchase_allowance = 1
	gm.merchant_offers = [&"house", &"bank", &"trading_post"]
	engine._board.place_tile(gm)

	# Connected Merchants Guild at (1, 6) with connecting road to its East at (2, 6)
	var road_26 := TileInstance.new(&"straight_road", 1, Vector2i(2, 6), 0)
	engine._board.place_tile(road_26)

	var guild := TileInstance.new(&"merchants_guild", 1, Vector2i(1, 6), 0)
	guild.purchase_allowance = 1
	guild.merchant_offers = [&"house", &"bank", &"trading_post"]
	engine._board.place_tile(guild)

	p1.gold = 10
	screen._queue_refresh()
	await _wait(3)

	# 1. Purchase from General Market (price 2g) -> capture midflight spending pop
	board.inspect_cell(Vector2i(1, 4))
	await _wait(2)
	screen._construction.get_node("%SelectedTileInfo/%ConsultOffersButton").emit_signal(&"pressed")
	await _wait(2)

	var purchase_btn_0: Button = screen._merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn_0.emit_signal(&"pressed")
	await process_frame

	# Animation sequence Frame 1 / Midflight spending pop
	_save_screenshot("01_merchant_purchase_spending_pop_midflight.png")
	_save_screenshot("08_spending_animation_sequence_frame1.png")

	# Step tween partially
	if screen._economy_tween != null:
		screen._economy_tween.custom_step(0.2)
	await process_frame
	_save_screenshot("08_spending_animation_sequence_frame2.png")

	if screen._economy_tween != null:
		screen._economy_tween.custom_step(0.2)
	await process_frame
	_save_screenshot("08_spending_animation_sequence_frame3.png")

	# Finish tween
	if screen._economy_tween != null:
		screen._economy_tween.custom_step(2.0)
	await _wait(2)

	# 2. Settled HUD treasury and updated reserve with gray indicator
	_save_screenshot("02_merchant_purchase_settled_hud_and_reserve.png")
	_save_screenshot("08_spending_animation_sequence_frame4.png")

	# 3. Full-reserve replacement spending feedback
	# Fill reserve to 6/6
	p1.reserve = [&"house", &"straight_road", &"road_curve", &"road_end", &"trading_post", &"house"]
	guild.purchase_allowance = 1
	screen._queue_refresh()
	await _wait(2)

	board.inspect_cell(Vector2i(1, 6))
	await _wait(2)
	screen._construction.get_node("%SelectedTileInfo/%ConsultOffersButton").emit_signal(&"pressed")
	await _wait(2)

	# Purchase Bank (price 3g) from Guild -> replacement view
	var buy_bank_btn: Button = screen._merchant_modal.get_node("%Offers").get_child(1).get_child(0).get_child(-1)
	buy_bank_btn.emit_signal(&"pressed")
	await _wait(2)

	# Select slot 0 and confirm
	var slot_btn: Button = screen._merchant_modal.get_node("%ReplacementSlots").get_child(0)
	slot_btn.button_pressed = true
	slot_btn.emit_signal(&"pressed")
	await _wait(1)
	screen._merchant_modal.get_node("%ConfirmReplacement").emit_signal(&"pressed")
	await process_frame

	_save_screenshot("03_full_reserve_replacement_spending_pop.png")

	if screen._economy_tween != null:
		screen._economy_tween.custom_step(2.0)
	await _wait(2)

	# 4. Successive economic animation chaining
	# Place Bank at (0, 4) (cost 8g) while gold is 5 -> let's give 15g to demonstrate successive chaining
	p1.gold = 15
	gm.purchase_allowance = 1
	screen._queue_refresh()
	await _wait(2)

	board.inspect_cell(Vector2i(1, 4))
	await _wait(2)
	screen._construction.get_node("%SelectedTileInfo/%ConsultOffersButton").emit_signal(&"pressed")
	await _wait(2)
	screen._merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1).emit_signal(&"pressed")
	await process_frame
	if screen._economy_tween != null:
		screen._economy_tween.custom_step(0.1)

	_save_screenshot("04_successive_economic_animations_chaining.png")

	if screen._economy_tween != null:
		screen._economy_tween.custom_step(2.0)
	await _wait(2)

	# 5. End-of-turn resolution following a purchase
	screen._construction.get_node("%EndTurn").emit_signal(&"pressed")
	await process_frame
	_save_screenshot("05_end_of_turn_resolution_after_purchase.png")

	if screen._economy_tween != null:
		screen._economy_tween.custom_step(5.0)
	await _wait(3)

	# 6. Standalone victory screen
	# Trigger victory by setting gold >= threshold (100) and resolving
	p1.gold = 99
	engine._active_player_id = 1
	engine._state = MatchController.State.PLAYER_TURN
	engine._turn_phase = MatchController.TurnPhase.ACTIONS
	screen._acquisition.hide()
	screen._queue_refresh()
	await _wait(2)

	screen._construction.get_node("%EndTurn").emit_signal(&"pressed")
	if screen._economy_tween != null:
		screen._economy_tween.custom_step(5.0)
	await _wait(4)

	_save_screenshot("06_standalone_victory_screen.png")

	# 7. Restarted match clean state
	screen._victory.get_node("%Restart").emit_signal(&"pressed")
	await _wait(3)
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(2)
	_save_screenshot("07_restarted_match_clean_state.png")

	screen.free()
	await _wait(2)
	quit()


func _save_screenshot(filename: String) -> void:
	var img: Image = root.get_texture().get_image()
	var path: String = _OUT_DIR.path_join(filename)
	img.save_png(path)
	print("Saved Full HD screenshot: %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _wait(frames: int) -> void:
	for i: int in range(frames):
		await process_frame
