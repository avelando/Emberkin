extends SceneTree

const SCENE := preload("res://src/presentation/village/village_scene.tscn")
const CATALOG := preload("res://data/catalog.tres")
const WARM_UP_FRAMES := 6
const PLAN: Array[Array] = [
	[&"farm", 1, Vector2i(17, 17)], [&"lumber_hut", 1, Vector2i(8, 9)], [&"textile_workshop", 1, Vector2i(6, 14)],
	[&"builder_workshop", 1, Vector2i(18, 7)], [&"house", 1, Vector2i(9, 18)], [&"house", 2, Vector2i(12, 18)],
	[&"house", 3, Vector2i(21, 13)], [&"house", 0, Vector2i(13, 8)],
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
	_populate(session.simulation.state)
	session.simulation.set_profession_count(&"farmer", 4)
	session.simulation.set_profession_count(&"builder", 2)
	scene.synchronize()
	await _capture("village")
	scene.interface.begin_placement(&"house")
	await _capture("placement")
	scene.interface.cancel_placement()
	scene.interface.open_building(3)
	await _capture("panel")
	scene.interface.open_panel(Hud.BUILD)
	await _capture("build")
	scene.interface.close_panels()
	for index in CATALOG.seasons.size():
		scene.map.set_season(CATALOG.seasons[index], true)
		await _capture("season_%d" % index)
	quit()


func _populate(state: VillageState) -> void:
	for entry: Array in PLAN:
		var building := BuildingState.new()
		building.id = state.next_building_id
		state.next_building_id += 1
		building.definition_id = entry[0]
		building.level = entry[1]
		building.cell = entry[2]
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


func _capture(title: String) -> void:
	for frame in WARM_UP_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_output.path_join(title + ".png"))
