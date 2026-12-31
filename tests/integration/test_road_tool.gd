extends SessionTestCase

const SCENE := preload("res://src/presentation/village/village_scene.tscn")
const AREA := Vector2i(5, 4)

var _scene: VillageScene
var _driver: PointerDriver
var _origin: Vector2i


func after_each() -> void:
	if _scene != null:
		_scene.free()
		_scene = null
	super()


func _open() -> VillageSimulation:
	_scene = SCENE.instantiate()
	_scene.session = new_session()
	(Engine.get_main_loop() as SceneTree).root.add_child(_scene)
	_driver = PointerDriver.new()
	_scene.camera.gesture.clock = _driver.now
	var simulation := _scene.session.simulation
	_origin = _find_open_area(simulation)
	_scene.camera.focus_on(_origin + Vector2i(2, 2))
	return simulation


func _find_open_area(simulation: VillageSimulation) -> Vector2i:
	for cell in cells_near_campfire(simulation.catalog.map):
		var is_open := true
		for x in AREA.x:
			for y in AREA.y:
				is_open = is_open and simulation.check_road(cell + Vector2i(x, y), &"dirt").is_ok()
		if is_open:
			return cell
	return Vector2i.ZERO


func _screen(cell: Vector2i) -> Vector2:
	return _scene.camera.world_to_screen(GridProjection.cell_centre(cell))


func _stroke(cells: Array[Vector2i]) -> void:
	_driver.touch(0, _screen(cells[0]), true)
	for cell in cells.slice(1):
		_driver.drag(0, _screen(cell))
	_driver.touch(0, _screen(cells[-1]), false)


func _paved() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for road in _scene.session.simulation.get_roads():
		cells.append(road["cell"])
	cells.sort()
	return cells


func _sorted(cells: Array[Vector2i]) -> Array[Vector2i]:
	var copy := cells.duplicate()
	copy.sort()
	return copy


func test_lines_are_straight_or_turn_once() -> void:
	assert_equal(RoadPlan.line(Vector2i(1, 1), Vector2i(1, 1), true), [Vector2i(1, 1)] as Array[Vector2i], "one cell")
	assert_equal(RoadPlan.line(Vector2i(0, 0), Vector2i(2, 1), true), [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1)] as Array[Vector2i], "across first")
	assert_equal(RoadPlan.line(Vector2i(0, 0), Vector2i(-1, -2), false), [Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, -2), Vector2i(-1, -2)] as Array[Vector2i], "down first")


func test_the_button_opens_a_bar_with_every_road() -> void:
	var simulation := _open()
	var interface := _scene.interface
	interface.hud.toolbar_buttons[Hud.ROADS].pressed.emit()
	assert_true(interface.road_bar.visible, "bar")
	assert_false(interface.hud.toolbar.visible, "toolbar makes room")
	assert_true(_scene.interaction.is_drawing_road(), "the map listens")
	assert_equal(interface.road_bar.tool_id, &"dirt", "the free road is ready")
	for type in simulation.get_road_types():
		var button := interface.road_bar.road_buttons[type["id"]]
		assert_equal(button.is_locked, not type["is_unlocked"], "%s lock" % type["id"])
	assert_equal(interface.road_bar.road_buttons[&"dirt"].get_cost_text(), "Free", "dirt costs nothing")
	interface.road_bar.road_buttons[&"stone"].pressed.emit()
	assert_equal(interface.road_bar.tool_id, &"dirt", "a locked road is not chosen")
	assert_equal(interface.bubble.get_title(), "Stone road", "it explains itself")
	assert_true(interface.bubble.get_hint().contains("Requires"), "with the building it needs")
	interface.go_back()
	interface.go_back()
	assert_false(interface.is_road_tool_open(), "back closes it")
	assert_false(_scene.interaction.is_drawing_road(), "the map is free again")
	assert_true(interface.hud.toolbar.visible, "toolbar returns")


