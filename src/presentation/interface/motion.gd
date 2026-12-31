class_name Motion
extends RefCounted

const PANEL_SECONDS := 0.18
const PRESS_SECONDS := 0.08
const COUNT_SECONDS := 0.4
const PRESS_SCALE := Vector2(0.94, 0.94)
const PANEL_SHIFT := 48.0

static var is_reduced: bool = false


static func add_press_feedback(button: BaseButton) -> void:
	button.button_down.connect(func() -> void: _scale(button, PRESS_SCALE))
	button.button_up.connect(func() -> void: _scale(button, Vector2.ONE))


static func reveal(node: Control, shift: Vector2) -> void:
	if is_reduced or not node.is_inside_tree():
		node.modulate.a = 1.0
		return
	node.modulate.a = 0.0
	var tween := node.create_tween().set_parallel()
	tween.tween_property(node, "modulate:a", 1.0, PANEL_SECONDS)
	if shift != Vector2.ZERO:
		var target := node.position
		node.position = target + shift
		tween.tween_property(node, "position", target, PANEL_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


static func _scale(button: BaseButton, target: Vector2) -> void:
	button.pivot_offset = button.size / 2.0
	if is_reduced or not button.is_inside_tree():
		button.scale = Vector2.ONE
		return
	button.create_tween().tween_property(button, "scale", target, PRESS_SECONDS)
