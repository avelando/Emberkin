class_name LoadResult
extends RefCounted

enum Status {
	LOADED,
	NOTHING_SAVED,
	NO_VALID_SAVE,
	UNSUPPORTED_VERSION,
}

enum Source {
	NONE,
	CURRENT,
	BACKUP_1,
	BACKUP_2,
	TEMPORARY,
}

var status: Status = Status.NOTHING_SAVED
var source: Source = Source.NONE
var state: VillageState
var saved_at_unix: int
var last_trusted_unix: int
var rejections: Array[Dictionary] = []


func is_ok() -> bool:
	return status == Status.LOADED
