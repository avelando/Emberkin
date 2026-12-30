class_name MigrationResult
extends RefCounted

var village: Dictionary = {}
var error: String = ""


func is_ok() -> bool:
	return error.is_empty()


static func failure(message: String) -> MigrationResult:
	var result := MigrationResult.new()
	result.error = message
	return result
