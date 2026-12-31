class_name BuildingState
extends RefCounted

enum BlockReason {
	NONE,
	DISABLED,
	UNDER_CONSTRUCTION,
	NO_WORKERS,
	MISSING_INPUTS,
	STORAGE_FULL,
	NO_MATURE_TREES,
	OUT_OF_SEASON,
}

var id: int
var definition_id: StringName
var cell: Vector2i
var level: int
var is_enabled: bool = true
var selected_recipe_id: StringName = &""
var active_recipe_id: StringName = &""
var work_done: int
var target_tree_id: int = -1
var block_reason: BlockReason = BlockReason.NONE
var construction: ConstructionState
var last_meal: Dictionary[StringName, int] = {}
var evolution_ms: int


func is_operational() -> bool:
	return level > 0 and is_enabled


func is_under_construction() -> bool:
	return construction != null
