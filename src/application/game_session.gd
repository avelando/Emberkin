class_name VillageSession
extends Node

signal status_changed(status: Status)
signal village_opened(simulation: VillageSimulation)
signal catch_up_progressed(ratio: float)
signal absence_applied(summary: OfflineSummary, window: OfflineWindow)
signal event_raised(event: SimulationEvent)
signal command_finished(command: StringName, result: CommandResult)
signal save_finished(result: SaveResult)

enum Status {
	NOT_STARTED,
	NEEDS_DECISION,
	CATCHING_UP,
	RUNNING,
}

enum SaveProblem {
	NONE,
	NO_VALID_SAVE,
	UNSUPPORTED_VERSION,
}

const CATALOG_PATH := "res://data/catalog.tres"
const MILLISECONDS_PER_SECOND := 1000
const FRAME_GAP_LIMIT_MS := 5000
const CATCH_UP_SLICES_PER_FRAME := 8
const CATCH_UP_FRAME_BUDGET_MS := 8
const COMMAND_SAVE_DELAY_MS := 1500
const BUSY_REASON := "session_busy"

var catalog: GameCatalog
var simulation: VillageSimulation
var status: Status = Status.NOT_STARTED
var save_problem: SaveProblem = SaveProblem.NONE
var offline_summary: OfflineSummary
var offline_window: OfflineWindow
var was_recovered_from_backup: bool = false
var last_save_result: SaveResult

var _clock: SessionClock
var _store: SaveStore
var _settings: SettingsStore
var _progress: OfflineProgress
var _anchor_unix: int = 0
var _trusted_ms: int = 0
var _last_ticks_ms: int = 0
var _autosave_elapsed_ms: int = 0
var _command_save_due_ms: int = -1
var _catch_up_start_ms: int = 0
var _catch_up_total_ms: int = 0
var _is_in_background: bool = false
var _is_absence_pending: bool = false


func configure(
	clock: SessionClock,
	store: SaveStore,
	game_catalog: GameCatalog,
	settings: SettingsStore
) -> void:
	_clock = clock
	_store = store
	catalog = game_catalog
	_settings = settings


func start() -> void:
	if status != Status.NOT_STARTED:
		return
	_ensure_dependencies()
	TranslationServer.set_locale(_settings.load_locale())
	_open()


func retry_load() -> void:
	if status != Status.NEEDS_DECISION:
		return
	_open()


func start_new_village() -> void:
	if status != Status.NEEDS_DECISION or save_problem != SaveProblem.NO_VALID_SAVE:
		return
	save_problem = SaveProblem.NONE
	_begin_new_village()


func set_locale(locale: String) -> void:
	if not SettingsStore.LOCALES.has(locale):
		return
	_ensure_dependencies()
	_settings.save_locale(locale)
	TranslationServer.set_locale(locale)


func get_flag(key: StringName) -> bool:
	_ensure_dependencies()
	return _settings.load_flag(key)


func set_flag(key: StringName, value: bool) -> void:
	_ensure_dependencies()
	_settings.save_flag(key, value)


func tick() -> void:
	if status == Status.CATCHING_UP:
		_step_catch_up()
		return
	if status != Status.RUNNING or _is_in_background:
		return
	var now_ms := _clock.ticks_ms()
	var delta_ms := now_ms - _last_ticks_ms
	if delta_ms <= 0:
		return
	if delta_ms > FRAME_GAP_LIMIT_MS:
		_apply_absence()
		return
	_last_ticks_ms = now_ms
	_anchor_unix = _clock.unix_seconds()
	_trusted_ms = maxi(_trusted_ms + delta_ms, _anchor_unix * MILLISECONDS_PER_SECOND)
	simulation.advance(delta_ms)
	_autosave_elapsed_ms += delta_ms
	var is_autosave_due := (
		_autosave_elapsed_ms >= catalog.balance.autosave_interval_seconds * MILLISECONDS_PER_SECOND
	)
	var is_command_save_due := _command_save_due_ms >= 0 and now_ms >= _command_save_due_ms
	if is_autosave_due or is_command_save_due:
		save_now()


