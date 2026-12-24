extends "res://tests/test_case.gd"

## Comprehensive regression suite for I07-P03 Territorial Presentation (D153).

const _BOARD_SCENE := preload("res://src/scenes/match/board_viewport.tscn")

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
	if _host != null and is_instance_valid(_host):
		_host.free()
		_host = null


func _settle() -> void:
	await _tree.process_frame


func _ensure_action_phase() -> void:
	if _match.get_turn_phase() == MatchController.TurnPhase.DRAW:
		_match.resolve_draw_skip(_match.get_active_player_id(), _match.get_turn_id())


# =============================================================================
# 1. Continuous Ownership Boundaries (Section 4, 13)
# =============================================================================

func test_single_occupied_cell_has_four_external_edges() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	await _settle()

	# Starting board: P1 has 1 house at (0, 5), P2 has 1 house at (11, 5)
	var p1_segs: Array[Dictionary] = _board.get_ownership_boundary_segments(1)
	assert_eq(p1_segs.size(), 4, "A single isolated tile must have exactly 4 external boundary segments")

	var edges: Array[String] = []
	for seg: Dictionary in p1_segs:
		assert_eq(seg.cell, Vector2i(0, 5))
		assert_eq(seg.player_id, 1)
		edges.append(seg.edge)
	edges.sort()
	assert_eq(edges, ["E", "N", "S", "W"])

	var p2_segs: Array[Dictionary] = _board.get_ownership_boundary_segments(2)
	assert_eq(p2_segs.size(), 4)


func test_adjacent_same_owner_cells_have_no_shared_internal_edge() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	_ensure_action_phase()

	# Place second tile for P1 at (1, 5), adjacent to (0, 5)
	var tid: int = _match.get_turn_id()
	_match._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	assert_true(_match.try_place_from_reserve(1, tid, Vector2i(1, 5), 0, _match.get_reserve_revision(1)))
	await _settle()

	var p1_segs: Array[Dictionary] = _board.get_ownership_boundary_segments(1)
	# 2 adjacent cells: 2 * 4 - 2 (shared edge omitted on both sides) = 6 external segments
	assert_eq(p1_segs.size(), 6, "Two orthogonally adjacent tiles must have 6 external edges and 0 internal edges")

	# Ensure no segment exists along the shared internal seam between (0, 5) and (1, 5)
	for seg: Dictionary in p1_segs:
		if seg.cell == Vector2i(0, 5):
			assert_ne(seg.edge, "E", "Internal East edge of (0, 5) must not be rendered")
		elif seg.cell == Vector2i(1, 5):
			assert_ne(seg.edge, "W", "Internal West edge of (1, 5) must not be rendered")


func test_irregular_and_concave_territory_corners_meet_cleanly() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	_ensure_action_phase()

	# Construct an L-shape territory for P1: (0, 5), (1, 5), and (1, 4)
	var tid: int = _match.get_turn_id()
	_match._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	_match._players[1].add_to_reserve(TileCatalog.HOUSE_ID, 6)
	_match._players[1].placement_allowance = 2

	assert_true(_match.try_place_from_reserve(1, tid, Vector2i(1, 5), 0, _match.get_reserve_revision(1)))
	assert_true(_match.try_place_from_reserve(1, tid, Vector2i(1, 4), 0, _match.get_reserve_revision(1)))
	await _settle()

	var p1_segs: Array[Dictionary] = _board.get_ownership_boundary_segments(1)
	# An L-shape of 3 cells has exactly 8 external perimeter segments
	assert_eq(p1_segs.size(), 8, "An L-shaped territory of 3 cells must have 8 boundary segments")

	var west_edge_1_4: Dictionary = {}
	var north_edge_0_5: Dictionary = {}
	for seg: Dictionary in p1_segs:
		if seg.cell == Vector2i(1, 4) and seg.edge == "W":
			west_edge_1_4 = seg
		elif seg.cell == Vector2i(0, 5) and seg.edge == "N":
			north_edge_0_5 = seg

	assert_true(not west_edge_1_4.is_empty())
	assert_true(not north_edge_0_5.is_empty())
	assert_eq(west_edge_1_4.end, north_edge_0_5.end, "Concave inner corner segments must meet at identical coordinates")


func test_diagonal_only_contact_does_not_merge_territories() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	# Place P1 tile diagonally at (1, 4) without (1, 5)
	_match._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4)))
	await _settle()

	var p1_segs: Array[Dictionary] = _board.get_ownership_boundary_segments(1)
	# Two diagonally adjacent tiles share 0 orthogonal edges -> 4 + 4 = 8 segments
	assert_eq(p1_segs.size(), 8, "Diagonal-only contact must preserve two separate 4-edge boundaries")


