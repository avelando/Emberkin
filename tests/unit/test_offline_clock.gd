extends TestCase


func test_forward_clock_counts_elapsed_time() -> void:
	var window := OfflineClock.compute(1000, 1600, 28800)
	assert_equal(window.elapsed_ms, 600000, "ten minutes")
	assert_false(window.was_clamped, "not clamped")
	assert_false(window.clock_went_backwards, "forward")


func test_same_second_gives_nothing() -> void:
	var window := OfflineClock.compute(1000, 1000, 28800)
	assert_equal(window.elapsed_ms, 0, "no time")
	assert_false(window.clock_went_backwards, "not backwards")


func test_limit_clamps() -> void:
	var exact := OfflineClock.compute(0, 100, 100)
	assert_false(exact.was_clamped, "exact limit is not clamped")
	var beyond := OfflineClock.compute(0, 101, 100)
	assert_true(beyond.was_clamped, "clamped")
	assert_equal(beyond.elapsed_ms, 100000, "limit")
	assert_equal(OfflineClock.compute(0, 50, -1).elapsed_ms, 0, "negative limit gives nothing")


func test_backward_clock_gives_nothing() -> void:
	var window := OfflineClock.compute(5000, 4000, 28800)
	assert_equal(window.elapsed_ms, 0, "no progress")
	assert_true(window.clock_went_backwards, "flagged")
	assert_false(window.was_clamped, "not clamped")


func test_only_time_beyond_the_trusted_mark_counts() -> void:
	var behind := OfflineClock.compute(1000, 5000, 28800, 9000)
	assert_equal(behind.elapsed_ms, 0, "before the mark")
	assert_true(behind.clock_went_backwards, "behind the mark")
	var beyond := OfflineClock.compute(1000, 9010, 28800, 9000)
	assert_equal(beyond.elapsed_ms, 10000, "only the part beyond the mark")
	assert_false(beyond.clock_went_backwards, "forward of the mark")
