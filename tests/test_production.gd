extends "res://tests/test_case.gd"


func test_four_tile_catalog_definitions_and_edges() -> void:
	var catalog := TileCatalog.new()
	var definitions: Array[TileDefinition] = catalog.get_all_definitions()
	assert_eq(definitions.size(), 4, "Catalog must contain exactly 4 registered definitions")
	assert_eq(definitions[0].id, &"house")
	assert_eq(definitions[1].id, &"straight_road")
	assert_eq(definitions[2].id, &"road_curve")
	assert_eq(definitions[3].id, &"road_end")

	var house: TileDefinition = catalog.get_definition(&"house")
	assert_not_null(house)
	assert_eq(house.id, &"house")
	assert_eq(house.display_name, "Maison")
	assert_eq(house.texture_path, "res://assets/tiles/house.png")
	assert_eq(house.base_gold_production, 1)
	assert_eq(house.placement_cost, 0)
	assert_eq(house.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(house.edge_east, TileDefinition.EDGE_GRASS)
	assert_eq(house.edge_south, TileDefinition.EDGE_GRASS)
	assert_eq(house.edge_west, TileDefinition.EDGE_GRASS)
	assert_true(house.is_valid_definition())

	var straight: TileDefinition = catalog.get_definition(&"straight_road")
	assert_not_null(straight)
	assert_eq(straight.id, &"straight_road")
	assert_eq(straight.display_name, "Route droite")
	assert_eq(straight.texture_path, "res://assets/tiles/straight_road.png")
	assert_eq(straight.base_gold_production, 0)
	assert_eq(straight.placement_cost, 0)
	assert_eq(straight.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(straight.edge_east, TileDefinition.EDGE_ROAD)
	assert_eq(straight.edge_south, TileDefinition.EDGE_GRASS)
	assert_eq(straight.edge_west, TileDefinition.EDGE_ROAD)
	assert_true(straight.is_valid_definition())

	var curve: TileDefinition = catalog.get_definition(&"road_curve")
	assert_not_null(curve)
	assert_eq(curve.id, &"road_curve")
	assert_eq(curve.display_name, "Virage")
	assert_eq(curve.texture_path, "res://assets/tiles/road_curve.png")
	assert_eq(curve.base_gold_production, 0)
	assert_eq(curve.placement_cost, 0)
	assert_eq(curve.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(curve.edge_east, TileDefinition.EDGE_ROAD)
	assert_eq(curve.edge_south, TileDefinition.EDGE_ROAD)
	assert_eq(curve.edge_west, TileDefinition.EDGE_GRASS)
	assert_true(curve.is_valid_definition())

	var end_tile: TileDefinition = catalog.get_definition(&"road_end")
	assert_not_null(end_tile)
	assert_eq(end_tile.id, &"road_end")
	assert_eq(end_tile.display_name, "Bout de route")
	assert_eq(end_tile.texture_path, "res://assets/tiles/road_end.png")
	assert_eq(end_tile.base_gold_production, 0)
	assert_eq(end_tile.placement_cost, 0)
	assert_eq(end_tile.edge_north, TileDefinition.EDGE_GRASS)
	assert_eq(end_tile.edge_east, TileDefinition.EDGE_GRASS)
	assert_eq(end_tile.edge_south, TileDefinition.EDGE_GRASS)
	assert_eq(end_tile.edge_west, TileDefinition.EDGE_ROAD)
	assert_true(end_tile.is_valid_definition())

	assert_null(catalog.get_definition(&""))
	assert_null(catalog.get_definition(&"unknown"))
	assert_false(catalog.has_definition(&"unknown"))
	assert_true(catalog.has_definition(&"house"))
	assert_true(catalog.has_definition(&"straight_road"))
	assert_true(catalog.has_definition(&"road_curve"))
	assert_true(catalog.has_definition(&"road_end"))


func test_tile_definition_validation_and_accessors() -> void:
	var def := TileDefinition.new()
	assert_false(def.is_valid_definition(), "Empty definition must be invalid")
	def.id = &"custom"
	def.display_name = "Custom"
	def.texture_path = "res://custom.png"
	def.edge_north = TileDefinition.EDGE_GRASS
	def.edge_east = TileDefinition.EDGE_ROAD
	def.edge_south = TileDefinition.EDGE_GRASS
	def.edge_west = TileDefinition.EDGE_ROAD
	assert_true(def.is_valid_definition())

	assert_eq(def.get_edge(TileDefinition.Direction.NORTH), TileDefinition.EDGE_GRASS)
	assert_eq(def.get_edge(TileDefinition.Direction.EAST), TileDefinition.EDGE_ROAD)
	assert_eq(def.get_edge(TileDefinition.Direction.SOUTH), TileDefinition.EDGE_GRASS)
	assert_eq(def.get_edge(TileDefinition.Direction.WEST), TileDefinition.EDGE_ROAD)
	assert_eq(def.get_edge(-1), &"", "Invalid direction must return empty StringName")
	assert_eq(def.get_edge(99), &"", "Invalid direction must return empty StringName")

	def.edge_north = &"unsupported_edge"
	assert_false(def.is_valid_definition(), "Unsupported edge identifier must be rejected")
	assert_false(TileDefinition.is_valid_edge(&"unsupported_edge"))
	assert_true(TileDefinition.is_valid_edge(TileDefinition.EDGE_GRASS))
	assert_true(TileDefinition.is_valid_edge(TileDefinition.EDGE_ROAD))


func test_catalog_isolation_and_presentation_snapshot_protection() -> void:
	var catalog_1 := TileCatalog.new()
	var catalog_2 := TileCatalog.new()

	catalog_1.get_definition(&"house").base_gold_production = 99
	assert_eq(catalog_1.get_definition(&"house").base_gold_production, 99)
	assert_eq(catalog_2.get_definition(&"house").base_gold_production, 1, "Catalog instances must be isolated")

	var match_engine := MatchController.new()
	assert_true(match_engine.initialize_match(MatchConfig.new()))
	var snapshot: TileDefinition = match_engine.get_tile_definition(&"house")
	assert_not_null(snapshot)
	snapshot.base_gold_production = 77
	assert_eq(match_engine.get_tile_definition(&"house").base_gold_production, 1,
		"Mutating detached presentation snapshot must not alter authoritative catalog")

	var all_snapshots: Array[TileDefinition] = match_engine.get_all_tile_definitions()
	assert_eq(all_snapshots.size(), 4)
	all_snapshots[0].display_name = "Corrupted"
	assert_eq(match_engine.get_tile_definition(&"house").display_name, "Maison")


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


func test_mixed_house_and_road_territory_production() -> void:
	var board := BoardState.new(Vector2i(4, 1))
	var catalog := TileCatalog.new()
	assert_true(board.place_tile(TileInstance.new(&"house", 1, Vector2i(0, 0))))
	assert_true(board.place_tile(TileInstance.new(&"straight_road", 1, Vector2i(1, 0))))
	assert_true(board.place_tile(TileInstance.new(&"road_curve", 1, Vector2i(2, 0))))
	assert_true(board.place_tile(TileInstance.new(&"house", 1, Vector2i(3, 0))))
	# 2 houses (1 gold each) + 2 roads (0 gold each) = 2 gold
	assert_eq(ProductionService.calculate_turn_production(board, 1, catalog), 2,
		"Roads must produce 0 gold; only Houses produce 1 gold each")


func test_tile_textures_exist_and_have_exact_dimensions() -> void:
	assert_true(ResourceLoader.exists("res://assets/tiles/ground.png"), "Ground texture must exist")
	assert_true(ResourceLoader.exists("res://assets/tiles/house.png"), "House texture must exist")
	var ground_tex: Texture2D = load("res://assets/tiles/ground.png")
	var house_tex: Texture2D = load("res://assets/tiles/house.png")
	assert_not_null(ground_tex, "Ground texture must load")
	assert_not_null(house_tex, "House texture must load")
	assert_eq(ground_tex.get_width(), 128, "Ground texture width must be 128")
	assert_eq(ground_tex.get_height(), 128, "Ground texture height must be 128")
	assert_eq(house_tex.get_width(), 128, "House texture width must be 128")
	assert_eq(house_tex.get_height(), 128, "House texture height must be 128")


func test_road_textures_load_and_match_cardinal_contacts() -> void:
	var catalog := TileCatalog.new()
	var ground_texture: Texture2D = load("res://assets/tiles/ground.png")
	var ground: Image = ground_texture.get_image()
	var master_texture: Texture2D = load(catalog.get_definition(&"straight_road").texture_path)
	assert_not_null(master_texture, "Straight Road texture must load")
	if master_texture == null:
		return
	var master: Image = master_texture.get_image()
	var road_span: Array[int] = []
	for offset: int in range(48, 80):
		road_span.append(offset)

	for id: StringName in [&"straight_road", &"road_curve", &"road_end"]:
		var definition: TileDefinition = catalog.get_definition(id)
		assert_eq(definition.texture_path, "res://assets/tiles/%s.png" % id)
		var texture := load(definition.texture_path) as Texture2D
		assert_not_null(texture, str(id))
		if texture == null:
			continue
		var image: Image = texture.get_image()
		assert_eq(image.get_size(), Vector2i(128, 128), str(id))
		assert_eq(image.detect_alpha(), Image.ALPHA_NONE, str(id))
		for side: int in range(4):
			var changed_pixels: Array[int] = []
			var common_material: bool = true
			for offset: int in range(128):
				var border_points: Array[Vector2i] = [
					Vector2i(offset, 0), Vector2i(127, offset),
					Vector2i(offset, 127), Vector2i(0, offset),
				]
				var point: Vector2i = border_points[side]
				var pixel: Color = image.get_pixelv(point)
				if pixel != ground.get_pixelv(point):
					changed_pixels.append(offset)
				if offset >= 48 and offset < 80 and pixel != master.get_pixel(0, offset):
					common_material = false
			var has_road: bool = definition.get_edge(side) == TileDefinition.EDGE_ROAD
			var label: String = "%s, edge %d" % [id, side]
			assert_eq(changed_pixels, road_span if has_road else [], label)
			if has_road:
				assert_true(common_material, "Straight Road seam material for %s" % label)
