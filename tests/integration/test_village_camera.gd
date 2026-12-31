extends TestCase

var camera: VillageCamera
var driver: PointerDriver
var taps: Array[Vector2]
var centre: Vector2


func before_each() -> void:
	driver = PointerDriver.new()
	camera = VillageCamera.new()
	camera.gesture.clock = driver.now
	MapFixtures.scene_root().add_child(camera)
	camera.focus_on(Vector2i(14, 14))
	centre = camera.get_viewport_rect().size / 2.0
	taps = []
	camera.tapped.connect(func(position: Vector2) -> void: taps.append(position))


func after_each() -> void:
	camera.get_parent().remove_child(camera)
	camera.free()


func test_focus_and_coordinate_conversion() -> void:
	assert_equal(camera.position, GridProjection.cell_centre(Vector2i(14, 14)), "focused")
	assert_equal(camera.screen_to_world(centre), camera.position, "screen centre")
	var point := Vector2(10, 20)
	assert_true(camera.world_to_screen(camera.screen_to_world(point)).is_equal_approx(point), "round trip")


func test_focus_and_pan_respect_map_limits() -> void:
	camera.focus_on(Vector2i(200, -200))
	var grid := GridProjection.screen_to_grid(camera.position)
	assert_true(grid.is_equal_approx(Vector2(28, 0)), "clamped to the east corner")
	camera.pan_by_screen(Vector2(-100000, 0))
	grid = GridProjection.screen_to_grid(camera.position)
	assert_true(grid.x <= 28.001 and grid.y >= -0.001, "panning stays on the map")


func test_one_finger_drag_pans_and_does_not_tap() -> void:
	var start := camera.position
	driver.touch(0, centre, true)
	driver.drag(0, centre + Vector2(100, 40))
	driver.touch(0, centre + Vector2(100, 40), false)
	assert_equal(camera.position, start - Vector2(100, 40), "world follows the finger")
	assert_equal(taps.size(), 0, "no tap")


func test_tap_reports_the_world_position() -> void:
	driver.tap(centre + Vector2(64, 32))
	assert_equal(taps, [camera.position + Vector2(64, 32)] as Array[Vector2], "tap")


func test_inertia_continues_then_stops_and_catching_it_is_not_a_tap() -> void:
	driver.touch(0, centre, true)
	for step in range(1, 6):
		driver.drag(0, centre + Vector2(step * 30, 0))
	driver.touch(0, centre + Vector2(150, 0), false)
	var released := camera.position
	camera.advance_inertia(0.05)
	assert_true(camera.position.x < released.x, "keeps gliding")
	driver.tap(centre)
	assert_equal(taps.size(), 0, "stopping a glide is not a selection")
	assert_equal(camera.velocity, Vector2.ZERO, "glide stopped")
	driver.touch(0, centre, true)
	driver.drag(0, centre + Vector2(60, 0))
	driver.touch(0, centre + Vector2(60, 0), false)
	for frame in 300:
		camera.advance_inertia(1.0 / 60.0)
	assert_equal(camera.velocity, Vector2.ZERO, "friction ends the glide")


func test_pinch_zooms_around_its_centre_within_limits() -> void:
	var pinch_centre := centre + Vector2(200, 100)
	var anchor := camera.screen_to_world(pinch_centre)
	driver.touch(0, pinch_centre - Vector2(50, 0), true)
	driver.touch(1, pinch_centre + Vector2(50, 0), true)
	driver.drag(0, pinch_centre - Vector2(70, 0))
	driver.drag(1, pinch_centre + Vector2(70, 0))
	assert_true(is_equal_approx(camera.zoom.x, 1.4), "zoom follows the span")
	assert_true(camera.screen_to_world(pinch_centre).is_equal_approx(anchor), "anchor is kept")
	driver.drag(1, pinch_centre + Vector2(900, 0))
	assert_equal(camera.zoom.x, camera.maximum_zoom, "upper limit")
	driver.drag(1, pinch_centre - Vector2(60, 0))
	assert_equal(camera.zoom.x, camera.minimum_zoom, "lower limit")


func test_lifting_one_pinch_finger_keeps_the_view() -> void:
	driver.touch(0, centre - Vector2(50, 0), true)
	driver.touch(1, centre + Vector2(50, 0), true)
	driver.drag(1, centre + Vector2(90, 0))
	var position := camera.position
	var zoom := camera.zoom
	driver.touch(0, centre - Vector2(50, 0), false)
	assert_equal(camera.position, position, "no jump on lift")
	driver.drag(1, centre + Vector2(90, 0))
	assert_equal(camera.position, position, "no jump on the next event")
	driver.drag(1, centre + Vector2(100, 0))
	assert_true(camera.position.is_equal_approx(position - Vector2(10, 0) / zoom.x), "pans by the delta")
	assert_equal(camera.zoom, zoom, "zoom unchanged")


