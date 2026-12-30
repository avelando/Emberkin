extends SceneTree

const Backdrop := preload("res://tests/visual/village_backdrop.gd")
const BASE_HEIGHT := 720.0
const SIZES: Dictionary[String, Vector2i] = {
	"base": Vector2i(1280, 720),
	"tall": Vector2i(2400, 1080),
}
const TALL_INSETS := Vector4(88, 0, 0, 30)
const SETTLE_FRAMES := 4

var _catalog: GameCatalog
var _output: String
var _only: String


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_catalog = load("res://data/catalog.tres") as GameCatalog
	_output = _read_option("--output=")
	_only = _read_option("--only=")
	if _output.is_empty():
		printerr("pass -- --output=<directory outside the repository>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_output)
	for size_name in SIZES:
		for locale in SettingsStore.LOCALES:
			await _render_set(size_name, locale)
	quit()


func _render_set(size_name: String, locale: String) -> void:
	var sandbox := SaveSandbox.new()
	var clock := FakeClock.new()
	var viewport := _create_viewport(SIZES[size_name])
	var session := _create_session(sandbox, clock, locale)
	session.start()
	_populate(session, clock)
	var interface := ManagementInterface.new()
	interface.session = session
	interface.quit_action = func() -> void: pass
	viewport.add_child(interface)
	interface.set_process(false)
	if size_name == "tall":
		interface.safe_area.apply_insets(TALL_INSETS)
	var prefix := "%s_%s_" % [size_name, locale]
	var farm := _find(session, &"farm")
	await _capture(viewport, prefix + "01_hud")
	interface.open_panel(Hud.POPULATION)
	await _capture(viewport, prefix + "02_population")
	interface.open_panel(Hud.BUILD)
	await _capture(viewport, prefix + "03_build")
	interface.build_panel.scroll_to_end()
	await _capture(viewport, prefix + "03_build_end")
	interface.open_building(farm.id)
	await _capture(viewport, prefix + "04_building")
	interface.building_panel.scroll_to_end()
	await _capture(viewport, prefix + "05_building_end")
	interface.open_panel(Hud.WORKS)
	await _capture(viewport, prefix + "06_works")
	interface.open_resource(&"wood")
	await _capture(viewport, prefix + "07_resource")
	interface.open_panel(Hud.SETTINGS)
	await _capture(viewport, prefix + "08_settings")
	interface.begin_placement(&"house")
	interface.confirm_placement(Vector2i(-3, -3))
	await _capture(viewport, prefix + "09_placement")
	interface.cancel_placement()
	interface.toasts.clear()
	interface.open_building(farm.id)
	interface.building_panel.demolish_button.pressed.emit()
	await _capture(viewport, prefix + "10_confirm")
	interface.confirm_dialog.close()
	interface.close_panels()
	session.enter_background()
	clock.sleep(5400)
	session.return_from_background()
	session.tick()
	await _capture(viewport, prefix + "11_catch_up")
	while session.status == VillageSession.Status.CATCHING_UP:
		session.tick()
	await _capture(viewport, prefix + "12_summary")
	interface.summary_dialog.close()
	await _capture(viewport, prefix + "13_after_absence")
	viewport.free()
	session.free()
	sandbox.remove()
	sandbox.write("village.save", "damaged")
	await _render_problem(sandbox, locale, size_name, prefix)
	sandbox.remove()


func _render_problem(sandbox: SaveSandbox, locale: String, size_name: String, prefix: String) -> void:
	var viewport := _create_viewport(SIZES[size_name])
	var session := _create_session(sandbox, FakeClock.new(), locale)
	var interface := ManagementInterface.new()
	interface.session = session
	viewport.add_child(interface)
	await _capture(viewport, prefix + "14_problem")
	viewport.free()
	session.free()


func _create_session(sandbox: SaveSandbox, clock: FakeClock, locale: String) -> VillageSession:
	var settings := SettingsStore.new(sandbox.directory.path_join("settings.cfg"))
	settings.save_locale(locale)
	var session := VillageSession.new()
	session.configure(clock, sandbox.create_store(null, _catalog), _catalog, settings)
	TranslationServer.set_locale(locale)
	return session


func _create_viewport(pixels: Vector2i) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = pixels
	var logical := Vector2(pixels) * BASE_HEIGHT / float(pixels.y)
	viewport.size_2d_override = Vector2i(logical)
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var backdrop := Backdrop.new()
	backdrop.view_size = logical
	viewport.add_child(backdrop)
	return viewport


func _populate(session: VillageSession, clock: FakeClock) -> void:
	var simulation := session.simulation
	for definition_id: StringName in [&"farm", &"lumber_hut"]:
		var cell := _free_cell(simulation, definition_id)
		var building := BuildingState.new()
		building.id = simulation.state.next_building_id
		simulation.state.next_building_id += 1
		building.definition_id = definition_id
		building.cell = cell
		building.level = 1
		simulation.state.buildings.append(building)
	simulation.state.amounts[&"wood"] = 140
	simulation.state.amounts[&"grain"] = 42
	session.set_profession_count(&"farmer", 4)
	session.set_profession_count(&"lumberjack", 3)
	session.set_profession_count(&"builder", 2)
	session.place_building(&"house", _free_cell(simulation, &"house"))
	session.place_building(&"house", _free_cell(simulation, &"house"))
	for second in 20:
		clock.advance(1000)
		session.tick()


func _free_cell(simulation: VillageSimulation, definition_id: StringName) -> Vector2i:
	var blocked := [CommandResult.Code.OUT_OF_BOUNDS, CommandResult.Code.OVERLAPS_BUILDING, CommandResult.Code.BLOCKED_TERRAIN]
	for y in range(5, _catalog.map.size.y):
		for x in range(5, _catalog.map.size.x):
			if not blocked.has(simulation.check_placement(definition_id, Vector2i(x, y)).code):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _find(session: VillageSession, definition_id: StringName) -> BuildingState:
	for building in session.simulation.state.buildings:
		if building.definition_id == definition_id:
			return building
	return null


func _capture(viewport: SubViewport, file_name: String) -> void:
	if not _only.is_empty() and not file_name.contains(_only):
		return
	for frame in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png(_output.path_join(file_name + ".png"))


func _read_option(prefix: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.trim_prefix(prefix)
	return ""
