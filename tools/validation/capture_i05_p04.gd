extends SceneTree

## Tool script to capture representative Full HD review screenshots for I05-P04.
## Run via: godot --headless --path . -s tools/validation/capture_i05_p04.gd

const _SCENE := preload("res://src/scenes/match/match.tscn")
const _OUT_DIR := "build/previews/i05-p04"


func _init() -> void:
	pass


func _initialize() -> void:
	_capture_all.call_deferred()


func _capture_all() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://" + _OUT_DIR)
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)

	# =========================================================================
	# FRENCH CAPTURES
	# =========================================================================
	TranslationServer.set_locale("fr")
	var screen: MatchScreen = _SCENE.instantiate() as MatchScreen
	screen.economy_animation_scale = 0.0
	root.add_child(screen)
	await _wait(4)

	# Skip draw to enter actions phase
	screen._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(2)

	var engine: MatchController = screen._match
	var board: BoardView = screen._board
	var p1: PlayerState = engine._players[1]

	# Setup P1 board:
	# House at (0, 5)
	# Road NS at (1, 5)
	# General Market (connected, ready, Green) at (1, 4)
	var road_15 := TileInstance.new(&"straight_road", 1, Vector2i(1, 5), 1)
	engine._board.place_tile(road_15)

	var gm := TileInstance.new(&"general_market", 1, Vector2i(1, 4), 0)
	gm.purchase_allowance = 1
	gm.merchant_offers = [&"house", &"bank", &"trading_post"]
	engine._board.place_tile(gm)

	# Disconnected merchant (Amber, desaturated) at (3, 5)
	var mm_disc := TileInstance.new(&"materials_merchant", 1, Vector2i(3, 5), 0)
	mm_disc.purchase_allowance = 1
	mm_disc.merchant_offers = [&"straight_road", &"road_curve", &"road_end"]
	engine._board.place_tile(mm_disc)

	# Connected Merchants Guild at (1, 6) touching South of road (1, 5)
	var guild := TileInstance.new(&"merchants_guild", 1, Vector2i(1, 6), 0)
	guild.purchase_allowance = 1
	guild.merchant_offers = [&"house", &"bank", &"trading_post"]
	engine._board.place_tile(guild)

	# Opponent merchant (Player 2) at (10, 5)
	var opp_gm := TileInstance.new(&"general_market", 2, Vector2i(10, 5), 0)
	opp_gm.purchase_allowance = 1
	opp_gm.merchant_offers = [&"house", &"straight_road", &"bank"]
	engine._board.place_tile(opp_gm)

	# Set gold to 2 (so House [2g] is affordable, but Bank [3g] is unaffordable!)
	p1.gold = 2
	screen._queue_refresh()
	await _wait(3)

	# 1. Connected merchant inspection (FR)
	board.inspect_cell(Vector2i(1, 4))
	await _wait(2)
	_save_screenshot("01_connected_merchant_inspection_fr.png")

	# 2. Commercial modal with affordable and unaffordable offers (FR)
	screen._construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _wait(2)
	_save_screenshot("02_commercial_modal_offers_fr.png")

	# Close modal
	screen._merchant_modal.get_node("%CloseButton").emit_signal(&"pressed")
	await _wait(2)

	# 3. Full-reserve replacement view (FR)
	p1.gold = 10
	p1.reserve = [&"house", &"straight_road", &"road_curve", &"road_end", &"bank", &"trading_post"]
	screen._queue_refresh()
	await _wait(2)

	# Open modal and click purchase on offer 0 (House)
	screen._construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _wait(2)
	var purchase_btn_0: Button = screen._merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn_0.emit_signal(&"pressed")
	await _wait(2)
	_save_screenshot("03_full_reserve_replacement_fr.png")

	# Select slot 1 and confirm replacement
	var slot_btn_1: Button = screen._merchant_modal.get_node("%ReplacementSlots").get_child(1)
	slot_btn_1.button_pressed = true
	slot_btn_1.emit_signal(&"pressed")
	await _wait(1)
	screen._merchant_modal.get_node("%ConfirmReplacement").emit_signal(&"pressed")
	await _wait(3)

	# 4. Exhausted merchant inspection (FR) - allowance 0, Gray indicator
	board.inspect_cell(Vector2i(1, 4))
	await _wait(2)
	_save_screenshot("04_exhausted_merchant_inspection_fr.png")

	# 5. Disconnected merchant inspection (FR) - Amber indicator, desaturated
	board.inspect_cell(Vector2i(3, 5))
	await _wait(2)
	_save_screenshot("05_disconnected_merchant_inspection_fr.png")

	# 6. Opponent merchant inspection (FR) - Read-only, no consult button
	board.inspect_cell(Vector2i(10, 5))
	await _wait(2)
	_save_screenshot("06_opponent_merchant_inspection_fr.png")

	# 7. Guild production forecast and all three indicator states (FR)
	# Inspect Guild (1, 6)
	board.inspect_cell(Vector2i(1, 6))
	await _wait(2)
	_save_screenshot("07_guild_production_forecast_and_three_indicators_fr.png")

	# 8. Representative board composition with all merchant illustrations (FR)
	board.clear_inspection()
	await _wait(2)
	_save_screenshot("08_representative_board_composition_fr.png")

	screen.free()
	await _wait(2)

	# =========================================================================
	# ENGLISH CAPTURES
	# =========================================================================
	TranslationServer.set_locale("en")
	var screen_en: MatchScreen = _SCENE.instantiate() as MatchScreen
	screen_en.economy_animation_scale = 0.0
	root.add_child(screen_en)
	await _wait(4)

	screen_en._acquisition.get_node("%Skip").emit_signal(&"pressed")
	await _wait(2)

	var engine_en: MatchController = screen_en._match
	var board_en: BoardView = screen_en._board
	var p1_en: PlayerState = engine_en._players[1]

	# Setup P1 board EN
	engine_en._board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(1, 5), 1))
	var gm_en := TileInstance.new(&"general_market", 1, Vector2i(1, 4), 0)
	gm_en.purchase_allowance = 1
	gm_en.merchant_offers = [&"house", &"bank", &"trading_post"]
	engine_en._board.place_tile(gm_en)

	var mm_disc_en := TileInstance.new(&"materials_merchant", 1, Vector2i(3, 5), 0)
	mm_disc_en.purchase_allowance = 1
	mm_disc_en.merchant_offers = [&"straight_road", &"road_curve", &"road_end"]
	engine_en._board.place_tile(mm_disc_en)

	p1_en.gold = 2
	screen_en._queue_refresh()
	await _wait(3)

	# EN 1. Connected merchant inspection
	board_en.inspect_cell(Vector2i(1, 4))
	await _wait(2)
	_save_screenshot("en_01_connected_merchant_inspection_en.png")

	# EN 2. Commercial modal offers
	screen_en._construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _wait(2)
	_save_screenshot("en_02_commercial_modal_offers_en.png")

	screen_en._merchant_modal.get_node("%CloseButton").emit_signal(&"pressed")
	await _wait(2)

	# EN 3. Full-reserve replacement
	p1_en.gold = 10
	p1_en.reserve = [&"house", &"straight_road", &"road_curve", &"road_end", &"bank", &"trading_post"]
	screen_en._queue_refresh()
	await _wait(2)

	screen_en._construction.get_node("%SelectedTileInfo").get_node("%ConsultOffersButton").emit_signal(&"pressed")
	await _wait(2)
	var purchase_btn_en: Button = screen_en._merchant_modal.get_node("%Offers").get_child(0).get_child(0).get_child(-1)
	purchase_btn_en.emit_signal(&"pressed")
	await _wait(2)
	_save_screenshot("en_03_full_reserve_replacement_en.png")

	# Cancel out of replacement
	screen_en._merchant_modal.get_node("%CancelReplacement").emit_signal(&"pressed")
	await _wait(1)
	screen_en._merchant_modal.get_node("%CloseButton").emit_signal(&"pressed")
	await _wait(2)

	# EN 4. Disconnected merchant inspection
	board_en.inspect_cell(Vector2i(3, 5))
	await _wait(2)
	_save_screenshot("en_05_disconnected_merchant_inspection_en.png")

	screen_en.free()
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