func test_dragging_previews_and_builds_a_line() -> void:
	_open()
	_scene.interface.open_road_tool()
	var camera_position := _scene.camera.position
	var end := _origin + Vector2i(3, 2)
	var expected := RoadPlan.line(_origin, end, true)
	_driver.touch(0, _screen(_origin), true)
	_driver.drag(0, _screen(_origin + Vector2i(2, 0)))
	_driver.drag(0, _screen(end))
	assert_equal(_scene.interaction.get_road_preview().plan.cells, expected, "previewed")
	assert_equal(_scene.interface.road_tag.get_text(), str(expected.size()), "counted next to the line")
	assert_equal(_paved(), [] as Array[Vector2i], "nothing before release")
	_driver.touch(0, _screen(end), false)
	assert_equal(_paved(), _sorted(expected), "built on release")
	assert_equal(_scene.camera.position, camera_position, "camera still")
	assert_false(_scene.interface.road_tag.visible, "nothing left to say")


func test_a_tap_builds_one_cell_and_the_eraser_removes() -> void:
	_open()
	_scene.interface.open_road_tool()
	_driver.tap(_screen(_origin))
	assert_equal(_paved(), [_origin] as Array[Vector2i], "one cell")
	assert_equal(_scene.interface.get_open_panel(), &"", "nothing gets selected")
	_stroke([_origin + Vector2i(0, 1), _origin + Vector2i(2, 1)])
	_scene.interface.road_bar.eraser_button.pressed.emit()
	_stroke([_origin + Vector2i(0, 1), _origin + Vector2i(1, 1)])
	assert_equal(_paved(), _sorted([_origin, _origin + Vector2i(2, 1)]), "only what was dragged over")
	_driver.tap(_screen(_origin + Vector2i(4, 3)))
	assert_equal(_scene.interface.road_tag.get_reason(), "No road here", "nothing to erase is said")


func test_skipped_cells_stay_marked_with_the_reason() -> void:
	var simulation := _open()
	var building := spawn(simulation, &"house")
	building.cell = _origin + Vector2i(1, 0)
	normalize(simulation)
	var width := catalog.get_building(&"house").footprint.x
	_scene.synchronize()
	_scene.interface.open_road_tool()
	_stroke([_origin, _origin + Vector2i(4, 0)])
	var clear: Array[Vector2i] = [_origin]
	for x in range(1 + width, 5):
		clear.append(_origin + Vector2i(x, 0))
	assert_equal(_paved(), _sorted(clear), "around the house")
	var left := _scene.interaction.get_road_preview().plan
	assert_equal(left.skipped.size(), width, "its cells stay marked")
	assert_equal(left.cells.size(), 0, "built cells are no longer drawn")
	assert_equal(_scene.interface.road_tag.get_reason(), "A building is there", "why")


func test_stone_stops_where_the_stock_ends() -> void:
	var simulation := _open()
	spawn(simulation, &"builder_workshop")
	_scene.synchronize()
	set_amount(simulation, &"stone", 2)
	_scene.interface.open_road_tool()
	_scene.interface.road_bar.road_buttons[&"stone"].pressed.emit()
	assert_equal(_scene.interface.road_bar.tool_id, &"stone", "unlocked by the workshop")
	_driver.touch(0, _screen(_origin), true)
	_driver.drag(0, _screen(_origin + Vector2i(3, 0)))
	var plan := _scene.interaction.get_road_preview().plan
	assert_equal(plan.cells.size(), 2, "what the stock pays")
	assert_equal(plan.skipped.values(), [CommandResult.Code.INSUFFICIENT_RESOURCES, CommandResult.Code.INSUFFICIENT_RESOURCES], "the rest")
	assert_equal(_scene.interface.road_tag.get_text(), "2 2 2", "cells, stone and skipped")
	_driver.touch(0, _screen(_origin + Vector2i(3, 0)), false)
	assert_equal(_paved().size(), 2, "built")
	assert_equal(simulation.get_amount(&"stone"), 0, "paid")


