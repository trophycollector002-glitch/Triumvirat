extends "res://tests/test_case.gd"

const _BOARD_SCENE := preload("res://src/scenes/match/board_viewport.tscn")
const _REVIEW_SCENE := preload("res://src/scenes/review/board_review.tscn")

var _tree: SceneTree
var _host: BoardViewport
var _board: BoardView
var _camera: CameraController
var _match: MatchController


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_host = _BOARD_SCENE.instantiate() as BoardViewport
	_host.size = Vector2(640, 480)
	_tree.root.add_child(_host)
	_board = _host.get_board_view()
	_camera = _host.get_node("Viewport/Camera") as CameraController
	_match = MatchController.new()
	_host.bind_match(_match)


func after_each() -> void:
	_host.free()


func test_review_instantiates_board_and_fixed_controls() -> void:
	var review := _REVIEW_SCENE.instantiate()
	_tree.root.add_child(review)
	await _tree.process_frame
	var viewport := review.get_node("%BoardViewport") as BoardViewport
	assert_eq(viewport.get_board_view().get_board_pixel_size(), Vector2i(1536, 1536))
	assert_eq(viewport.get_board_view().texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_true(viewport.clip_contents)
	assert_eq(viewport.get_node("Viewport").size, Vector2i(viewport.size))
	assert_eq(review.get_node("%Status").get_viewport(), _tree.root)
	assert_eq(review.get_node("%EndTurn").get_viewport(), _tree.root)
	assert_true(review.get_node("%Status").text.contains("J1 0 or"))
	assert_true(review.get_node("%Status").text.contains("J2 0 or"))
	review.free()


func test_initial_tile_and_ownership_observations_refresh_after_restart() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	await _tree.process_frame
	var first_house: TileInstance = _match.get_tile(Vector2i(0, 5))
	var generation := _match.get_match_generation()
	assert_eq(_board._match_generation, generation)
	assert_eq(first_house.owner_id, 1)
	assert_eq(_match.get_tile(Vector2i(11, 5)).owner_id, 2)
	assert_eq(_match.get_player(1).color, Color("#2E68B2"))
	assert_eq(_match.get_player(2).color, Color("#B22E2E"))
	assert_eq(_board._get_texture(&"house").get_size(), Vector2(128, 128))
	assert_eq(_camera.position, Vector2(0, 464))

	_camera.scroll_at(Vector2(639, 479), 0.5)
	var before_restart: Vector2 = _camera.position
	assert_ne(before_restart, Vector2(0, 464))
	_ensure_turn_action_ready()
	assert_true(_match.try_place_tile(1, _match.get_turn_id(), Vector2i(1, 5), &"house", _match.get_reserve_revision(1)))
	assert_true(_board._refresh_pending)
	await _tree.process_frame
	assert_false(_board._refresh_pending)
	assert_eq(_match.get_tile(Vector2i(1, 5)).owner_id, 1)
	assert_eq(_match.get_match_generation(), generation)
	assert_eq(_camera.position, before_restart)
	assert_true(_match.restart_match())
	await _tree.process_frame
	assert_eq(_match.get_match_generation(), generation + 1)
	assert_eq(_board._match_generation, generation + 1)
	assert_eq(_match.get_player_tiles(1).size(), 1)
	assert_eq(_match.get_player_tiles(2).size(), 1)
	assert_null(_match.get_tile(Vector2i(1, 5)))
	assert_eq(_camera.position, Vector2(0, 464))


func test_camera_clamps_normalizes_and_recalculates_bounds() -> void:
	_camera.set_navigation_bounds(Vector2(1000, 900), Vector2(500, 300))
	_camera.reset_to_player_one(Vector2(64, 150))
	assert_eq(_camera.position, Vector2.ZERO)
	_camera.scroll_at(Vector2(499, 299), 0.5)
	assert_eq(_camera.position, Vector2(212, 212))
	_camera.scroll_at(Vector2(499, 299), 5.0)
	assert_eq(_camera.position, Vector2(500, 600))
	_camera.scroll_at(Vector2(-1, 0), 5.0)
	assert_eq(_camera.position, Vector2(500, 600))
	_camera.scroll_at(Vector2(0, 0), 5.0)
	assert_eq(_camera.position, Vector2.ZERO)
	_camera.set_navigation_bounds(Vector2(400, 900), Vector2(500, 300))
	assert_eq(_camera.position, Vector2(-50, 0))
	_camera.scroll_at(Vector2(499, 299), 0.5)
	assert_eq(_camera.position, Vector2(-50, 300))
	_camera.set_navigation_bounds(Vector2(400, 200), Vector2(640, 480))
	assert_eq(_camera.position, Vector2(-120, -140))
	_camera.scroll_at(Vector2(639, 479), 1.0)
	assert_eq(_camera.position, Vector2(-120, -140))


func test_configured_layout_and_deferred_refresh_read_latest_turn() -> void:
	var config := MatchConfig.new()
	config.board_width = 4
	config.board_height = 3
	assert_true(_match.initialize_match(config))
	await _tree.process_frame
	assert_eq(_board.get_board_pixel_size(), Vector2i(512, 384))
	assert_eq(_camera.position, Vector2(-64, -48))
	assert_eq(_board.pick_cell(Vector2(64, 48)), Vector2i.ZERO)
	assert_eq(_board.pick_cell(Vector2(63, 48)), BoardView.NO_CELL)
	_ensure_turn_action_ready()
	assert_true(_board.select_building(&"house"))
	assert_true(_match.end_turn(_match.get_turn_id()))
	_ensure_turn_action_ready()
	assert_true(_match.end_turn(_match.get_turn_id()))
	assert_eq(_match.get_active_player_id(), 1)
	assert_false(_board.is_constructing())
	await _tree.process_frame
	assert_eq(_board._selected_id, &"")
	_ensure_turn_action_ready()
	assert_true(_board.select_building(&"house"))
	assert_eq(_board._eligible.size(), 3)


func test_camera_keeps_player_one_centered_during_initial_layout_changes() -> void:
	_camera.set_navigation_bounds(Vector2(1536, 1536), Vector2(1920, 1600))
	_camera.reset_to_player_one(Vector2(64, 704))
	assert_eq(_camera.position, Vector2(-192, -32))
	_camera.set_navigation_bounds(Vector2(1536, 1536), Vector2(1540, 1000))
	assert_eq(_camera.position, Vector2(-2, 204))
	_camera.scroll_at(Vector2(700, 999), 0.1)
	assert_eq(_camera.position, Vector2(-2, 264))
	_camera.set_navigation_bounds(Vector2(1536, 1536), Vector2(1540, 950))
	assert_eq(_camera.position, Vector2(-2, 264))


func test_picking_uses_canvas_transform_and_half_open_cell_boundaries() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	await _tree.process_frame
	_camera.scroll_at(Vector2.ZERO, 5.0)
	assert_eq(_board.pick_cell(Vector2.ZERO), Vector2i.ZERO)
	assert_eq(_board.pick_cell(Vector2(127.99, 0)), Vector2i.ZERO)
	assert_eq(_board.pick_cell(Vector2(128, 128)), Vector2i.ONE)
	assert_eq(_board.pick_cell(Vector2(640, 32)), BoardView.NO_CELL)
	_camera.scroll_at(Vector2(639, 479), 5.0)
	assert_eq(_board.pick_cell(Vector2(639.99, 479.99)), Vector2i(11, 11))
	assert_eq(_board.pick_cell(Vector2(640, 480)), BoardView.NO_CELL)

	_host.size = Vector2(1800, 1800)
	await _tree.process_frame
	assert_eq(_board.pick_cell(Vector2(131, 132)), BoardView.NO_CELL)
	assert_eq(_board.pick_cell(Vector2(132, 132)), Vector2i.ZERO)
	assert_eq(_board.pick_cell(Vector2(1667.99, 1667.99)), Vector2i(11, 11))
	assert_eq(_board.pick_cell(Vector2(1668, 1668)), BoardView.NO_CELL)


func test_preview_and_placement_share_engine_eligibility() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	await _tree.process_frame
	assert_false(_board.select_building(&"unknown"))
	assert_false(_board.confirm_placement(_point_for_cell(Vector2i(1, 5))))
	_ensure_turn_action_ready()
	assert_true(_board.select_building(&"house"))
	var eligible_count: int = 0
	var size: Vector2i = _match.get_board_size()
	for y: int in range(size.y):
		for x: int in range(size.x):
			var cell := Vector2i(x, y)
			var eligible: bool = _match.can_place_tile(1, _match.get_turn_id(), cell, &"house")
			if eligible:
				eligible_count += 1
			assert_eq(_board._eligible.has(cell), eligible, str(cell))
	assert_eq(eligible_count, 3)
	var results: Array[Array] = []
	_board.placement_result.connect(func(cell: Vector2i, accepted: bool) -> void:
		results.append([cell, accepted])
	)
	var diagonal: Vector2 = _point_for_cell(Vector2i(1, 4))
	_board.update_preview(diagonal)
	assert_eq(_board._preview_cell, Vector2i(1, 4))
	assert_false(_board.confirm_placement(diagonal))
	assert_true(_board.is_constructing())
	assert_eq(_match.get_player_tiles(1).size(), 1)
	assert_false(_board.confirm_placement(Vector2(-1, 24)))
	var valid: Vector2 = _point_for_cell(Vector2i(1, 5))
	_board.update_preview(valid)
	assert_eq(_board._preview_cell, Vector2i(1, 5))
	assert_true(_board.confirm_placement(valid))
	assert_eq(results, [[Vector2i(1, 4), false], [Vector2i(1, 5), true]])
	assert_eq(_match.get_tile(Vector2i(1, 5)).owner_id, 1)
	assert_false(_board.is_constructing())
	assert_eq(_board._preview_cell, BoardView.NO_CELL)
	assert_false(_board.can_select_building(&"house"))


func test_selection_clears_on_cancel_turn_restart_and_victory() -> void:
	var config := MatchConfig.new()
	config.victory_gold_threshold = 2
	assert_true(_match.initialize_match(config))
	await _tree.process_frame
	_ensure_turn_action_ready()
	assert_true(_board.select_building(&"house"))
	_board.cancel_construction()
	assert_false(_board.is_constructing())
	assert_true(_board.select_building(&"house"))

	assert_true(_match.restart_match())
	assert_false(_board.is_constructing())
	await _tree.process_frame
	assert_eq(_board._selected_id, &"")
	_ensure_turn_action_ready()
	assert_true(_board.select_building(&"house"))
	assert_true(_match.end_turn(_match.get_turn_id())) # P1 ends turn 1 -> P1 gold = 1
	assert_false(_board.confirm_placement(_point_for_cell(Vector2i(1, 5))))
	await _tree.process_frame
	assert_eq(_board._selected_id, &"")
	_ensure_turn_action_ready()
	assert_true(_board.select_building(&"house"))
	assert_true(_match.end_turn(_match.get_turn_id())) # P2 ends turn 2 -> P2 gold = 1
	await _tree.process_frame
	assert_eq(_board._selected_id, &"")
	_ensure_turn_action_ready()
	assert_true(_board.select_building(&"house"))
	assert_true(_match.end_turn(_match.get_turn_id())) # P1 ends turn 3 -> P1 gold = 2 >= 2 -> Victory!
	await _tree.process_frame
	assert_eq(_match.get_state(), MatchController.State.MATCH_OVER)
	assert_false(_board.is_constructing())
	assert_false(_board.can_select_building(&"house"))
	assert_false(_board.confirm_placement(_point_for_cell(Vector2i(1, 5))))
	assert_eq(_match.get_player_tiles(1).size(), 1)


func _point_for_cell(cell: Vector2i) -> Vector2:
	var center := (Vector2(cell) + Vector2(0.5, 0.5)) * BoardView.CELL_SIZE
	return _board.get_global_transform_with_canvas() * center


func test_mismatch_segments_follow_hover_and_clear_on_context_changes() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	await _tree.process_frame
	var cell := Vector2i(1, 5)
	var origin := Vector2(cell * BoardView.CELL_SIZE)
	var pointer: Vector2 = _point_for_cell(cell)
	_ensure_turn_action_ready()
	assert_true(_board.select_building(&"straight_road"))
	_board.update_preview(pointer)
	assert_false(_board._preview_diagnostics.is_valid)
	assert_eq(_board._get_mismatch_segments(), [Rect2(origin, Vector2(4, 128))])
	assert_false(_board.confirm_placement(pointer))
	assert_true(_board.select_building(&"road_curve"))
	assert_eq(_board._preview_cell, cell)
	assert_true(_board._preview_diagnostics.is_valid)
	assert_true(_board._get_mismatch_segments().is_empty())

	# Stage several neighboring placements to isolate all four screen directions.
	assert_true(_match._board.place_tile(TileInstance.new(&"house", 2, Vector2i(2, 5))))
	assert_true(_board.select_building(&"straight_road"))
	assert_eq(_board._get_mismatch_segments(), [
		Rect2(origin + Vector2(124, 0), Vector2(4, 128)), Rect2(origin, Vector2(4, 128)),
	])
	assert_true(_match._board.place_tile(TileInstance.new(&"road_curve", 1, Vector2i(1, 4))))
	assert_true(_match._board.place_tile(TileInstance.new(&"house", 1, Vector2i(1, 6))))
	assert_true(_board.select_building(&"road_curve"))
	assert_eq(_board._get_mismatch_segments(), [
		Rect2(origin, Vector2(128, 4)),
		Rect2(origin + Vector2(124, 0), Vector2(4, 128)),
		Rect2(origin + Vector2(0, 124), Vector2(128, 4)),
	])
	_camera.scroll_at(Vector2(639, 240), 128.0 / 600.0)
	_board.update_preview(pointer)
	assert_eq(_board._preview_cell, Vector2i(2, 5))
	assert_true(_board._get_mismatch_segments().is_empty())
	_board.update_preview(Vector2(-1, -1))
	assert_eq(_board._preview_cell, BoardView.NO_CELL)
	assert_null(_board._preview_diagnostics)

	pointer = _point_for_cell(cell)
	_board.update_preview(pointer)
	assert_false(_board._get_mismatch_segments().is_empty())
	_board.cancel_construction()
	assert_true(_board._get_mismatch_segments().is_empty())
	assert_true(_board.select_building(&"road_curve"))
	_board.update_preview(pointer)
	assert_true(_match.end_turn(_match.get_turn_id()))
	assert_true(_board._get_mismatch_segments().is_empty())
	await _tree.process_frame
	assert_eq(_board._preview_cell, BoardView.NO_CELL)


func test_territory_only_rejection_has_no_mismatch_segments() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	await _tree.process_frame
	_ensure_turn_action_ready()
	assert_true(_board.select_building(&"straight_road"))
	_board.update_preview(_point_for_cell(Vector2i(3, 5)))
	assert_false(_board._preview_diagnostics.is_valid)
	assert_false(_board._preview_diagnostics.has_friendly_neighbor)
	assert_true(_board._get_mismatch_segments().is_empty())


func _ensure_turn_action_ready() -> void:
	if _match != null and _match.get_state() == MatchController.State.PLAYER_TURN \
			and _match.get_turn_phase() == MatchController.TurnPhase.ACQUISITION:
		var pid: int = _match.get_active_player_id()
		var tid: int = _match.get_turn_id()
		_match.resolve_acquisition_skip(pid, tid)
		for def_id: StringName in [&"house", &"straight_road", &"road_curve", &"road_end"]:
			_match._players[pid].add_to_reserve(def_id, 6)