func save_now() -> SaveResult:
	if status != Status.RUNNING or simulation == null:
		return null
	_autosave_elapsed_ms = 0
	_command_save_due_ms = -1
	last_save_result = _store.save(simulation.state, _anchor_unix, _get_trusted_unix())
	save_finished.emit(last_save_result)
	return last_save_result


func flush() -> void:
	if status == Status.RUNNING:
		tick()
	save_now()


func enter_background() -> void:
	if _is_in_background:
		return
	flush()
	_is_in_background = true


func return_from_background() -> void:
	if not _is_in_background:
		return
	_is_in_background = false
	if status == Status.RUNNING:
		_apply_absence()
	elif status == Status.CATCHING_UP:
		_is_absence_pending = true


func set_profession_count(profession_id: StringName, count: int) -> CommandResult:
	return _run_command(&"set_profession_count", false, func() -> CommandResult:
		return simulation.set_profession_count(profession_id, count))


func place_building(definition_id: StringName, cell: Vector2i) -> CommandResult:
	return _run_command(&"place_building", true, func() -> CommandResult:
		return simulation.place_building(definition_id, cell))


func upgrade_building(building_id: int) -> CommandResult:
	return _run_command(&"upgrade_building", true, func() -> CommandResult:
		return simulation.upgrade_building(building_id))


func cancel_construction(building_id: int) -> CommandResult:
	return _run_command(&"cancel_construction", true, func() -> CommandResult:
		return simulation.cancel_construction(building_id))


func demolish_building(building_id: int) -> CommandResult:
	return _run_command(&"demolish_building", true, func() -> CommandResult:
		return simulation.demolish_building(building_id))


func set_building_enabled(building_id: int, enabled: bool) -> CommandResult:
	return _run_command(&"set_building_enabled", false, func() -> CommandResult:
		return simulation.set_building_enabled(building_id, enabled))


func collect_spot(spot_id: int) -> CommandResult:
	return _run_command(&"collect_spot", false, func() -> CommandResult:
		return simulation.collect_spot(spot_id))


func equip_style(villager_id: int, slot: StringName, value: int) -> CommandResult:
	return _run_command(&"equip_style", false, func() -> CommandResult:
		return simulation.equip_style(villager_id, slot, value))


func place_road(cells: Array[Vector2i], road_id: StringName) -> CommandResult:
	return _run_command(&"place_road", false, func() -> CommandResult:
		return simulation.place_road(cells, road_id))


func remove_road(cells: Array[Vector2i]) -> CommandResult:
	return _run_command(&"remove_road", false, func() -> CommandResult:
		return simulation.remove_road(cells))


func select_recipe(building_id: int, recipe_id: StringName) -> CommandResult:
	return _run_command(&"select_recipe", false, func() -> CommandResult:
		return simulation.select_recipe(building_id, recipe_id))


func set_protected_stock(resource_id: StringName, amount: int) -> CommandResult:
	return _run_command(&"set_protected_stock", false, func() -> CommandResult:
		return simulation.set_protected_stock(resource_id, amount))


func _process(_delta: float) -> void:
	tick()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			enter_background()
		NOTIFICATION_APPLICATION_RESUMED:
			return_from_background()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			flush()


func _ensure_dependencies() -> void:
	if catalog == null:
		catalog = load(CATALOG_PATH) as GameCatalog
	if _clock == null:
		_clock = SessionClock.new()
	if _store == null:
		_store = SaveStore.new(SaveStore.DEFAULT_DIRECTORY, null, catalog)
	if _settings == null:
		_settings = SettingsStore.new()


func _open() -> void:
	var loaded := _store.load()
	save_problem = SaveProblem.NONE
	match loaded.status:
		LoadResult.Status.NOTHING_SAVED:
			_begin_new_village()
		LoadResult.Status.LOADED:
			_resume_village(loaded)
		LoadResult.Status.NO_VALID_SAVE:
			_require_decision(SaveProblem.NO_VALID_SAVE)
		LoadResult.Status.UNSUPPORTED_VERSION:
			_require_decision(SaveProblem.UNSUPPORTED_VERSION)


