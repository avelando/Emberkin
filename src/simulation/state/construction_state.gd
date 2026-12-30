class_name ConstructionState
extends RefCounted

var sequence: int
var target_level: int
var work_done: int
var work_required: int
var stages_consumed: int
var cost: Dictionary[StringName, int] = {}
var reserved: Dictionary[StringName, int] = {}
var is_active: bool
