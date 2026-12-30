class_name CommandResult
extends RefCounted

enum Code {
	OK,
	UNKNOWN_TARGET,
	INSUFFICIENT_RESOURCES,
	INSUFFICIENT_POPULATION,
	OUT_OF_BOUNDS,
	OVERLAPS_BUILDING,
	BLOCKED_TERRAIN,
	MAX_COUNT_REACHED,
	MAX_LEVEL_REACHED,
	REQUIREMENT_NOT_MET,
	ALREADY_UNDER_CONSTRUCTION,
	NOT_UNDER_CONSTRUCTION,
	NOT_ALLOWED,
	INVALID_VALUE,
	NEEDS_WATER,
	NEEDS_MOUNTAIN,
	SPOT_EMPTY,
	STORAGE_FULL,
}

var code: Code
var details: Dictionary


static func success(result_details: Dictionary = {}) -> CommandResult:
	return _create(Code.OK, result_details)


static func failure(failure_code: Code, result_details: Dictionary = {}) -> CommandResult:
	return _create(failure_code, result_details)


static func _create(result_code: Code, result_details: Dictionary) -> CommandResult:
	var result := CommandResult.new()
	result.code = result_code
	result.details = result_details
	return result


func is_ok() -> bool:
	return code == Code.OK