func _require_decision(problem: SaveProblem) -> void:
	save_problem = problem
	status = Status.NEEDS_DECISION
	status_changed.emit(status)


func _begin_new_village() -> void:
	_attach(VillageSimulation.create_new(catalog, _clock.random_seed()))
	_anchor_unix = _clock.unix_seconds()
	_trusted_ms = _anchor_unix * MILLISECONDS_PER_SECOND
	_last_ticks_ms = _clock.ticks_ms()
	_set_status(Status.RUNNING)
	save_now()


func _resume_village(loaded: LoadResult) -> void:
	was_recovered_from_backup = loaded.source != LoadResult.Source.CURRENT
	_attach(VillageSimulation.restore(catalog, loaded.state))
	_anchor_unix = loaded.saved_at_unix
	_trusted_ms = loaded.last_trusted_unix * MILLISECONDS_PER_SECOND
	_apply_absence()


func _attach(new_simulation: VillageSimulation) -> void:
	simulation = new_simulation
	simulation.event_raised.connect(_on_simulation_event)
	village_opened.emit(simulation)


func _apply_absence() -> void:
	var now_unix := _clock.unix_seconds()
	offline_window = OfflineClock.compute(
		_anchor_unix,
		now_unix,
		catalog.balance.offline_limit_seconds,
		_get_trusted_unix()
	)
	_anchor_unix = now_unix
	_trusted_ms = maxi(_trusted_ms, now_unix * MILLISECONDS_PER_SECOND)
	_last_ticks_ms = _clock.ticks_ms()
	_catch_up_start_ms = simulation.state.elapsed_ms
	_catch_up_total_ms = offline_window.elapsed_ms
	_progress = OfflineProgress.new()
	_progress.begin(simulation, offline_window.elapsed_ms)
	if offline_window.elapsed_ms == 0:
		_finish_catch_up()
		return
	_set_status(Status.CATCHING_UP)
	catch_up_progressed.emit(0.0)


func _get_trusted_unix() -> int:
	return _trusted_ms / MILLISECONDS_PER_SECOND


func _step_catch_up() -> void:
	var started_ms := _clock.ticks_ms()
	var has_more := true
	for slice in CATCH_UP_SLICES_PER_FRAME:
		has_more = _progress.step()
		if not has_more or _clock.ticks_ms() - started_ms >= CATCH_UP_FRAME_BUDGET_MS:
			break
	var advanced_ms := simulation.state.elapsed_ms - _catch_up_start_ms
	catch_up_progressed.emit(float(advanced_ms) / float(_catch_up_total_ms))
	if not has_more:
		_finish_catch_up()


func _finish_catch_up() -> void:
	offline_summary = _progress.finish()
	_progress = null
	_set_status(Status.RUNNING)
	save_now()
	absence_applied.emit(offline_summary, offline_window)
	if _is_absence_pending:
		_is_absence_pending = false
		_apply_absence()


func _run_command(command: StringName, saves_immediately: bool, action: Callable) -> CommandResult:
	tick()
	if status != Status.RUNNING:
		var busy := CommandResult.failure(CommandResult.Code.NOT_ALLOWED, {"reason": BUSY_REASON})
		command_finished.emit(command, busy)
		return busy
	var result: CommandResult = action.call()
	if result.is_ok():
		if saves_immediately:
			save_now()
		elif _command_save_due_ms < 0:
			_command_save_due_ms = _clock.ticks_ms() + COMMAND_SAVE_DELAY_MS
	command_finished.emit(command, result)
	return result


func _set_status(new_status: Status) -> void:
	if status == new_status:
		return
	status = new_status
	status_changed.emit(status)


func _on_simulation_event(event: SimulationEvent) -> void:
	if status == Status.RUNNING:
		event_raised.emit(event)
