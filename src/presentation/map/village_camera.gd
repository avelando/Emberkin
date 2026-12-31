class_name VillageCamera
extends Camera2D

signal tapped(world_position: Vector2)
signal claimed_drag_started(world_position: Vector2)
signal claimed_drag_moved(world_position: Vector2)
signal claimed_drag_finished(world_position: Vector2)
signal claimed_drag_cancelled

const MOUSE_POINTER_INDEX := 0

@export var minimum_zoom := 0.5
@export var overview_zoom := 0.5
@export var maximum_zoom := 2.0
@export var wheel_zoom_step := 1.1
@export var inertia_friction := 5.0
@export var inertia_stop_speed := 30.0
@export var limit_margin_cells := 0.0
@export var map_size := Vector2i(28, 28)

var gesture := TouchGesture.new()
var claim_check := Callable()
var velocity := Vector2.ZERO


func _init() -> void:
	gesture.claim_check = _is_claimed
	gesture.tapped.connect(_on_tapped)
	gesture.dragged.connect(pan_by_screen)
	gesture.flung.connect(_on_flung)
	gesture.pinched.connect(_on_pinched)
	gesture.claim_started.connect(_on_claim_started)
	gesture.claim_moved.connect(_on_claim_moved)
	gesture.claim_finished.connect(_on_claim_finished)
	gesture.claim_cancelled.connect(func() -> void: claimed_drag_cancelled.emit())


func _ready() -> void:
	get_viewport().size_changed.connect(fit_minimum_zoom)


func _process(delta: float) -> void:
	advance_inertia(delta)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			reset_gesture()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		gesture.move(event.index, event.position)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		_handle_mouse(event)


func set_map_size(size: Vector2i) -> void:
	map_size = size
	fit_minimum_zoom()
	_clamp_to_map()


func fit_minimum_zoom() -> void:
	var fitting := get_viewport_rect().size / _world_size()
	minimum_zoom = minf(overview_zoom, minf(fitting.x, fitting.y))


func focus_on(cell: Vector2i) -> void:
	velocity = Vector2.ZERO
	position = GridProjection.cell_centre(cell)
	_clamp_to_map()


func reset_gesture() -> void:
	velocity = Vector2.ZERO
	gesture.reset()


func screen_to_world(screen_position: Vector2) -> Vector2:
	return position + (screen_position - _view_centre()) / zoom.x


func world_to_screen(world_position: Vector2) -> Vector2:
	return (world_position - position) * zoom.x + _view_centre()


func pan_by_screen(delta: Vector2) -> void:
	position -= delta / zoom.x
	_clamp_to_map()


func zoom_at(screen_position: Vector2, factor: float) -> void:
	_zoom_between(screen_position, screen_position, factor)


func advance_inertia(delta: float) -> void:
	if velocity == Vector2.ZERO or gesture.phase != TouchGesture.Phase.IDLE:
		return
	var before := position
	pan_by_screen(velocity * delta)
	velocity *= exp(-inertia_friction * delta)
	if velocity.length() < inertia_stop_speed or position.is_equal_approx(before):
		velocity = Vector2.ZERO


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.canceled:
		reset_gesture()
	elif event.pressed:
		_press(event.index, event.position)
	else:
		gesture.lift(event.index, event.position)


func _press(index: int, screen_position: Vector2) -> void:
	var was_still := velocity == Vector2.ZERO
	velocity = Vector2.ZERO
	gesture.press(index, screen_position, was_still)


func _handle_mouse(event: InputEventMouse) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoom_at(button.position, wheel_zoom_step)
	elif button != null and button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom_at(button.position, 1.0 / wheel_zoom_step)
	elif not Input.is_emulating_touch_from_mouse():
		_handle_mouse_pointer(event)


func _handle_mouse_pointer(event: InputEventMouse) -> void:
	if event is InputEventMouseMotion:
		gesture.move(MOUSE_POINTER_INDEX, event.position)
		return
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_press(MOUSE_POINTER_INDEX, button.position)
	else:
		gesture.lift(MOUSE_POINTER_INDEX, button.position)


func _zoom_between(previous_centre: Vector2, centre: Vector2, factor: float) -> void:
	var anchor := screen_to_world(previous_centre)
	var level := clampf(zoom.x * factor, minimum_zoom, maximum_zoom)
	zoom = Vector2(level, level)
	position = anchor - (centre - _view_centre()) / level
	_clamp_to_map()


func _clamp_to_map() -> void:
	var margin := Vector2(limit_margin_cells, limit_margin_cells)
	var grid := GridProjection.screen_to_grid(position)
	var clamped := grid.clamp(-margin, Vector2(map_size) + margin)
	if clamped != grid:
		position = GridProjection.grid_to_screen(clamped)
	if zoom.x < overview_zoom:
		_keep_land_in_view()


func _keep_land_in_view() -> void:
	var middle := GridProjection.grid_to_screen(Vector2(map_size) / 2.0)
	var reach := ((_world_size() - get_viewport_rect().size / zoom.x) / 2.0).max(Vector2.ZERO)
	position = position.clamp(middle - reach, middle + reach)


func _world_size() -> Vector2:
	return GridProjection.HALF_TILE * float(map_size.x + map_size.y)


func _view_centre() -> Vector2:
	return get_viewport_rect().size / 2.0


func _is_claimed(screen_position: Vector2) -> bool:
	return claim_check.is_valid() and claim_check.call(screen_to_world(screen_position))


func _on_tapped(screen_position: Vector2) -> void:
	tapped.emit(screen_to_world(screen_position))


func _on_flung(release_velocity: Vector2) -> void:
	velocity = release_velocity if release_velocity.length() >= inertia_stop_speed else Vector2.ZERO


func _on_pinched(previous_centre: Vector2, centre: Vector2, factor: float) -> void:
	_zoom_between(previous_centre, centre, factor)


func _on_claim_started(screen_position: Vector2) -> void:
	claimed_drag_started.emit(screen_to_world(screen_position))


func _on_claim_moved(screen_position: Vector2) -> void:
	claimed_drag_moved.emit(screen_to_world(screen_position))


func _on_claim_finished(screen_position: Vector2) -> void:
	claimed_drag_finished.emit(screen_to_world(screen_position))
