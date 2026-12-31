extends SceneTree

const SCENE := preload("res://src/presentation/village/village_scene.tscn")
const BASE_HEIGHT := 720.0
const SIZES: Dictionary[String, Vector2i] = {
	"base": Vector2i(1280, 720),
	"tall": Vector2i(2400, 1080),
	"small": Vector2i(960, 540),
}
const SETTLE_FRAMES := 6
const STROKE := Vector2i(5, 3)

var _catalog: GameCatalog
var _output: String
var _only: String
var _viewport: SubViewport
var _scene: VillageScene
var _prefix: String


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_catalog = load("res://data/catalog.tres") as GameCatalog
	_output = _read_option("--output=")
	_only = _read_option("--only=")
	var sizes := _read_option("--sizes=")
	var locale := _read_option("--locale=")
	if _output.is_empty():
		printerr("pass -- --output=<directory outside the repository>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_output)
	Motion.is_reduced = true
	for size_name: String in SIZES:
		if sizes.is_empty() or sizes.split(",").has(size_name):
			await _render(size_name, locale if not locale.is_empty() else "pt_BR")
	quit()


func _render(size_name: String, locale: String) -> void:
	var sandbox := SaveSandbox.new()
	var clock := FakeClock.new()
	var settings := SettingsStore.new(sandbox.directory.path_join("settings.cfg"))
	settings.save_locale(locale)
	var session := VillageSession.new()
	session.configure(clock, sandbox.create_store(null, _catalog), _catalog, settings)
	TranslationServer.set_locale(locale)
	_viewport = _create_viewport(SIZES[size_name])
	session.start()
	session.set_flag(SettingsPanel.REDUCED_MOTION, true)
	session.set_flag(SettingsPanel.GUIDE_DISMISSED, true)
	_scene = SCENE.instantiate() as VillageScene
	_scene.session = session
	_viewport.add_child(_scene)
	_prefix = "%s_%s_" % [size_name, locale]
	await _render_roads(session)
	await _render_places(session)
	_viewport.free()
	session.free()
	sandbox.remove()


func _render_roads(session: VillageSession) -> void:
	var simulation := session.simulation
	var interface := _scene.interface
	var origin := _open_area(simulation)
	_scene.camera.focus_on(origin + STROKE / 2)
	interface.open_road_tool()
	await _capture("road_00_bar_locked")
	interface.road_bar.road_buttons[&"asphalt"].pressed.emit()
	await _capture("road_01_locked_details")
	interface.bubble.close()
	_stand(simulation, &"builder_workshop", 3, origin + Vector2i(7, 4))
	simulation.state.amounts[&"stone"] = 40
	simulation.state.amounts[&"iron"] = 10
	_scene.synchronize()
	interface.refresh()
	var row := 0
	for road_id: StringName in [&"dirt", &"stone", &"asphalt"]:
		interface.select_road_tool(road_id)
		var from := origin + Vector2i(0, row)
		_drag(from, from + Vector2i(STROKE.x, 0))
		await _capture("road_02_preview_%s" % road_id)
		_release(from + Vector2i(STROKE.x, 0))
		row += 2
	interface.select_road_tool(&"stone")
	simulation.state.amounts[&"stone"] = 2
	_drag(origin + Vector2i(1, 6), origin + Vector2i(8, 4))
	await _capture("road_03_skipped")
	_release(origin + Vector2i(8, 4))
	await _capture("road_04_skipped_after")
	interface.select_road_tool(RoadPlan.ERASER)
	_drag(origin + Vector2i(1, 0), origin + Vector2i(3, 4))
	await _capture("road_05_erasing")
	_release(origin + Vector2i(3, 4))
	await _capture("road_06_erased")
	interface.set_road_moving(true)
	await _capture("road_07_move")
	interface.close_road_tool()


func _render_places(session: VillageSession) -> void:
	var simulation := session.simulation
	var interface := _scene.interface
	var campfire := simulation.catalog.map.campfire_cell
	for index in 3:
		_stand(simulation, &"house", 1, campfire + Vector2i(-6 + index * 4, 8))
	var farm := _stand(simulation, &"farm", 1, campfire + Vector2i(-9, -4))
	var warehouse := _stand(simulation, &"warehouse", 1, campfire + Vector2i(8, -6))
	var healer := _stand(simulation, &"healer_hut", 1, campfire + Vector2i(4, 9))
	session.set_profession_count(&"healer", 1)
	session.set_profession_count(&"farmer", 3)
	for resource_id: StringName in [&"grain", &"wood"]:
		var cargo := CargoState.new()
		cargo.id = simulation.state.next_cargo_id
		simulation.state.next_cargo_id += 1
		cargo.from_building_id = farm.id
		cargo.to_building_id = warehouse.id
		cargo.resource_id = resource_id
		cargo.amount = 7
		cargo.departure_ms = simulation.state.elapsed_ms
		cargo.arrival_ms = simulation.state.elapsed_ms + 40_000
		simulation.state.cargo.append(cargo)
	_scene.synchronize()
	_scene.show_view(Hud.HOME)
	interface.refresh()
	await _capture("view_00_home")
	interface.hud.view_buttons[Hud.ISLAND].pressed.emit()
	await _capture("view_01_island")
	_scene.show_view(Hud.HOME)
	interface.begin_placement(&"healer_hut")
	await _capture("reach_00_placing")
	interface.cancel_placement()
	interface.begin_placement(&"warehouse")
	await _capture("placement_large")
	interface.cancel_placement()
	interface.open_building(healer.id)
	await _capture("reach_01_selected")
	interface.building_panel.scroll_to_end()
	await _capture("reach_02_selected_end")
	interface.open_building(warehouse.id)
	await _capture("way_00_storage")
	interface.open_building(farm.id)
	for frame in SETTLE_FRAMES:
		await process_frame
	interface.building_panel._scroll.ensure_control_visible(interface.building_panel.production_section.cargo)
	await _capture("way_01_producer")
	interface.open_resource(&"grain")
	await _capture("way_02_resource")
	interface.close_panels()


func _drag(from: Vector2i, to: Vector2i) -> void:
	_scene.interaction._start_stroke(from)
	_scene.interaction._extend_stroke(GridProjection.cell_centre(to))


func _release(to: Vector2i) -> void:
	_scene.interaction._release_stroke(GridProjection.cell_centre(to))


func _stand(simulation: VillageSimulation, definition_id: StringName, level: int, near: Vector2i) -> BuildingState:
	var building := BuildingState.new()
	building.id = simulation.state.next_building_id
	simulation.state.next_building_id += 1
	building.definition_id = definition_id
	building.cell = _free_cell(simulation, definition_id, near)
	building.level = level
	simulation.state.buildings.append(building)
	return building


func _free_cell(simulation: VillageSimulation, definition_id: StringName, near: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var blocked := [CommandResult.Code.OUT_OF_BOUNDS, CommandResult.Code.OVERLAPS_BUILDING, CommandResult.Code.BLOCKED_TERRAIN]
	for y in _catalog.map.size.y:
		for x in _catalog.map.size.x:
			var cell := Vector2i(x, y)
			if cell.distance_squared_to(near) < best.distance_squared_to(near) or best.x < 0:
				if not blocked.has(simulation.check_placement(definition_id, cell).code):
					best = cell
	return best


func _open_area(simulation: VillageSimulation) -> Vector2i:
	var middle := simulation.catalog.map.campfire_cell
	var best := middle
	var closest := INF
	for y in simulation.catalog.map.size.y:
		for x in simulation.catalog.map.size.x:
			var cell := Vector2i(x, y)
			var distance := float(cell.distance_squared_to(middle))
			if distance >= closest:
				continue
			var is_open := true
			for column in STROKE.x + 1:
				for line in 7:
					is_open = is_open and simulation.check_road(cell + Vector2i(column, line), &"dirt").is_ok()
			if is_open:
				closest = distance
				best = cell
	return best


func _create_viewport(pixels: Vector2i) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = pixels
	viewport.size_2d_override = Vector2i(Vector2(pixels) * BASE_HEIGHT / float(pixels.y))
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	return viewport


func _capture(file_name: String) -> void:
	if not _only.is_empty() and not file_name.contains(_only):
		return
	for frame in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	_viewport.get_texture().get_image().save_png(_output.path_join(_prefix + file_name + ".png"))


func _read_option(prefix: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.trim_prefix(prefix)
	return ""
