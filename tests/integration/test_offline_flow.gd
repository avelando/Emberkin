extends TestCase

const LIMIT_SECONDS := 28800
const START := 1000000

var _sandbox: SaveSandbox


func before_each() -> void:
	_sandbox = SaveSandbox.new()


func after_each() -> void:
	_sandbox.remove()


func _open_game(now_unix: int) -> int:
	var store := _sandbox.create_store()
	var loaded := store.load()
	var window := OfflineClock.compute(
		loaded.saved_at_unix, now_unix, LIMIT_SECONDS, loaded.last_trusted_unix
	)
	var simulation := FakeSimulation.new()
	simulation.state = loaded.state
	var summary := OfflineProgress.new().run(simulation, window.elapsed_ms)
	store.save(simulation.state, now_unix)
	return summary.elapsed_ms


func test_moving_the_clock_back_and_forth_pays_once() -> void:
	_sandbox.create_store().save(RichVillage.create(), START)
	assert_equal(_open_game(START + 3600), 3600000, "first return")
	assert_equal(_open_game(START), 0, "clock moved back")
	assert_equal(_open_game(START + 3600), 0, "clock moved forward again")
	assert_equal(_open_game(START - 500000), 0, "far in the past")
	assert_equal(_open_game(START + 3600), 0, "still nothing")
	assert_equal(_open_game(START + 3660), 60000, "only new time")


func test_limit_applies_and_the_excess_is_lost() -> void:
	_sandbox.create_store().save(RichVillage.create(), START)
	assert_equal(_open_game(START + 100000), LIMIT_SECONDS * 1000, "clamped")
	assert_equal(_open_game(START + 100000), 0, "excess is not paid later")
