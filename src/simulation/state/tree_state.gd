class_name TreeState
extends RefCounted

var id: int
var cell: Vector2i
var tree_kind: StringName = &"oak"
var growth_done: int
var growth_required: int
var reserved_by: int = -1


func is_mature() -> bool:
	return growth_done >= growth_required
