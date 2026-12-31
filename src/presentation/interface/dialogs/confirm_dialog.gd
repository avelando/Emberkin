class_name ConfirmDialog
extends ModalDialog

var keep_button: Button
var accept_button: Button
var _lines: VBoxContainer
var _action: Callable


func _init() -> void:
	super()
	_lines = UiBuild.column()
	body.add_child(_lines)
	keep_button = add_button()
	UiBuild.set_icon(keep_button, UiIcons.interface(&"back"), UiMetrics.ICON_STAT, false)
	keep_button.pressed.connect(close)
	accept_button = add_button(EmberTheme.DANGER)
	UiBuild.set_icon(accept_button, UiIcons.interface(&"confirm"), UiMetrics.ICON_STAT, false)
	accept_button.pressed.connect(_accept)


func ask(title: String, lines: PackedStringArray, accept_text: String, action: Callable) -> void:
	_action = action
	set_title(title)
	UiBuild.set_lines(_lines, lines, &"")
	keep_button.text = UiText.translate("confirm.keep")
	accept_button.text = accept_text
	open()


func get_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for child: Label in _lines.get_children():
		if child.visible:
			lines.append(child.text)
	return lines


func _accept() -> void:
	close()
	if _action.is_valid():
		_action.call()
