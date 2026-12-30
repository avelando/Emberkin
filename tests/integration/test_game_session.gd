extends SessionTestCase


func test_first_boot_creates_and_saves_a_village() -> void:
	var session := start_session()
	assert_equal(session.status, VillageSession.Status.RUNNING, "status")
	assert_equal(session.simulation.state.villagers.size(), catalog.balance.initial_population, "population")
	assert_equal(stored().status, LoadResult.Status.LOADED, "saved immediately")
	assert_equal(stored().saved_at_unix, FakeClock.START_UNIX, "timestamp")


func test_real_time_advances_in_exact_milliseconds() -> void:
	var session := start_session()
	var total := 0
	for frame in 600:
		var step := 16 + int(frame % 3 != 0)
		clock.advance(step)
		session.tick()
		total += step
	assert_equal(session.simulation.state.elapsed_ms, total, "no drift")
	session.tick()
	assert_equal(session.simulation.state.elapsed_ms, total, "no time, no progress")


func test_boot_applies_offline_time_in_slices_and_saves() -> void:
	start_session()
	clock.sleep(3600)
	var session := new_session()
	var ratios: Array[float] = []
	var summaries: Array[OfflineSummary] = []
	session.catch_up_progressed.connect(func(ratio: float) -> void: ratios.append(ratio))
	session.absence_applied.connect(func(summary: OfflineSummary, _window: OfflineWindow) -> void: summaries.append(summary))
	session.start()
	assert_equal(session.status, VillageSession.Status.CATCHING_UP, "catching up")
	var frames := run_catch_up(session)
	assert_true(frames > 1, "spread over frames: %d" % frames)
	assert_equal(session.status, VillageSession.Status.RUNNING, "running")
	assert_equal(session.simulation.state.elapsed_ms, 3_600_000, "elapsed")
	assert_true(ratios.size() > 2 and ratios.back() == 1.0, "progress reported")
	assert_equal(summaries.size(), 1, "one summary")
	assert_equal(summaries[0].elapsed_ms, 3_600_000, "summary time")
	assert_equal(stored().saved_at_unix, clock.now_unix, "saved right after")
	assert_equal(stored().state.elapsed_ms, 3_600_000, "saved state")
	assert_valid(session.simulation, "invariants")


func test_offline_time_is_limited() -> void:
	start_session()
	clock.sleep(1_000_000)
	var session := start_session()
	run_catch_up(session)
	assert_equal(session.simulation.state.elapsed_ms, catalog.balance.offline_limit_seconds * 1000, "limit")
	assert_true(session.offline_window.was_clamped, "clamped")


func test_clock_rollback_pays_nothing_and_cannot_be_replayed() -> void:
	start_session()
	clock.sleep(600)
	run_catch_up(start_session())
	clock.sleep(-500)
	var rolled_back := start_session()
	assert_equal(rolled_back.status, VillageSession.Status.RUNNING, "nothing to apply")
	assert_true(rolled_back.offline_window.clock_went_backwards, "detected")
	assert_equal(rolled_back.simulation.state.elapsed_ms, 600_000, "no progress")
	clock.sleep(500)
	var restored := start_session()
	assert_equal(restored.simulation.state.elapsed_ms, 600_000, "no replay")
	clock.sleep(60)
	var later := start_session()
	run_catch_up(later)
	assert_equal(later.simulation.state.elapsed_ms, 660_000, "only new time")


func test_clock_rollback_while_playing_keeps_real_time() -> void:
	var session := start_session()
	clock.sleep(-5000)
	pass_time(session, 3000)
	assert_equal(session.simulation.state.elapsed_ms, 3000, "advances by ticks")


func test_autosave_follows_the_configured_interval() -> void:
	var session := start_session()
	var saves: Array[SaveResult] = []
	session.save_finished.connect(func(result: SaveResult) -> void: saves.append(result))
	var interval := catalog.balance.autosave_interval_seconds * 1000
	pass_time(session, interval - 1000)
	assert_equal(saves.size(), 0, "not yet")
	pass_time(session, 1000)
	assert_equal(saves.size(), 1, "autosaved")
	assert_equal(stored().state.elapsed_ms, interval, "stored progress")
	pass_time(session, interval)
	assert_equal(saves.size(), 2, "again")


func test_important_commands_save_at_once_and_small_ones_shortly_after() -> void:
	var session := start_session()
	var cell := find_free_cell(session.simulation, &"house")
	assert_ok(session.place_building(&"house", cell), "placed")
	assert_equal(stored().state.buildings.size(), 4, "saved with the house")
	assert_ok(session.set_profession_count(&"builder", 2), "assigned")
	assert_equal(_stored_builders(), 0, "delayed")
	pass_time(session, VillageSession.COMMAND_SAVE_DELAY_MS, 100)
	assert_equal(_stored_builders(), 2, "saved")


