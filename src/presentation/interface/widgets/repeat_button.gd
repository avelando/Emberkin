class_name RepeatButton
extends Button

signal stepped

const INITIAL_DELAY_SECONDS := 0.45
const REPEAT_INTERVAL_SECONDS := 0.12

var _timer: Timer
var _has_repeated: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(UiMetrics.TOUCH_TARGET, UiMetrics.TOUCH_TARGET)
	mouse_filter = Control.MOUSE_FILTER_PASS
	focus_mode = Control.FOCUS_NONE
	add_theme_font_size_override(&"font_size", UiMetrics.STEP_SYMBOL_SIZE)
	_timer = Timer.new()
	add_child(_timer)
	_timer.timeout.connect(_on_timeout)
	button_down.connect(_on_button_down)
	button_up.connect(stop_repeating)
	pressed.connect(_on_pressed)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_SCROLL_BEGIN, NOTIFICATION_EXIT_TREE:
			stop_repeating()
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				stop_repeating()


func stop_repeating() -> void:
	if _timer != null:
		_timer.stop()


func _on_button_down() -> void:
	_has_repeated = false
	if is_inside_tree():
		_timer.start(INITIAL_DELAY_SECONDS)


func _on_pressed() -> void:
	if not _has_repeated:
		stepped.emit()


func _on_timeout() -> void:
	if disabled:
		stop_repeating()
		return
	_has_repeated = true
	stepped.emit()
	if not disabled:
		_timer.start(REPEAT_INTERVAL_SECONDS)
