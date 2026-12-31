extends SceneTree

const SCENE := preload("res://src/presentation/village/village_scene.tscn")
const CATALOG := preload("res://data/catalog.tres")
const WARM_UP_FRAMES := 24
const PLAN: Array[Array] = [
	[&"house", 3], 	[&"farm", 1], [&"orchard", 1], [&"house", 1], [&"house", 2], [&"house", 0], [&"lumber_hut", 1],
	[&"sawmill", 2], [&"textile_workshop", 1], [&"builder_workshop", 2], [&"fishing_house", 1], [&"mine", 1],
]
const STAFF: Dictionary[StringName, int] = {
	&"farmer": 4, &"builder": 2, &"lumberjack": 2, &"weaver": 2, &"carpenter": 2, &"fisher": 2,
}
const SETTLING_MS := 5_000
const TIMED_FRAMES := 120
const FREE_CODES: Array[CommandResult.Code] = [
	CommandResult.Code.INSUFFICIENT_RESOURCES, CommandResult.Code.REQUIREMENT_NOT_MET, CommandResult.Code.MAX_COUNT_REACHED,
]

var _output: String


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			_output = argument.trim_prefix("--output=")
	if _output.is_empty():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_output)
	var session := VillageSession.new()
	session.configure(SessionClock.new(), SaveStore.new(_output.path_join("saves"), null, CATALOG), CATALOG, SettingsStore.new(_output.path_join("settings.cfg")))
	session.set_locale(SettingsStore.PORTUGUESE)
	root.add_child(session)
	var scene := SCENE.instantiate() as VillageScene
	scene.session = session
	root.add_child(scene)
	await _capture("start")
	_populate(session.simulation)
	for profession_id: StringName in STAFF:
		session.simulation.set_profession_count(profession_id, STAFF[profession_id])
	session.simulation.advance(SETTLING_MS)
	scene.synchronize()
	scene.director.place_everyone_again()
	await _capture("village")
	var house := _find_building(session.simulation.state, &"house")
	scene.camera.focus_on(house.cell)
	scene.camera.zoom_at(root.get_visible_rect().size / 2.0, 2.0)
	await _capture("inside")
	for definition_id: StringName in [&"farm", &"textile_workshop", &"sawmill", &"fishing_house"]:
		var workplace := _find_building(session.simulation.state, definition_id)
		scene.camera.focus_on(workplace.cell + CATALOG.get_building(definition_id).footprint / 2)
		scene.camera.zoom = Vector2(1.1, 1.1)
		await _capture("work_%s" % definition_id)
	for profession_id: StringName in STAFF:
		session.simulation.set_profession_count(profession_id, 0)
	for villager in session.simulation.state.villagers:
		villager.home_id = house.id
	scene.director.settings.rest_weight = 1000.0
	scene.director.place_everyone_again()
	scene.camera.focus_on(house.cell)
	scene.camera.zoom = Vector2(1.8, 1.8)
	await _capture("beds")
	scene.camera.zoom_at(root.get_visible_rect().size / 2.0, 0.001)
	await _capture("island")
	await _measure("island")
	scene.camera.zoom = Vector2(0.75, 0.75)
	scene.camera.focus_on(CATALOG.map.campfire_cell)
	await _measure("village")
	scene.interface.begin_placement(&"house")
	await _capture("placement")
	scene.interface.cancel_placement()
	scene.interface.open_building(house.id)
	await _capture("panel")
	scene.interface.open_panel(Hud.BUILD)
	await _capture("build")
	scene.interface.close_panels()
	for index in CATALOG.seasons.size():
		scene.map.set_season(CATALOG.seasons[index], true)
		await _capture("season_%d" % index)
	quit()


func _populate(simulation: VillageSimulation) -> void:
	var state := simulation.state
	for entry: Array in PLAN:
		var building := BuildingState.new()
		building.id = state.next_building_id
		state.next_building_id += 1
		building.definition_id = entry[0]
		building.level = entry[1]
		building.cell = _find_place(simulation, entry[0])
		if building.level == 0:
			building.construction = ConstructionState.new()
			building.construction.sequence = 1
			building.construction.target_level = 1
			building.construction.work_required = 90_000_000
			building.construction.work_done = 45_000_000
			building.construction.stages_consumed = 2
		state.buildings.append(building)
	for tree in state.trees:
		tree.growth_done = tree.growth_required * [100, 100, 100, 5, 30, 70][tree.id % 6] / 100


func _find_place(simulation: VillageSimulation, definition_id: StringName) -> Vector2i:
	var footprint := CATALOG.get_building(definition_id).footprint
	var cells: Array[Vector2i] = []
	for x in CATALOG.map.size.x:
		for y in CATALOG.map.size.y:
			cells.append(Vector2i(x, y))
	var target := CATALOG.map.campfire_cell - footprint / 2
	cells.sort_custom(func(first: Vector2i, second: Vector2i) -> bool:
		return (first - target).length_squared() < (second - target).length_squared()
	)
	for cell in cells:
		if _is_clear(simulation, definition_id, Rect2i(cell, footprint)):
			return cell
	return Vector2i.ZERO


func _is_clear(simulation: VillageSimulation, definition_id: StringName, rect: Rect2i) -> bool:
	for building in simulation.state.buildings:
		var other := CATALOG.get_building(building.definition_id)
		if Rect2i(building.cell, other.footprint).grow(1).intersects(rect):
			return false
	var refusal := simulation.check_placement(definition_id, rect.position)
	return refusal.is_ok() or refusal.code in FREE_CODES


func _find_building(state: VillageState, definition_id: StringName) -> BuildingState:
	for building in state.buildings:
		if building.definition_id == definition_id:
			return building
	return null


func _measure(title: String) -> void:
	var started := Time.get_ticks_usec()
	for frame in TIMED_FRAMES:
		await process_frame
	var total := (Time.get_ticks_usec() - started) / 1000.0 / TIMED_FRAMES
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var process_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	print("FRAME %s: %.1f ms, process %.1f ms, %d draw calls" % [title, total, process_ms, draws])


func _capture(title: String) -> void:
	for frame in WARM_UP_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_output.path_join(title + ".png"))