func test_pause_saves_and_resume_applies_the_absence() -> void:
	var session := start_session()
	pass_time(session, 5000)
	session.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_equal(stored().state.elapsed_ms, 5000, "saved on pause")
	clock.sleep(900)
	session.tick()
	assert_equal(session.simulation.state.elapsed_ms, 5000, "asleep")
	session.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	run_catch_up(session)
	assert_equal(session.simulation.state.elapsed_ms, 905_000, "absence applied")
	assert_equal(session.offline_summary.elapsed_ms, 900_000, "summary")
	assert_equal(stored().state.elapsed_ms, 905_000, "saved after")


func test_focus_loss_and_close_request_save() -> void:
	var session := start_session()
	pass_time(session, 2000)
	session.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_equal(stored().state.elapsed_ms, 2000, "focus loss")
	pass_time(session, 2000)
	session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_equal(stored().state.elapsed_ms, 4000, "close request")


func test_a_frame_gap_is_treated_as_an_absence() -> void:
	var session := start_session()
	clock.advance(600_000)
	session.tick()
	assert_equal(session.status, VillageSession.Status.CATCHING_UP, "sliced")
	run_catch_up(session)
	assert_equal(session.simulation.state.elapsed_ms, 600_000, "applied once")


func test_closing_while_catching_up_loses_nothing() -> void:
	start_session()
	clock.sleep(7200)
	var session := start_session()
	session.tick()
	session.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_equal(stored().state.elapsed_ms, 0, "old save untouched")
	assert_equal(stored().saved_at_unix, FakeClock.START_UNIX, "old timestamp")
	clock.sleep(100)
	session.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	run_catch_up(session)
	assert_equal(session.simulation.state.elapsed_ms, 7_300_000, "both absences")


func test_commands_are_refused_while_catching_up() -> void:
	start_session()
	clock.sleep(7200)
	var session := start_session()
	var result := session.set_profession_count(&"farmer", 1)
	assert_code(result, CommandResult.Code.NOT_ALLOWED, "busy")
	assert_equal(result.details["reason"], VillageSession.BUSY_REASON, "reason")


func test_corrupted_save_waits_for_the_player() -> void:
	sandbox.write("village.save", "not a village")
	var session := start_session()
	assert_equal(session.status, VillageSession.Status.NEEDS_DECISION, "waits")
	assert_equal(session.save_problem, VillageSession.SaveProblem.NO_VALID_SAVE, "problem")
	assert_true(session.simulation == null, "no village")
	pass_time(session, 60_000)
	session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_false(sandbox.has("village.save"), "nothing written")
	session.retry_load()
	assert_equal(session.status, VillageSession.Status.NEEDS_DECISION, "still waiting")
	var again := start_session()
	assert_equal(again.save_problem, VillageSession.SaveProblem.NO_VALID_SAVE, "next boot asks again")
	again.start_new_village()
	assert_equal(again.status, VillageSession.Status.RUNNING, "player chose")
	assert_equal(stored().status, LoadResult.Status.LOADED, "saved")
	assert_true(sandbox.has("village.save.corrupt"), "damaged file kept")


func test_newer_save_is_never_replaced() -> void:
	var text := SaveEnvelope.compose({}, 99, 10, 10)
	sandbox.write("village.save", text)
	var session := start_session()
	assert_equal(session.save_problem, VillageSession.SaveProblem.UNSUPPORTED_VERSION, "problem")
	session.start_new_village()
	assert_equal(session.status, VillageSession.Status.NEEDS_DECISION, "no new village")
	assert_equal(sandbox.read("village.save"), text, "untouched")


func test_backup_recovery_is_reported() -> void:
	var session := start_session()
	pass_time(session, 1000)
	session.save_now()
	sandbox.write("village.save", "damaged")
	var recovered := start_session()
	assert_true(recovered.was_recovered_from_backup, "flag")


func test_language_choice_persists() -> void:
	var session := start_session()
	session.set_locale(SettingsStore.PORTUGUESE)
	assert_equal(TranslationServer.get_locale(), "pt_BR", "applied")
	assert_equal(SettingsStore.new(settings_path()).load_locale(), "pt_BR", "stored")
	new_session().start()
	assert_equal(TranslationServer.get_locale(), "pt_BR", "restored on boot")


func _stored_builders() -> int:
	var count := 0
	for villager in stored().state.villagers:
		count += int(villager.profession_id == &"builder")
	return count
