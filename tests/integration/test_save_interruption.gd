extends TestCase

var _sandbox: SaveSandbox


func before_each() -> void:
	_sandbox = SaveSandbox.new()


func after_each() -> void:
	_sandbox.remove()


func _village(marker: int) -> VillageState:
	var state := RichVillage.create()
	state.elapsed_ms = marker
	return state


func _interrupt_at(step: SaveStore.Step, previous_saves: int) -> bool:
	_sandbox.remove()
	var store := _sandbox.create_store()
	for marker in previous_saves:
		store.save(_village(marker + 1), 1000 + marker)
	var reached: Array[bool] = [false]
	store.step_gate = func(completed: SaveStore.Step) -> bool:
		if completed != step:
			return true
		reached[0] = true
		return false
	var result := store.save(_village(previous_saves + 1), 2000)
	if reached[0]:
		assert_equal(result.status, SaveResult.Status.INTERRUPTED, "interrupted")
	return reached[0]


func _assert_recoverable(previous_saves: int, label: String) -> void:
	var store := _sandbox.create_store()
	var loaded := store.load()
	var newest := previous_saves + 1
	if previous_saves == 0:
		assert_true(loaded.is_ok() and loaded.state.elapsed_ms == newest, label + ": first save")
	else:
		assert_true(loaded.is_ok(), label + ": loadable")
		assert_true(
			loaded.state.elapsed_ms == newest or loaded.state.elapsed_ms == previous_saves,
			label + ": newest or previous"
		)
	assert_true(loaded.rejections.is_empty(), label + ": no corrupt file")
	assert_true(store.save(_village(100), 3000).is_ok(), label + ": next save works")
	assert_equal(store.load().state.elapsed_ms, 100, label + ": next save loads")


func test_interruption_after_every_step() -> void:
	var reached_steps := {}
	for previous_saves: int in [0, 1, 2, 3, 4]:
		for step: int in SaveStore.Step.values():
			if _interrupt_at(step, previous_saves):
				reached_steps[step] = true
				_assert_recoverable(previous_saves, "step %d after %d" % [step, previous_saves])
	var expected := SaveStore.Step.values()
	expected.erase(SaveStore.Step.LEFTOVER_PROMOTED)
	for step: int in expected:
		assert_true(reached_steps.has(step), "step %d was exercised" % step)


func test_interruption_during_the_temporary_write() -> void:
	for previous_saves: int in [1, 3]:
		_interrupt_at(SaveStore.Step.TEMPORARY_WRITTEN, previous_saves)
		var bytes := _sandbox.read_bytes("village.save.tmp")
		_sandbox.write_bytes("village.save.tmp", bytes.slice(0, 40))
		var loaded := _sandbox.create_store().load()
		assert_equal(loaded.state.elapsed_ms, previous_saves, "previous save")
		assert_true(_sandbox.has("village.save.tmp.corrupt"), "partial file kept aside")


func test_leftover_temporary_is_the_last_resort() -> void:
	_interrupt_at(SaveStore.Step.TEMPORARY_VERIFIED, 0)
	var loaded := _sandbox.create_store().load()
	assert_equal(loaded.source, LoadResult.Source.TEMPORARY, "temporary")
	assert_equal(loaded.state.elapsed_ms, 1, "state")


func test_only_save_in_temporary_survives_an_interrupted_promotion() -> void:
	_interrupt_at(SaveStore.Step.TEMPORARY_VERIFIED, 0)
	var store := _sandbox.create_store()
	store.step_gate = func(completed: SaveStore.Step) -> bool:
		return completed != SaveStore.Step.LEFTOVER_PROMOTED
	assert_equal(store.save(_village(2), 3000).status, SaveResult.Status.INTERRUPTED, "stopped")
	var loaded := _sandbox.create_store().load()
	assert_equal(loaded.source, LoadResult.Source.CURRENT, "promoted before being overwritten")
	assert_equal(loaded.state.elapsed_ms, 1, "state")


func test_sources_after_interrupted_rotation() -> void:
	_interrupt_at(SaveStore.Step.CURRENT_ROTATED, 2)
	var loaded := _sandbox.create_store().load()
	assert_equal(loaded.source, LoadResult.Source.BACKUP_1, "backup before temporary")
	assert_equal(loaded.state.elapsed_ms, 2, "previous state")
	assert_equal(loaded.last_trusted_unix, 2000, "mark from the temporary file")
