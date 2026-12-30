class_name TestCase
extends RefCounted

var failures: PackedStringArray = []
var assertions: int = 0


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func assert_true(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)


func assert_false(condition: bool, message: String) -> void:
	assert_true(not condition, message)


func assert_equal(actual: Variant, expected: Variant, message: String) -> void:
	assert_true(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])
