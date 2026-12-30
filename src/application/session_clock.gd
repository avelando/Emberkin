class_name SessionClock
extends RefCounted


func unix_seconds() -> int:
	return int(Time.get_unix_time_from_system())


func ticks_ms() -> int:
	return Time.get_ticks_msec()


func random_seed() -> int:
	return randi()
