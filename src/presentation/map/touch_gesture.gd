class_name TouchGesture
extends RefCounted

signal tapped(position: Vector2)
signal dragged(delta: Vector2)
signal flung(velocity: Vector2)
signal pinched(previous_centre: Vector2, centre: Vector2, factor: float)
signal claim_started(position: Vector2)
signal claim_moved(position: Vector2)
signal claim_finished(position: Vector2)
signal claim_cancelled

enum Phase {
	IDLE,
	PENDING,
	DRAGGING,
	CLAIMED,
	PINCHING,
}

const MINIMUM_PINCH_SPAN := 8.0
const MINIMUM_VELOCITY_SPAN_MS := 16
const MS_PER_SECOND := 1000.0

var tap_max_distance := 12.0
var tap_max_duration_ms := 350
var velocity_window_ms := 100
var claim_check := Callable()
var clock: Callable = Time.get_ticks_msec
var phase := Phase.IDLE

var _touches: Dictionary[int, Vector2] = {}
var _start_position: Vector2
var _start_ms: int
var _can_tap := false
var _is_claimable := false
var _samples: Array[Vector3] = []


func press(index: int, position: Vector2, allows_tap: bool = true) -> void:
	if _touches.has(index):
		reset()
	_touches[index] = position
	if _touches.size() == 1:
		phase = Phase.PENDING
		_start_position = position
		_start_ms = clock.call()
		_can_tap = allows_tap
		_is_claimable = claim_check.is_valid() and claim_check.call(position)
	elif _touches.size() == 2:
		if phase == Phase.CLAIMED:
			claim_cancelled.emit()
			claim_finished.emit(_touches.values()[0])
		phase = Phase.PINCHING


func move(index: int, position: Vector2) -> void:
	if not _touches.has(index):
		return
	var previous := _touches[index]
	match phase:
		Phase.PENDING:
			_touches[index] = position
			if position.distance_to(_start_position) > tap_max_distance:
				_begin_movement(position)
		Phase.DRAGGING:
			_touches[index] = position
			_record_sample(position)
			dragged.emit(position - previous)
		Phase.CLAIMED:
			_touches[index] = position
			claim_moved.emit(position)
		Phase.PINCHING:
			_move_pinch(index, position)


func lift(index: int, position: Vector2) -> void:
	if not _touches.has(index):
		return
	var finished_phase := phase
	_touches.erase(index)
	if not _touches.is_empty():
		if _touches.size() == 1:
			phase = Phase.DRAGGING
			_samples.clear()
			_record_sample(_touches.values()[0])
		return
	phase = Phase.IDLE
	match finished_phase:
		Phase.PENDING:
			var duration: int = clock.call() - _start_ms
			if _can_tap and duration <= tap_max_duration_ms:
				tapped.emit(position)
		Phase.DRAGGING:
			flung.emit(_release_velocity())
		Phase.CLAIMED:
			claim_finished.emit(position)


func reset() -> void:
	var was_claimed := phase == Phase.CLAIMED
	var last: Vector2 = _touches.values()[0] if not _touches.is_empty() else Vector2.ZERO
	_touches.clear()
	_samples.clear()
	phase = Phase.IDLE
	if was_claimed:
		claim_cancelled.emit()
		claim_finished.emit(last)


func _begin_movement(position: Vector2) -> void:
	if _is_claimable:
		phase = Phase.CLAIMED
		claim_started.emit(_start_position)
		claim_moved.emit(position)
		return
	phase = Phase.DRAGGING
	_samples = [Vector3(_start_position.x, _start_position.y, 0.0)]
	_record_sample(position)
	dragged.emit(position - _start_position)


func _move_pinch(index: int, position: Vector2) -> void:
	var pair := _touches.keys().slice(0, 2)
	var first_before := _touches[pair[0]]
	var second_before := _touches[pair[1]]
	_touches[index] = position
	if not pair.has(index):
		return
	var first := _touches[pair[0]]
	var second := _touches[pair[1]]
	var span_before := first_before.distance_to(second_before)
	var span := first.distance_to(second)
	var factor := 1.0
	if span_before >= MINIMUM_PINCH_SPAN and span >= MINIMUM_PINCH_SPAN:
		factor = span / span_before
	pinched.emit((first_before + second_before) / 2.0, (first + second) / 2.0, factor)


func _record_sample(position: Vector2) -> void:
	var now: int = clock.call()
	_samples.append(Vector3(position.x, position.y, now - _start_ms))
	_discard_old_samples(now)


func _discard_old_samples(now: int) -> void:
	var oldest := float(now - _start_ms - velocity_window_ms)
	while not _samples.is_empty() and _samples[0].z < oldest:
		_samples.remove_at(0)


func _release_velocity() -> Vector2:
	var now: int = clock.call()
	_discard_old_samples(now)
	if _samples.size() < 2:
		return Vector2.ZERO
	var first := _samples[0]
	var last: Vector3 = _samples[-1]
	var span_ms := maxf(now - _start_ms - first.z, MINIMUM_VELOCITY_SPAN_MS)
	return Vector2(last.x - first.x, last.y - first.y) * MS_PER_SECOND / span_ms
