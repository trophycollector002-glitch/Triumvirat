extends RefCounted

## Base class for native Godot test cases.
## Provides structured assertion methods with expected vs actual reporting.

var failures: Array[Dictionary] = []
var assertion_count: int = 0


func reset() -> void:
	failures.clear()
	assertion_count = 0


func assert_true(condition: bool, message: String = "Expected condition to be true") -> void:
	assertion_count += 1
	if not condition:
		_record_failure(message, true, condition)


func assert_false(condition: bool, message: String = "Expected condition to be false") -> void:
	assertion_count += 1
	if condition:
		_record_failure(message, false, condition)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	assertion_count += 1
	if actual != expected:
		var msg: String = message if message != "" else "Values should be equal"
		_record_failure(msg, expected, actual)


func assert_ne(actual: Variant, expected: Variant, message: String = "") -> void:
	assertion_count += 1
	if actual == expected:
		var msg: String = message if message != "" else "Values should not be equal"
		_record_failure(msg, "not %s" % str(expected), actual)


func assert_not_null(actual: Variant, message: String = "Expected value not to be null") -> void:
	assertion_count += 1
	if actual == null:
		_record_failure(message, "non-null", null)


func assert_null(actual: Variant, message: String = "Expected value to be null") -> void:
	assertion_count += 1
	if actual != null:
		_record_failure(message, null, actual)


func _record_failure(message: String, expected: Variant, actual: Variant) -> void:
	failures.append({
		"message": message,
		"expected": str(expected),
		"actual": str(actual)
	})
