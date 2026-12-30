class_name ToastArea
extends VBoxContainer

const MAXIMUM_TOASTS := 3
const LIFETIME_SECONDS := 4.0

var _panels: Array[PanelContainer] = []
var _remaining: Array[float] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func push(message: String) -> void:
	for index in _panels.size():
		if _get_message(index) == message:
			_remaining[index] = LIFETIME_SECONDS
			return
	if _panels.size() >= MAXIMUM_TOASTS:
		_remove(0)
	var panel := PanelContainer.new()
	panel.theme_type_variation = EmberTheme.TOAST
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiBuild.label(&"", true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = message
	panel.add_child(label)
	add_child(panel)
	_panels.append(panel)
	_remaining.append(LIFETIME_SECONDS)


func messages() -> PackedStringArray:
	var result: PackedStringArray = []
	for index in _panels.size():
		result.append(_get_message(index))
	return result


func clear() -> void:
	while not _panels.is_empty():
		_remove(0)


func advance(seconds: float) -> void:
	for index in range(_panels.size() - 1, -1, -1):
		_remaining[index] -= seconds
		if _remaining[index] <= 0.0:
			_remove(index)


func _process(delta: float) -> void:
	advance(delta)


func _get_message(index: int) -> String:
	return (_panels[index].get_child(0) as Label).text


func _remove(index: int) -> void:
	var panel := _panels[index]
	_panels.remove_at(index)
	_remaining.remove_at(index)
	remove_child(panel)
	panel.queue_free()
