extends SceneTree

## Native GDScript Test Runner for Triumvirat.
## Runs headlessly via: godot --headless --path . --script res://tests/test_runner.gd

const TESTS_DIR: String = "res://tests/"
const TestCaseScript = preload("res://tests/test_case.gd")

var _total_tests: int = 0
var _passed_tests: int = 0
var _failed_tests: int = 0
var _total_assertions: int = 0


func _init() -> void:
	pass


func _initialize() -> void:
	print("\n============================================================")
	print("  Triumvirat — Headless GDScript Test Runner")
	print("============================================================\n")

	var test_files: Array[String] = _discover_test_files(TESTS_DIR)

	if test_files.is_empty():
		printerr("ERROR: No test files discovered in %s" % TESTS_DIR)
		quit(1)
		return

	for file_path in test_files:
		_run_test_file(file_path)

	print("\n------------------------------------------------------------")
	print("Test Summary: %d total, %d passed, %d failed (%d assertions checked)" % [
		_total_tests, _passed_tests, _failed_tests, _total_assertions
	])
	print("------------------------------------------------------------\n")

	if _failed_tests > 0 or _total_tests == 0:
		print("RESULT: FAILED\n")
		quit(1)
	else:
		print("RESULT: PASSED\n")
		quit(0)


func _discover_test_files(dir_path: String) -> Array[String]:
	var files: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)

	if not dir:
		printerr("Cannot open directory: %s" % dir_path)
		return files

	dir.list_dir_begin()
	var file_name: String = dir.get_next()

	while file_name != "":
		if not dir.current_is_dir():
			if file_name.begins_with("test_") and file_name.ends_with(".gd"):
				if file_name != "test_runner.gd" and file_name != "test_case.gd":
					files.append(dir_path.path_join(file_name))
		file_name = dir.get_next()

	dir.list_dir_end()
	files.sort()
	return files


func _run_test_file(file_path: String) -> void:
	print("[%s]" % file_path.get_file())
	var script_res: Resource = load(file_path)

	if not script_res or not (script_res is GDScript):
		printerr("  [ERROR] Failed to load GDScript: %s" % file_path)
		_failed_tests += 1
		_total_tests += 1
		return

	var test_instance: Variant = script_res.new()
	if not test_instance:
		printerr("  [ERROR] Failed to instantiate test script: %s" % file_path)
		_failed_tests += 1
		_total_tests += 1
		return

	var method_list: Array[Dictionary] = test_instance.get_method_list()
	var test_methods: Array[String] = []

	for m in method_list:
		var m_name: String = m.get("name", "")
		if m_name.begins_with("test_"):
			test_methods.append(m_name)

	test_methods.sort()

	if test_methods.is_empty():
		printerr("  [WARNING] No test methods found in %s" % file_path.get_file())

	for method_name in test_methods:
		_total_tests += 1

		# Reset test case state if it inherits TestCaseScript
		if test_instance is TestCaseScript:
			test_instance.reset()

		# Setup hook if defined
		if test_instance.has_method("before_each"):
			test_instance.call("before_each")

		# Call test
		test_instance.call(method_name)

		# Teardown hook if defined
		if test_instance.has_method("after_each"):
			test_instance.call("after_each")

		# Evaluate results
		var had_failure: bool = false
		if test_instance is TestCaseScript:
			_total_assertions += test_instance.assertion_count
			if not test_instance.failures.is_empty():
				had_failure = true
				_failed_tests += 1
				print("  FAIL: %s" % method_name)
				for f in test_instance.failures:
					print("        - %s" % f.get("message", ""))
					print("          Expected: %s" % f.get("expected", ""))
					print("          Actual:   %s" % f.get("actual", ""))
			else:
				_passed_tests += 1
				print("  PASS: %s" % method_name)
		else:
			_passed_tests += 1
			print("  PASS: %s" % method_name)

	print("")
