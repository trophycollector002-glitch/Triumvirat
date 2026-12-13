extends "res://tests/test_case.gd"

## Tests validating project configuration against approved architectural decisions.


func test_viewport_resolution_is_full_hd() -> void:
	var width: int = int(ProjectSettings.get_setting("display/window/size/viewport_width", 0))
	var height: int = int(ProjectSettings.get_setting("display/window/size/viewport_height", 0))
	assert_eq(width, 1920, "Viewport width must be 1920 (D021 Full HD)")
	assert_eq(height, 1080, "Viewport height must be 1080 (D021 Full HD)")


func test_aspect_ratio_and_stretch_mode() -> void:
	var stretch_mode: String = String(ProjectSettings.get_setting("display/window/stretch/mode", ""))
	var stretch_aspect: String = String(ProjectSettings.get_setting("display/window/stretch/aspect", ""))
	var resizable: bool = bool(ProjectSettings.get_setting("display/window/size/resizable", false))

	assert_eq(stretch_mode, "canvas_items", "Stretch mode must be canvas_items for 2D pixel-art")
	assert_eq(stretch_aspect, "keep", "Stretch aspect must be keep to preserve 16:9 ratio")
	assert_true(resizable, "Desktop window must be resizable")


func test_rendering_method_is_compatibility() -> void:
	var method: String = String(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	assert_eq(method, "gl_compatibility", "Rendering method must be gl_compatibility")


func test_texture_filter_is_nearest() -> void:
	var filter: int = int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", -1))
	assert_eq(filter, 0, "Default texture filter must be 0 (Nearest) for pixel art")


func test_fullscreen_mode() -> void:
	var mode: int = int(ProjectSettings.get_setting("display/window/size/mode", 0))
	assert_eq(mode, 3, "Window mode must be fullscreen (Window.MODE_FULLSCREEN = 3)")


func test_application_metadata() -> void:
	var app_name: String = String(ProjectSettings.get_setting("application/config/name", ""))
	var app_version: String = String(ProjectSettings.get_setting("application/config/version", ""))
	assert_eq(app_name, "Triumvirat", "Application name must be Triumvirat")
	assert_true(app_version.length() > 0, "Application version must be defined in project metadata")