func test_asphalt_costs_by_the_batch() -> void:
	var simulation := _open()
	spawn(simulation, &"builder_workshop", 3)
	set_amount(simulation, &"stone", 10)
	set_amount(simulation, &"iron", 10)
	var cells := RoadPlan.line(_origin, _origin + Vector2i(4, 0), true)
	var plan := RoadPlan.make(simulation, &"asphalt", cells)
	assert_equal(plan.cost, {&"stone": 4, &"iron": 2} as Dictionary[StringName, int], "two batches for five cells")
	assert_ok(_scene.session.place_road(cells, &"asphalt"), "placed")
	var next := RoadPlan.make(simulation, &"asphalt", [_origin + Vector2i(0, 1)] as Array[Vector2i])
	assert_equal(next.cost, {} as Dictionary[StringName, int], "already paid cells are used first")
	var again := RoadPlan.make(simulation, &"asphalt", cells)
	assert_equal([again.cells.size(), again.unchanged.size()], [0, 5], "same road costs nothing")


func test_a_second_finger_cancels_the_line_and_zooms() -> void:
	_open()
	_scene.interface.open_road_tool()
	var zoom := _scene.camera.zoom.x
	_driver.touch(0, _screen(_origin), true)
	_driver.drag(0, _screen(_origin + Vector2i(3, 0)))
	var first := _screen(_origin + Vector2i(3, 0))
	_driver.touch(1, first + Vector2(100, 0), true)
	_driver.drag(1, first + Vector2(200, 0))
	_driver.touch(1, first + Vector2(200, 0), false)
	_driver.touch(0, first, false)
	assert_equal(_paved(), [] as Array[Vector2i], "nothing built")
	assert_true(_scene.camera.zoom.x > zoom, "pinch zoomed")
	assert_false(_scene.interface.road_tag.visible, "preview gone")


func test_the_move_button_pans_with_one_finger() -> void:
	_open()
	_scene.interface.open_road_tool()
	_scene.interface.road_bar.move_button.pressed.emit()
	assert_true(_scene.interface.road_bar.move_button.is_selected, "shown as active")
	var camera_position := _scene.camera.position
	var start := _screen(_origin)
	_driver.touch(0, start, true)
	_driver.drag(0, start + Vector2(120, 0))
	_driver.touch(0, start + Vector2(120, 0), false)
	assert_true(_scene.camera.position != camera_position, "view moved")
	assert_equal(_paved(), [] as Array[Vector2i], "nothing built")
	_scene.interface.road_bar.road_buttons[&"dirt"].pressed.emit()
	assert_equal(_scene.interface.road_bar.tool_id, &"dirt", "picking the road draws again")


func test_goods_on_the_way_are_shown_where_they_matter() -> void:
	var simulation := _open()
	var farm := spawn(simulation, &"farm")
	var cargo := CargoState.new()
	cargo.id = simulation.state.next_cargo_id
	simulation.state.next_cargo_id += 1
	cargo.from_building_id = farm.id
	cargo.resource_id = &"grain"
	cargo.amount = 7
	cargo.departure_ms = simulation.state.elapsed_ms
	cargo.arrival_ms = simulation.state.elapsed_ms + 40_000
	simulation.state.cargo.append(cargo)
	var interface := _scene.interface
	var stock := interface.hud.get_stat_text(&"food")
	interface.open_building(farm.id)
	var next := interface.building_panel.production_section.cargo
	assert_true(next.visible, "the producer shows the trip")
	assert_equal(next.stats.get_text(&"grain"), "40 s", "until it arrives")
	interface.open_building(spawn(simulation, &"warehouse").id)
	assert_equal(interface.building_panel.storage_section.cargo.stats.get_text(&"grain"), "+7", "at the storage")
	interface.open_resource(&"grain")
	assert_equal(interface.resource_panel.cargo.stats.get_text(&"grain"), "+7", "in the details")
	interface.open_resource(&"wood")
	assert_false(interface.resource_panel.cargo.visible, "nothing coming")
	interface.refresh()
	assert_equal(interface.hud.get_stat_text(&"food"), stock, "the top bar keeps the delivered stock")


