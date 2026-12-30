class_name VillageDecodeResult
extends RefCounted

var state: VillageState
var errors: PackedStringArray = []


func is_ok() -> bool:
	return state != null and errors.is_empty()
