extends "res://tests/test_case.gd"


func test_project_entry_point_launches_the_production_match() -> void:
	var startup_path: String = ProjectSettings.get_setting("application/run/main_scene")
	assert_eq(startup_path, "res://src/scenes/main/main.tscn")
	var startup := load(startup_path) as PackedScene
	assert_not_null(startup)
	if startup == null:
		return

	var scene: Node = startup.instantiate()
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(scene)
	await tree.process_frame
	var match_screen := scene.get_node_or_null("Match") as MatchScreen
	assert_not_null(match_screen)
	if match_screen != null:
		var viewport := match_screen.get_node("%BoardViewport") as BoardViewport
		assert_eq(viewport.get_board_view().get_board_pixel_size(), Vector2i(1536, 1536))
		assert_eq(match_screen._match.get_active_player_id(), 1)
		assert_eq(match_screen._match.get_round_number(), 1)
		assert_eq(match_screen._match.get_player(1).gold, 0)
		assert_eq(match_screen._match.get_player(2).gold, 0)
		assert_eq(match_screen._match.get_tile(Vector2i(0, 5)).owner_id, 1)
		assert_eq(match_screen._match.get_tile(Vector2i(11, 5)).owner_id, 2)
		assert_false(match_screen.get_node("%VictoryModal").visible)
	scene.free()


func test_technical_demo_remains_available_as_a_review_scene() -> void:
	var packed := load("res://src/scenes/review/technical_demo.tscn") as PackedScene
	assert_not_null(packed)
	if packed == null:
		return
	var scene := packed.instantiate()
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(scene)
	var panel: Node = scene.get_node("CenterContainer/VBoxContainer")
	var title: Label = panel.get_node("TitleLabel")
	var pattern: TextureRect = panel.get_node("PatternContainer/TestPatternRect")
	var engine_info: Label = panel.get_node("EngineInfoLabel")
	assert_eq(title.text, "Triumvirat")
	assert_eq(pattern.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_not_null(pattern.texture)
	if pattern.texture != null:
		assert_eq(pattern.texture.get_size(), Vector2(16, 16))
	assert_true(engine_info.text.begins_with("Engine: Godot"))
	scene.free()
