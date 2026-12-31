class_name VillagerActor
extends Node2D

const VISUAL_SCENE := preload("res://src/presentation/villagers/villager_visual.tscn")
const FACING_DEADZONE := 0.05

var villager_id: int
var motor := VillagerMotor.new()
var visual: VillagerVisual
var task: VillagerTask
var is_performing := false
var time_left := 0.0
var is_waiting_for_route := false
var is_queued := false
var profession_id: StringName = &""
var workplace_id := VillagerState.UNASSIGNED
var is_producing := false
var pending_cargo: StringName = &""
var load_to_hut := false
var is_arriving := false
var visit: VillagerVisit
var is_leaving := false
var stall_time := 0.0
var replans := 0
var relocations := 0
var mood_time := 0.0
var seen := 0

var _fade_left := 0.0
var _fade_total := 0.0


func _init(id: int = 0) -> void:
	villager_id = id
	visual = VISUAL_SCENE.instantiate()
	add_child(visual)


func dress(villager: VillagerState, appearance: VillagerAppearance, outfit_id: StringName, winter: bool, headwear: bool) -> void:
	visual.set_outfit(outfit_id if outfit_id != &"" else appearance.clothes_of(villager.appearance, villager.id))
	visual.set_winter_layer(winter)
	visual.set_profession_headwear(headwear)


func look_like(villager: VillagerState, appearance: VillagerAppearance, world_scale: float) -> void:
	visual.set_look(appearance.look_of(villager.appearance, villager.id))
	visual.scale = Vector2.ONE * world_scale * appearance.body_scale_of(villager.appearance, villager.id)


func face(grid_direction: Vector2) -> void:
	if grid_direction.is_zero_approx():
		return
	var screen := GridProjection.grid_to_screen(grid_direction.normalized())
	var facing := VillagerVisual.Facing.BACK if screen.y < -FACING_DEADZONE else VillagerVisual.Facing.FRONT
	var mirrored := screen.x < -FACING_DEADZONE
	visual.set_facing(facing, mirrored)


func show_walking() -> void:
	var load_id: StringName = task.cargo if task != null else &""
	visual.set_tool(&"")
	visual.set_load(load_id)
	visual.position = Vector2.ZERO
	var animation: StringName = &"carry" if load_id != &"" else &"walk"
	if visual.animation != animation:
		visual.play(animation)


func show_standing(animation: StringName = &"idle", tool_id: StringName = &"") -> void:
	visual.set_load(&"")
	visual.position = Vector2.ZERO
	visual.set_tool(tool_id)
	if visual.animation != animation:
		visual.play(animation)


func step_outside() -> void:
	visit = null
	is_leaving = false


func place_for(next: VillagerTask) -> void:
	step_outside()
	motor.place(next.goal)
	if next.visit != null:
		visit = next.visit
		motor.position = visit.point


func lie_down(settings: VillagerSettings) -> void:
	show_standing()
	visual.position = Vector2(0.0, -visit.height)
	visual.lie_down(visit.feet, settings.blanket_colors[visit.spot % settings.blanket_colors.size()], settings.sleeping_scale)


func sync_screen_position() -> void:
	position = GridProjection.grid_to_screen(motor.position)


func fade_in(seconds: float) -> void:
	_fade_left = seconds
	_fade_total = seconds
	modulate.a = 0.0


func advance_fade(delta: float) -> void:
	if _fade_left <= 0.0:
		return
	_fade_left = maxf(_fade_left - delta, 0.0)
	modulate.a = 1.0 - _fade_left / _fade_total
