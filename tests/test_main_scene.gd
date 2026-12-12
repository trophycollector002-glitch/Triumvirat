extends "res://tests/test_case.gd"

## Tests verifying main scene loading, node hierarchy, and technical test pattern.

const MAIN_SCENE_PATH: String = "res://src/scenes/main/main.tscn"


func test_main_scene_resource_exists() -> void:
	assert_true(ResourceLoader.exists(MAIN_SCENE_PATH), "Main scene file must exist at %s" % MAIN_SCENE_PATH)


func test_main_scene_instantiation_and_lifecycle() -> void:
	var packed: PackedScene = load(MAIN_SCENE_PATH) as PackedScene
	assert_not_null(packed, "Failed to load PackedScene from %s" % MAIN_SCENE_PATH)
	if not packed:
		return

	var scene_node: Node = packed.instantiate()
	assert_not_null(scene_node, "Main scene instantiation must succeed")
	if not scene_node:
		return

	# Add to active SceneTree to trigger true Godot lifecycle (@onready, _enter_tree, _ready)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var root: Window = tree.root if tree else null
	assert_not_null(root, "Active SceneTree root must be available")
	if not root:
		scene_node.free()
		return

	root.add_child(scene_node)

	# Validate node hierarchy
	var bg: Node = scene_node.get_node_or_null("Background")
	assert_not_null(bg, "Background node must exist in main scene")

	var center: Node = scene_node.get_node_or_null("CenterContainer")
	assert_not_null(center, "CenterContainer node must exist")

	var title: Label = scene_node.get_node_or_null("CenterContainer/VBoxContainer/TitleLabel") as Label
	assert_not_null(title, "TitleLabel node must exist")
	if title:
		assert_eq(title.text, "Triumvirat", "TitleLabel text must be 'Triumvirat'")

	var pattern_rect: TextureRect = scene_node.get_node_or_null("CenterContainer/VBoxContainer/PatternContainer/TestPatternRect") as TextureRect
	assert_not_null(pattern_rect, "TestPatternRect node must exist")
	if pattern_rect:
		assert_eq(pattern_rect.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "Pattern texture filter must be Nearest")
		assert_not_null(pattern_rect.texture, "Technical test pattern texture must be generated after entering SceneTree")
		if pattern_rect.texture:
			assert_eq(pattern_rect.texture.get_width(), 16, "Generated technical test pattern width must be 16")
			assert_eq(pattern_rect.texture.get_height(), 16, "Generated technical test pattern height must be 16")
	else:
		assert_true(false, "Cannot verify pattern texture because TestPatternRect was not found")

	var engine_info: Label = scene_node.get_node_or_null("CenterContainer/VBoxContainer/EngineInfoLabel") as Label
	assert_not_null(engine_info, "EngineInfoLabel must exist")
	if engine_info:
		assert_true(engine_info.text.begins_with("Engine: Godot"), "Engine info label must be populated dynamically")

	# Clean up node from SceneTree
	root.remove_child(scene_node)
	scene_node.free()
