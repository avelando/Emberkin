extends TestCase


func _busy_simulation() -> FakeSimulation:
	var simulation := FakeSimulation.new()
	simulation.state.amounts = {&"food": 50, &"wood": 10, &"cloth": 3}
	simulation.schedule_change(&"food", 1000, -20)
	simulation.schedule_change(&"wood", 2000, 15)
	simulation.schedule_change(&"fiber", 3000, 4)
	simulation.schedule_change(&"cloth", 4000, 2)
	simulation.schedule_change(&"cloth", 5000, -2)
	simulation.schedule_event(SimulationEvent.Kind.CONSTRUCTION_COMPLETED, 1500, {"building_id": 3})
	simulation.schedule_event(SimulationEvent.Kind.VILLAGER_ARRIVED, 2500, {"villager_id": 16})
	simulation.schedule_event(SimulationEvent.Kind.VILLAGER_ARRIVED, 6500, {"villager_id": 17})
	simulation.schedule_event(SimulationEvent.Kind.SEASON_CHANGED, 3500)
	simulation.schedule_event(SimulationEvent.Kind.SEASON_CHANGED, 7500)
	simulation.schedule_event(SimulationEvent.Kind.RESOURCE_SHORTAGE, 4500, {"resource_id": &"food"})
	simulation.schedule_event(SimulationEvent.Kind.RESOURCE_SHORTAGE, 5500, {"resource_id": &"food"})
	simulation.schedule_event(SimulationEvent.Kind.RESOURCE_SHORTAGE, 5600, {"resource_id": &"firewood"})
	simulation.schedule_event(SimulationEvent.Kind.STORAGE_FULL, 8000, {"resource_id": &"wood"})
	simulation.schedule_event(SimulationEvent.Kind.RESOURCE_PRODUCED, 8100)
	return simulation


func test_summary_reports_what_happened() -> void:
	var summary := OfflineProgress.new(1000).run(_busy_simulation(), 9000)
	assert_equal(summary.elapsed_ms, 9000, "elapsed")
	assert_equal(summary.resource_differences, {&"food": -20, &"wood": 15, &"fiber": 4}, "differences")
	assert_equal(summary.constructions_completed.size(), 1, "one construction")
	assert_equal(summary.constructions_completed[0]["details"], {"building_id": 3}, "which one")
	assert_equal(summary.arrivals.size(), 2, "arrivals")
	assert_equal(summary.seasons_passed, 2, "seasons")
	assert_equal(summary.shortages.size(), 2, "shortages grouped")
	assert_equal(summary.shortages[0]["count"], 2, "food shortage repeated")
	assert_equal(summary.shortages[0]["first_at_ms"], 4500, "first occurrence")
	assert_equal(summary.shortages[0]["last_at_ms"], 5500, "last occurrence")
	assert_equal(summary.storage_full_notices.size(), 1, "storage full")


func test_time_is_advanced_in_slices() -> void:
	var simulation := FakeSimulation.new()
	OfflineProgress.new(400).run(simulation, 1000)
	assert_equal(simulation.advanced_deltas, [400, 400, 200] as Array[int], "slices")


func test_caller_can_step_between_frames() -> void:
	var simulation := FakeSimulation.new()
	var progress := OfflineProgress.new(500)
	progress.begin(simulation, 1200)
	assert_true(progress.step(), "more after the first slice")
	assert_true(progress.step(), "more after the second slice")
	assert_false(progress.step(), "done after the third")
	assert_false(progress.step(), "stays done")
	assert_equal(progress.finish().elapsed_ms, 1200, "elapsed")
	assert_true(progress.finish() == null, "a finished run cannot be read twice")


func test_signal_is_disconnected_afterwards() -> void:
	var simulation := FakeSimulation.new()
	var progress := OfflineProgress.new()
	progress.run(simulation, 1000)
	assert_equal(simulation.event_raised.get_connections().size(), 0, "after run")
	progress.begin(simulation, 1000)
	progress.begin(simulation, 1000)
	assert_equal(simulation.event_raised.get_connections().size(), 1, "one connection while running")
	progress.cancel()
	assert_equal(simulation.event_raised.get_connections().size(), 0, "after cancel")


func test_no_time_does_not_advance() -> void:
	for elapsed: int in [0, -50]:
		var simulation := FakeSimulation.new()
		var summary := OfflineProgress.new().run(simulation, elapsed)
		assert_equal(summary.elapsed_ms, 0, "elapsed")
		assert_true(simulation.advanced_deltas.is_empty(), "no advance")
		assert_true(summary.resource_differences.is_empty(), "no differences")