func test_cancelled_touch_and_lost_focus_reset_the_gesture() -> void:
	for interruption: Callable in [
		func() -> void: driver.touch(0, centre, false, true),
		func() -> void: camera.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT),
		func() -> void: camera.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT),
		func() -> void: camera.notification(Node.NOTIFICATION_APPLICATION_PAUSED),
	]:
		driver.touch(0, centre, true)
		interruption.call()
		var position := camera.position
		driver.drag(0, centre + Vector2(80, 0))
		driver.touch(0, centre + Vector2(80, 0), false)
		assert_equal(camera.position, position, "stale drag is ignored")
		assert_equal(camera.gesture.phase, TouchGesture.Phase.IDLE, "idle")
	assert_equal(taps.size(), 0, "nothing tapped")


func test_mouse_wheel_zooms_around_the_cursor() -> void:
	var cursor := centre + Vector2(150, -80)
	var anchor := camera.screen_to_world(cursor)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.position = cursor
	wheel.pressed = true
	driver.push(wheel)
	assert_true(is_equal_approx(camera.zoom.x, camera.wheel_zoom_step), "zoomed in")
	assert_true(camera.screen_to_world(cursor).is_equal_approx(anchor), "cursor anchor kept")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	driver.push(wheel)
	assert_true(is_equal_approx(camera.zoom.x, 1.0), "zoomed back")


func test_emulated_mouse_events_do_not_pan_twice() -> void:
	var position := camera.position
	var button := InputEventMouseButton.new()
	button.device = InputEvent.DEVICE_ID_EMULATION
	button.button_index = MOUSE_BUTTON_LEFT
	button.position = centre
	button.pressed = true
	driver.push(button)
	var motion := InputEventMouseMotion.new()
	motion.device = InputEvent.DEVICE_ID_EMULATION
	motion.position = centre + Vector2(90, 0)
	driver.push(motion)
	assert_equal(camera.position, position, "ignored")


func test_touches_on_interface_controls_do_not_reach_the_camera() -> void:
	var layer := CanvasLayer.new()
	var panel := Panel.new()
	panel.position = Vector2.ZERO
	panel.size = Vector2(40, 40)
	layer.add_child(panel)
	MapFixtures.scene_root().add_child(layer)
	var position := camera.position
	driver.touch(0, Vector2(20, 20), true)
	driver.drag(0, Vector2(200, 20))
	driver.touch(0, Vector2(200, 20), false)
	driver.tap(Vector2(20, 20))
	assert_equal(camera.position, position, "no pan")
	assert_equal(taps.size(), 0, "no tap")
	layer.get_parent().remove_child(layer)
	layer.free()


func test_desktop_mouse_drag_pans_once_through_touch_emulation() -> void:
	var start := camera.position
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.button_mask = MOUSE_BUTTON_MASK_LEFT
	button.position = Vector2(30, 30)
	button.pressed = true
	Input.parse_input_event(button)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = Vector2(34, 30)
	motion.global_position = motion.position
	motion.relative = Vector2(4, 0)
	Input.parse_input_event(motion)
	var release := button.duplicate() as InputEventMouseButton
	release.button_mask = 0
	release.position = Vector2(34, 30)
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	var scale_factor := MapFixtures.scene_root().get_final_transform().get_scale().x
	assert_true(Input.is_emulating_touch_from_mouse(), "the project emulates touch")
	assert_true(
		camera.position.is_equal_approx(start - Vector2(4, 0) / scale_factor),
		"panned by the mouse movement, got %s from %s" % [camera.position, start]
	)


func test_the_farthest_zoom_shows_the_whole_island() -> void:
	var island := Vector2i(64, 64)
	camera.set_map_size(island)
	camera.zoom_at(Vector2.ZERO, 0.001)
	var view := camera.get_viewport_rect()
	for corner: Vector2 in [Vector2.ZERO, Vector2(island.x, 0), Vector2(island), Vector2(0, island.y)]:
		var shown := camera.world_to_screen(GridProjection.grid_to_screen(corner))
		assert_true(view.grow(1.0).has_point(shown), "corner %s is shown at %s" % [corner, shown])
