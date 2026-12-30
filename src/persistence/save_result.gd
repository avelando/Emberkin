class_name SaveResult
extends RefCounted

enum Status {
	SAVED,
	INVALID_STATE,
	UNSUPPORTED_VERSION,
	UNREADABLE,
	WRITE_FAILED,
	VERIFICATION_FAILED,
	INTERRUPTED,
}

var status: Status = Status.SAVED
var errors: PackedStringArray = []


static func create(result_status: Status, result_errors: PackedStringArray = []) -> SaveResult:
	var result := SaveResult.new()
	result.status = result_status
	result.errors = result_errors
	return result


func is_ok() -> bool:
	return status == Status.SAVED
