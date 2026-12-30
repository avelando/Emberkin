extends TestCase

var gesture: TouchGesture
var driver: PointerDriver
var taps: Array[Vector2]
var drags: Array[Vector2]
var flings: Array[Vector2]
var factors: Array[float]
var claims: Array[String]


func before_each() -> void:
	driver = PointerDriver.new()
	gesture = TouchGesture.new()
	gesture.clock = driver.now
	taps = []
	drags = []
	flings = []
	factors = []
	claims = []
	gesture.tapped.connect(func(position: Vector2) -> void: taps.append(position))
	gesture.dragged.connect(func(delta: Vector2) -> void: drags.append(delta))
	gesture.flung.connect(func(velocity: Vector2) -> void: flings.append(velocity))
	gesture.pinched.connect(
		func(_before: Vector2, _after: Vector2, factor: float) -> void: factors.append(factor)
	)
	gesture.claim_started.connect(func(_position: Vector2) -> void: claims.append("start"))
	gesture.claim_moved.connect(func(_position: Vector2) -> void: claims.append("move"))
	gesture.claim_finished.connect(func(_position: Vector2) -> void: claims.append("finish"))


func test_small_quick_movement_is_a_tap() -> void:
	gesture.press(0, Vector2(100, 100))
	gesture.move(0, Vector2(105, 103))
	driver.now_ms += 200
	gesture.lift(0, Vector2(105, 103))
	assert_equal(taps, [Vector2(105, 103)] as Array[Vector2], "tap")
	assert_equal(drags.size(), 0, "no drag")


func test_long_press_is_neither_tap_nor_drag() -> void:
	gesture.press(0, Vector2(100, 100))
	driver.now_ms += 900
	gesture.lift(0, Vector2(100, 100))
	assert_equal(taps.size(), 0, "no tap")
	assert_equal(flings.size(), 0, "no fling")


func test_drag_past_threshold_moves_and_never_taps() -> void:
	gesture.press(0, Vector2(100, 100))
	driver.now_ms += 16
	gesture.move(0, Vector2(130, 100))
	driver.now_ms += 16
	gesture.move(0, Vector2(140, 110))
	gesture.move(0, Vector2(100, 100))
	gesture.lift(0, Vector2(100, 100))
	assert_equal(taps.size(), 0, "returning to the start is still a drag")
	assert_equal(drags[0], Vector2(30, 0), "first delta covers the whole movement")
	assert_equal(drags[1], Vector2(10, 10), "later deltas are incremental")


func test_fling_velocity_and_resting_finger() -> void:
	gesture.press(0, Vector2.ZERO)
	for step in range(1, 6):
		driver.now_ms += 20
		gesture.move(0, Vector2(step * 20, 0))
	gesture.lift(0, Vector2(100, 0))
	assert_true(flings[0].x > 800.0 and flings[0].x < 1200.0, "about a thousand pixels per second")
	gesture.press(0, Vector2.ZERO)
	driver.now_ms += 20
	gesture.move(0, Vector2(100, 0))
	driver.now_ms += 500
	gesture.lift(0, Vector2(100, 0))
	assert_equal(flings[1], Vector2.ZERO, "resting before release stops the fling")


func test_pinch_reports_factor_and_lifting_one_finger_does_not_jump() -> void:
	gesture.press(0, Vector2(100, 100))
	gesture.press(1, Vector2(200, 100))
	gesture.move(1, Vector2(300, 100))
	assert_equal(factors, [2.0] as Array[float], "span doubled")
	gesture.lift(0, Vector2(100, 100))
	assert_equal(drags.size(), 0, "no movement on lift")
	gesture.move(1, Vector2(305, 100))
	assert_equal(drags, [Vector2(5, 0)] as Array[Vector2], "remaining finger pans from where it is")
	gesture.lift(1, Vector2(305, 100))
	assert_equal(taps.size(), 0, "a pinch never taps")


func test_third_finger_is_ignored_until_it_joins_the_pair() -> void:
	gesture.press(0, Vector2(100, 100))
	gesture.press(1, Vector2(200, 100))
	gesture.press(2, Vector2(500, 500))
	gesture.move(2, Vector2(600, 500))
	assert_equal(factors.size(), 0, "third finger does not zoom")
	gesture.lift(0, Vector2(100, 100))
	gesture.move(2, Vector2(600, 500))
	assert_equal(factors, [1.0] as Array[float], "new pair starts without a jump")


func test_claimed_drag_goes_to_the_claimant() -> void:
	gesture.claim_check = func(position: Vector2) -> bool: return position.x < 50.0
	gesture.press(0, Vector2(10, 10))
	gesture.move(0, Vector2(80, 10))
	gesture.move(0, Vector2(90, 10))
	gesture.lift(0, Vector2(90, 10))
	assert_equal(claims, ["start", "move", "move", "finish"] as Array[String], "claim sequence")
	assert_equal(drags.size(), 0, "nothing pans")
	gesture.press(0, Vector2(10, 10))
	gesture.lift(0, Vector2(10, 10))
	assert_equal(taps.size(), 1, "a claimed press can still tap")


func test_second_finger_ends_a_claimed_drag() -> void:
	gesture.claim_check = func(_position: Vector2) -> bool: return true
	gesture.press(0, Vector2(10, 10))
	gesture.move(0, Vector2(80, 10))
	gesture.press(1, Vector2(200, 10))
	assert_equal(claims[-1], "finish", "claim released")
	assert_equal(gesture.phase, TouchGesture.Phase.PINCHING, "pinching")


func test_reset_and_repeated_press_clear_the_gesture() -> void:
	gesture.press(0, Vector2(10, 10))
	gesture.press(1, Vector2(200, 10))
	gesture.reset()
	gesture.move(0, Vector2(80, 10))
	gesture.lift(1, Vector2(200, 10))
	assert_equal(gesture.phase, TouchGesture.Phase.IDLE, "idle")
	assert_equal(drags.size() + taps.size() + factors.size(), 0, "stale events are ignored")
	gesture.press(0, Vector2(10, 10))
	gesture.press(0, Vector2(50, 50))
	gesture.lift(0, Vector2(50, 50))
	assert_equal(taps, [Vector2(50, 50)] as Array[Vector2], "a missed release does not become a pinch")
