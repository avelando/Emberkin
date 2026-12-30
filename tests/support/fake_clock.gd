class_name FakeClock
extends SessionClock

const START_UNIX := 1_000_000

var now_unix: int = START_UNIX
var now_ms: int = 5000
var seed_value: int = 7
var _spare_ms: int = 0


func unix_seconds() -> int:
	return now_unix


func ticks_ms() -> int:
	return now_ms


func random_seed() -> int:
	return seed_value


func advance(milliseconds: int) -> void:
	now_ms += milliseconds
	_spare_ms += milliseconds
	now_unix += _spare_ms / 1000
	_spare_ms %= 1000


func sleep(seconds: int) -> void:
	now_unix += seconds