func test_reach_follows_the_ghost_and_the_selected_service() -> void:
	var simulation := _open()
	var interface := _scene.interface
	interface.begin_placement(&"healer_hut")
	var cell := _scene.interaction.get_placement_cell()
	var expected := simulation.get_reach_preview(&"healer_hut", cell)
	assert_equal(_scene.reach_overlay.cells, expected["cells"], "ground is tinted")
	assert_equal(interface.placement_bar.reach_stat.get_value_text(), str(expected["people"]), "people are counted")
	_scene.interaction._move_ghost(cell + Vector2i(2, 0))
	assert_equal(_scene.reach_overlay.cells, simulation.get_reach_preview(&"healer_hut", cell + Vector2i(2, 0))["cells"], "it follows the ghost")
	interface.cancel_placement()
	assert_true(_scene.reach_overlay.cells.is_empty(), "gone with the ghost")
	assert_false(interface.placement_bar.reach_stat.visible, "count hidden")
	var house := spawn(simulation, &"house")
	var healer := spawn(simulation, &"healer_hut")
	healer.cell = house.cell + Vector2i(catalog.get_building(&"house").footprint.x + 1, 0)
	normalize(simulation)
	_scene.synchronize()
	interface.open_building(healer.id)
	assert_false(_scene.reach_overlay.cells.is_empty(), "shown for the selected service")
	assert_true(_scene.reach_overlay.houses.has(Rect2i(house.cell, catalog.get_building(&"house").footprint)), "served house is outlined")
	assert_false(interface.building_panel.service_section.stats.get_text(&"reach").is_empty(), "with its people")
	interface.close_panels()
	assert_true(_scene.reach_overlay.cells.is_empty(), "gone with the panel")
	interface.open_building(house.id)
	assert_true(_scene.reach_overlay.cells.is_empty(), "houses have no reach")


func test_reach_preview_stays_cheap_while_dragging() -> void:
	var simulation := _open()
	var street: Array[Vector2i] = []
	for cell in cells_near_campfire(catalog.map):
		if street.size() < 80 and simulation.check_road(cell, &"dirt").is_ok():
			street.append(cell)
	assert_ok(simulation.place_road(street, &"dirt"), "roads")
	for index in 8:
		spawn(simulation, &"house")
	_scene.synchronize()
	_scene.interface.begin_placement(&"bandstand")
	var start := _scene.interaction.get_placement_cell()
	var worst := 0
	var total := 0
	var reached := 0
	for step in 40:
		var cell := start + Vector2i(step % 8, step / 8)
		var before := Time.get_ticks_usec()
		_scene.interaction._move_ghost(cell)
		var spent := Time.get_ticks_usec() - before
		worst = maxi(worst, spent)
		total += spent
		reached = maxi(reached, _scene.reach_overlay.cells.size())
	var unchanged := Time.get_ticks_usec()
	for step in 100:
		_scene.update_reach()
	var idle := (Time.get_ticks_usec() - unchanged) / 100
	var asked := Time.get_ticks_usec()
	for step in 40:
		simulation.get_reach_preview(&"bandstand", start + Vector2i(step % 8, step / 8))
	print("PERF of which the reach query: average %.2f ms" % ((Time.get_ticks_usec() - asked) / 40000.0))
	print("PERF ghost move with reach over %d cells: average %.2f ms, worst %.2f ms; unchanged check %d us" % [reached, total / 40000.0, worst / 1000.0, idle])
	assert_true(total / 40 < 50_000, "a move stays under 50 ms")


