class_name OfflineStrategy
extends SensibleStrategy

const SESSION_ACTIONS := 6
const ABSENCE_MS := 28_800_000

var _actions_this_session: int = 0


func get_id() -> String:
	return "offline"


func act() -> void:
	super()
	_actions_this_session += 1


func get_wait_ms() -> int:
	if _actions_this_session < SESSION_ACTIONS:
		return MINUTE_MS
	_actions_this_session = 0
	return ABSENCE_MS
