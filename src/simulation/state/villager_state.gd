class_name VillagerState
extends RefCounted

const UNASSIGNED: int = -1

var id: int
var given_name: String
var appearance: Dictionary[StringName, int] = {}
var profession_id: StringName = &""
var workplace_id: int = UNASSIGNED
var home_id: int = UNASSIGNED
var has_winter_clothes: bool = false


func is_working() -> bool:
	return workplace_id != UNASSIGNED


func has_home() -> bool:
	return home_id != UNASSIGNED
