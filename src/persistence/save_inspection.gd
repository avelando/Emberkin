class_name SaveInspection
extends RefCounted

enum Status {
	VALID,
	INVALID,
	UNSUPPORTED_VERSION,
	UNREADABLE,
}

var status: Status = Status.VALID
var reason: String = ""
var state: VillageState
var schema_version: int = 0
var saved_at_unix: int
var last_trusted_unix: int


static func rejected(rejected_status: Status, rejection_reason: String) -> SaveInspection:
	var inspection := SaveInspection.new()
	inspection.status = rejected_status
	inspection.reason = rejection_reason
	return inspection


func is_valid() -> bool:
	return status == Status.VALID
