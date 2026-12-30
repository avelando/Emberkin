class_name SessionTestCase
extends SimulationTestCase

var sandbox: SaveSandbox
var clock: FakeClock
var sessions: Array[VillageSession] = []
var interfaces: Array[ManagementInterface] = []
var quit_requests: int = 0


func before_each() -> void:
	sandbox = SaveSandbox.new()
	clock = FakeClock.new()
	TranslationServer.set_locale("en")


func after_each() -> void:
	for interface in interfaces:
		interface.free()
	for session in sessions:
		session.free()
	interfaces.clear()
	sessions.clear()
	sandbox.remove()
	TranslationServer.set_locale("en")


func settings_path() -> String:
	return sandbox.directory.path_join("settings.cfg")


func new_session() -> VillageSession:
	if not FileAccess.file_exists(settings_path()):
		SettingsStore.new(settings_path()).save_locale(SettingsStore.ENGLISH)
	var session := VillageSession.new()
	session.configure(clock, sandbox.create_store(null, catalog), catalog, SettingsStore.new(settings_path()))
	sessions.append(session)
	return session


func start_session() -> VillageSession:
	var session := new_session()
	session.start()
	return session


func run_catch_up(session: VillageSession) -> int:
	var frames := 0
	while session.status == VillageSession.Status.CATCHING_UP and frames < 10000:
		session.tick()
		frames += 1
	return frames


func pass_time(session: VillageSession, milliseconds: int, frame_ms: int = 1000) -> void:
	var remaining := milliseconds
	while remaining > 0:
		var step := mini(frame_ms, remaining)
		clock.advance(step)
		session.tick()
		remaining -= step


func stored() -> LoadResult:
	return sandbox.create_store(null, catalog).load()


func open_interface(session: VillageSession) -> ManagementInterface:
	var interface := ManagementInterface.new()
	interface.session = session
	interface.quit_action = func() -> void: quit_requests += 1
	(Engine.get_main_loop() as SceneTree).root.add_child(interface)
	interfaces.append(interface)
	interface.refresh()
	return interface
