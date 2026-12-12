extends "res://tests/test_case.gd"


func test_house_catalog_resolves_only_the_playable_definition() -> void:
	var catalog := TileCatalog.new()
	var house: TileDefinition = catalog.get_definition(&"house")
	assert_not_null(house)
	assert_eq(house.id, &"house")
	assert_eq(house.display_name, "Maison")
	assert_eq(house.texture_path, "res://assets/tiles/house.png")
	assert_eq(house.base_gold_production, 1)
	assert_eq(house.placement_cost, 0)
	assert_null(catalog.get_definition(&""))
	assert_null(catalog.get_definition(&"ground"))


func test_production_uses_catalog_values_and_filters_by_owner() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	var catalog := TileCatalog.new()
	assert_eq(ProductionService.calculate_turn_production(board, 1, catalog), 0)
	assert_true(board.place_tile(TileInstance.new(&"house", 1, Vector2i(0, 0))))
	assert_true(board.place_tile(TileInstance.new(&"house", 2, Vector2i(2, 0))))
	assert_eq(ProductionService.calculate_turn_production(board, 1, catalog), 1)
	assert_true(board.place_tile(TileInstance.new(&"house", 1, Vector2i(1, 0))))
	assert_eq(ProductionService.calculate_turn_production(board, 1, catalog), 2)
	assert_eq(ProductionService.calculate_turn_production(board, 2, catalog), 1)
	catalog.get_definition(&"house").base_gold_production = 4
	assert_eq(ProductionService.calculate_turn_production(board, 1, catalog), 8)
	assert_eq(ProductionService.calculate_turn_production(board, 1, catalog), 8)
	assert_eq(TileCatalog.new().get_definition(&"house").base_gold_production, 1)
