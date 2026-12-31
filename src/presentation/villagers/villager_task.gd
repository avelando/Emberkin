class_name VillagerTask
extends RefCounted

enum Kind {
	STAND,
	ARRIVE,
	STROLL,
	CHAT,
	SIT,
	WARM,
	REST,
	WORK,
	HAUL,
}

var kind := Kind.STAND
var goal := Vector2i.ZERO
var focus := Vector2.ZERO
var has_focus := false
var animation: StringName = &"idle"
var tool_id: StringName = &""
var cargo: StringName = &""
var duration := 1.0
var partner_id := -1
var companion: VillagerTask
var tree_id := -1
var visit: VillagerVisit


static func create(task_kind: Kind, goal_cell: Vector2i, seconds: float, animation_name: StringName = &"idle") -> VillagerTask:
	var task := VillagerTask.new()
	task.kind = task_kind
	task.goal = goal_cell
	task.duration = seconds
	task.animation = animation_name
	return task


func look_at(grid_point: Vector2) -> VillagerTask:
	focus = grid_point
	has_focus = true
	return self


func inside(destination: VillagerVisit) -> VillagerTask:
	visit = destination
	return self


func is_leisure() -> bool:
	return kind != Kind.WORK and kind != Kind.HAUL