func test_shared_borders_between_opposing_players_preserve_both_sides() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	# Place P2 tile at (1, 5), directly touching P1's tile at (0, 5)
	_match._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(1, 5)))
	await _settle()

	var p1_segs: Array[Dictionary] = _board.get_ownership_boundary_segments(1)
	var p2_segs: Array[Dictionary] = _board.get_ownership_boundary_segments(2)

	# P1 at (0, 5) must have an East boundary
	var p1_east: Dictionary = {}
	for seg: Dictionary in p1_segs:
		if seg.cell == Vector2i(0, 5) and seg.edge == "E":
			p1_east = seg
			break
	assert_true(not p1_east.is_empty(), "P1 must have an East boundary segment against P2")

	# P2 at (1, 5) must have a West boundary
	var p2_west: Dictionary = {}
	for seg: Dictionary in p2_segs:
		if seg.cell == Vector2i(1, 5) and seg.edge == "W":
			p2_west = seg
			break
	assert_true(not p2_west.is_empty(), "P2 must have a West boundary segment against P1")

	# Inward offset guarantee (Section 5):
	# P1's boundary is inset inside cell (0, 5): x = 128 - INSET
	# P2's boundary is inset inside cell (1, 5): x = 128 + INSET
	# Neither overwrites the other!
	assert_true(p1_east.start.x < 128.0, "P1 boundary must be inside P1's cell (left of seam)")
	assert_true(p2_west.start.x > 128.0, "P2 boundary must be inside P2's cell (right of seam)")


func test_permanent_player_number_squares_are_removed() -> void:
	assert_false(_board.has_permanent_player_markers(), "Permanent player-number square badges must be removed")


# =============================================================================
# 2. Provincial Boundaries in Campaign View (Section 7, 13)
# =============================================================================

func test_province_boundaries_render_shared_edges_without_internal_duplicates() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	await _settle()

	var segments: Array[Dictionary] = _board.get_province_boundary_segments()
	assert_true(segments.size() > 0, "Province boundary segments must be generated for the reference map")

	var pmap: ProvinceMap = _match.get_province_map()
	for seg: Dictionary in segments:
		var prov_a: ProvinceDefinition = pmap.get_province_at(seg.cell_a)
		var prov_b: ProvinceDefinition = pmap.get_province_at(seg.cell_b)
		assert_ne(prov_a.id, prov_b.id, "No province boundary must be rendered between cells of the same province")


func test_province_boundaries_omitted_when_provinces_disabled() -> void:
	var custom_cfg := MatchConfig.new()
	custom_cfg.enable_provinces = false
	assert_true(_match.initialize_match(custom_cfg))
	await _settle()

	var segments: Array[Dictionary] = _board.get_province_boundary_segments()
	assert_eq(segments.size(), 0, "No province boundaries must be generated when provinces are disabled")


# =============================================================================
# 3. Province Controller Tinting (Section 8, 13)
# =============================================================================

func test_neutral_province_tint_is_fully_transparent() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	await _settle()

	# At match start, west_haven is neutral (1/5 cells)
	var tint: Color = _board.get_province_tint_for_cell(Vector2i(0, 5))
	assert_eq(tint.a, 0.0, "Neutral province must have zero alpha tint")


func test_controlled_province_applies_controller_tint() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	_ensure_action_phase()

	# Fill 3 cells of west_haven for P1 -> achieves majority (CONTROLLED_INACTIVE)
	_match._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 5)))
	_match._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4)))
	_match._province_states = ProvinceService.evaluate_province_states(_match._board, _match.get_province_map())
	await _settle()

	var p1_color: Color = _match.get_player(1).color
	var tint: Color = _board.get_province_tint_for_cell(Vector2i(0, 5))
	assert_true(tint.a > 0.0, "Controlled province must have positive alpha tint")
	assert_eq(Color(tint.r, tint.g, tint.b), Color(p1_color.r, p1_color.g, p1_color.b))


func test_mixed_ownership_inside_controlled_province_preserves_opponent_boundary() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	_ensure_action_phase()

	# (0, 5) is already P1's starting house.
	# Fill remaining 4 cells of west_haven: 2 more P1 tiles, 2 P2 tiles
	assert_true(_match._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 5))))
	assert_true(_match._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 4))))
	assert_true(_match._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(2, 4))))
	assert_true(_match._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 2, Vector2i(3, 4))))
	_match._province_states = ProvinceService.evaluate_province_states(_match._board, _match.get_province_map())
	await _settle()

	# P2's tile inside west_haven receives P1's province controller tint
	var p2_tile_cell := Vector2i(2, 4)
	var cell_tint: Color = _board.get_province_tint_for_cell(p2_tile_cell, true)
	var p1_color: Color = _match.get_player(1).color
	assert_eq(Color(cell_tint.r, cell_tint.g, cell_tint.b), Color(p1_color.r, p1_color.g, p1_color.b), "Province tint reflects controller")

	# BUT P2's tile retains its own Red ownership boundary
	var p2_segs: Array[Dictionary] = _board.get_ownership_boundary_segments(2)
	var has_p2_border_on_cell: bool = false
	for seg: Dictionary in p2_segs:
		if seg.cell == p2_tile_cell:
			has_p2_border_on_cell = true
			break
	assert_true(has_p2_border_on_cell, "Opponent's building inside controller province must retain opponent's ownership boundary")


func test_restart_resets_ownership_and_province_presentation() -> void:
	assert_true(_match.initialize_match(MatchConfig.new()))
	_ensure_action_phase()

	_match._board.place_tile(TileInstance.new(TileCatalog.HOUSE_ID, 1, Vector2i(1, 5)))
	await _settle()
	assert_eq(_board.get_ownership_boundary_segments(1).size(), 6)

	assert_true(_match.restart_match())
	await _settle()

	# Restored to clean starting state: exactly 1 house for P1 (4 boundary edges)
	assert_eq(_board.get_ownership_boundary_segments(1).size(), 4)
	assert_eq(_board.get_province_tint_for_cell(Vector2i(0, 5)).a, 0.0)
