class_name PointerDriver
extends RefCounted

var now_ms := 1000


func now() -> int:
	return now_ms


func touch(index: int, position: Vector2, pressed: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	event.canceled = canceled
	push(event)


func drag(index: int, position: Vector2, elapsed_ms: int = 16) -> void:
	now_ms += elapsed_ms
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	push(event)


func tap(position: Vector2) -> void:
	touch(0, position, true)
	now_ms += 50
	touch(0, position, false)


func push(event: InputEvent) -> void:
	MapFixtures.scene_root().push_input(event, true)
