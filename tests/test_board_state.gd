extends "res://tests/test_case.gd"


func test_bounds_and_safe_insertion() -> void:
	var board := BoardState.new(Vector2i(3, 2))
	var origin := TileInstance.new(&"house", 1, Vector2i.ZERO)
	assert_eq(board.get_size(), Vector2i(3, 2))
	assert_null(board.get_tile(Vector2i.ZERO))
	assert_false(board.place_tile(null))
	assert_true(board.place_tile(origin))
	assert_true(board.is_cell_occupied(Vector2i.ZERO))
	assert_false(board.place_tile(TileInstance.new(&"house", 2, Vector2i.ZERO)))
	assert_eq(board.get_tile(Vector2i.ZERO), origin)
	assert_true(board.place_tile(TileInstance.new(&"house", 2, Vector2i(2, 1))))
	for outside: Vector2i in [Vector2i(-1, 0), Vector2i(3, 0), Vector2i(0, -1), Vector2i(0, 2)]:
		assert_false(board.is_within_bounds(outside), str(outside))
		assert_false(board.place_tile(TileInstance.new(&"house", 1, outside)), str(outside))
		assert_null(board.get_tile(outside), str(outside))
	assert_eq(board.get_player_tiles(1), [origin])
	assert_eq(board.get_player_tiles(2).size(), 1)
	assert_true(board.get_player_tiles(3).is_empty())


func test_neighbors_are_orthogonal_and_clipped() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	assert_eq(board.get_orthogonal_neighbors(Vector2i(1, 1)),
		[Vector2i(2, 1), Vector2i(0, 1), Vector2i(1, 2), Vector2i(1, 0)])
	assert_eq(board.get_orthogonal_neighbors(Vector2i.ZERO), [Vector2i(1, 0), Vector2i(0, 1)])
	assert_eq(board.get_orthogonal_neighbors(Vector2i(2, 1)),
		[Vector2i(1, 1), Vector2i(2, 2), Vector2i(2, 0)])
	assert_true(board.get_orthogonal_neighbors(Vector2i(-1, 0)).is_empty())
