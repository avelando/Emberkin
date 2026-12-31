class_name IconStat
extends Button

enum State {
	NONE,
	MET,
	UNMET,
	WARNING,
	CRITICAL,
	INFO,
	CURRENT,
	FULL,
}

const MARKERS: Dictionary[State, Texture2D] = {
	State.MET: preload("res://assets/icons/ui/confirm.svg"),
	State.UNMET: preload("res://assets/icons/ui/cancel.svg"),
	State.WARNING: preload("res://assets/icons/ui/warning.svg"),
	State.CRITICAL: preload("res://assets/icons/ui/critical.svg"),
	State.INFO: preload("res://assets/icons/ui/info.svg"),
	State.CURRENT: preload("res://assets/icons/ui/locate.svg"),
	State.FULL: preload("res://assets/icons/ui/full.svg"),
}

var entry: Dictionary = {}
var state: State = State.NONE
var _is_stacked: bool = true
var _icon_width: int = UiMetrics.ICON_STAT
var _shown_number: float = 0.0
var _count_tween: Tween


func _init(is_stacked: bool = true, icon_width: int = UiMetrics.ICON_STAT, variation: StringName = EmberTheme.STAT) -> void:
	_is_stacked = is_stacked
	_icon_width = icon_width
	theme_type_variation = variation
	custom_minimum_size = Vector2(UiMetrics.STAT_WIDTH, UiMetrics.TOUCH_TARGET)
	mouse_filter = Control.MOUSE_FILTER_PASS
	focus_mode = Control.FOCUS_NONE
	Motion.add_press_feedback(self)
	pressed.connect(_explain)


func show_entry(data: Dictionary) -> void:
	var is_counting: bool = data.has("number") and entry.get("id") == data.get("id") and entry.has("number")
	entry = data
	if icon != data.get("icon"):
		UiBuild.set_icon(self, data.get("icon"), _icon_width, _is_stacked)
	var new_state: State = data.get("state", State.NONE)
	if new_state != state:
		state = new_state
		queue_redraw()
	if not data.has("number"):
		_apply_text(data.get("text", ""))
		return
	_count_to(data["number"], is_counting)


func get_value_text() -> String:
	return entry.get("text", "")


func _count_to(number: int, is_animated: bool) -> void:
	if _count_tween != null:
		_count_tween.kill()
	if not is_animated or Motion.is_reduced or not is_inside_tree() or roundi(_shown_number) == number:
		_set_number(number)
		return
	_count_tween = create_tween()
	_count_tween.tween_method(_set_number, _shown_number, float(number), Motion.COUNT_SECONDS)


func _set_number(value: float) -> void:
	_shown_number = value
	_apply_text(str(roundi(value)))


func _apply_text(value: String) -> void:
	if _is_stacked:
		UiBuild.caption(self, value)
	elif text != value:
		text = value


func _explain() -> void:
	if not entry.has("title"):
		return
	var node := get_parent()
	while node != null and not node.has_method(&"explain"):
		node = node.get_parent()
	if node != null:
		node.call(&"explain", self, entry)


func _draw() -> void:
	if not MARKERS.has(state):
		return
	var side := float(UiMetrics.ICON_MARKER)
	draw_texture_rect(MARKERS[state], Rect2(size.x - side - 2.0, 2.0, side, side), false)