func test_the_view_buttons_show_home_and_the_whole_island() -> void:
	_open()
	var camera := _scene.camera
	var zoom := camera.zoom.x
	_scene.interface.hud.view_buttons[Hud.ISLAND].pressed.emit()
	assert_equal(camera.zoom.x, camera.minimum_zoom, "farthest")
	var island := catalog.map.size
	for corner: Vector2 in [Vector2.ZERO, Vector2(island.x, 0), Vector2(island), Vector2(0, island.y)]:
		assert_true(camera.get_viewport_rect().grow(1.0).has_point(camera.world_to_screen(GridProjection.grid_to_screen(corner))), "%s is shown" % corner)
	_scene.interface.hud.view_buttons[Hud.HOME].pressed.emit()
	assert_equal(camera.zoom.x, zoom, "usual zoom")
	assert_equal(camera.position, GridProjection.cell_centre(catalog.map.campfire_cell), "at the campfire")


func test_the_panel_leaves_its_building_in_sight() -> void:
	var simulation := _open()
	var warehouse := spawn(simulation, &"warehouse")
	_scene.synchronize()
	var footprint := catalog.get_building(&"warehouse").footprint
	var middle := Vector2(warehouse.cell) + Vector2(footprint) / 2.0
	_scene.camera.focus_on(warehouse.cell)
	_scene.camera.pan_by_screen(Vector2(400, 0))
	_scene.interface.open_building(warehouse.id)
	var shown := _scene.camera.world_to_screen(GridProjection.grid_to_screen(middle))
	var half := (footprint.x + footprint.y) * GridProjection.HALF_TILE.x / 2.0 * _scene.camera.zoom.x
	assert_true(shown.x + half <= _scene.interface.get_free_width() + 1.0, "left of the panel")
	assert_true(shown.x - half >= -1.0, "on screen")


func test_a_large_ghost_starts_whole_and_the_view_follows_it_to_the_edge() -> void:
	_open()
	var camera := _scene.camera
	camera.zoom = Vector2(camera.maximum_zoom, camera.maximum_zoom)
	_scene.interface.begin_placement(&"warehouse")
	var ghost := _scene.interaction.get_ghost()
	var view := camera.get_viewport_rect()
	for corner in GridProjection.footprint_polygon(ghost.cell, ghost.footprint):
		assert_true(view.has_point(camera.world_to_screen(corner)), "corner %s in view" % corner)
	var grab := camera.world_to_screen(GridProjection.cell_centre(ghost.cell + ghost.footprint / 2))
	_driver.touch(0, grab, true)
	_driver.drag(0, Vector2(view.size.x - 5.0, view.size.y / 2.0))
	var before_position := camera.position
	var before_cell := _scene.interaction.get_placement_cell()
	for frame in 30:
		_scene.interaction.advance_edge_pan(1.0 / 60.0)
	assert_true(camera.position.x > before_position.x, "view pans towards the finger")
	assert_true(_scene.interaction.get_placement_cell() != before_cell, "the ghost comes along")
	_driver.touch(0, Vector2(view.size.x - 5.0, view.size.y / 2.0), false)
	var released := camera.position
	_scene.interaction.advance_edge_pan(1.0)
	assert_equal(camera.position, released, "stops on release")


func test_road_preview_stays_cheap_on_a_long_line() -> void:
	var simulation := _open()
	var street: Array[Vector2i] = []
	for cell in cells_near_campfire(catalog.map):
		if street.size() < 300 and simulation.check_road(cell, &"dirt").is_ok():
			street.append(cell)
	assert_ok(simulation.place_road(street, &"dirt"), "roads")
	var cells := RoadPlan.line(_origin - Vector2i(10, 0), _origin + Vector2i(19, 10), true)
	var before := Time.get_ticks_usec()
	for step in 40:
		RoadPlan.make(simulation, &"dirt", cells)
	var spent := (Time.get_ticks_usec() - before) / 40
	print("PERF road preview of %d cells over %d road cells: %.2f ms" % [cells.size(), street.size(), spent / 1000.0])
	assert_true(spent < 50_000, "a preview stays under 50 ms")
