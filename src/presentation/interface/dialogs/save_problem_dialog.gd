class_name SaveProblemDialog
extends ModalDialog

signal retry_chosen
signal new_village_chosen
signal quit_chosen

var retry_button: Button
var new_village_button: Button
var quit_button: Button
var _message: Label
var _problem: VillageSession.SaveProblem = VillageSession.SaveProblem.NONE
var _is_confirming: bool = false


func _init() -> void:
	super()
	_message = UiBuild.label(&"", true)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_message)
	quit_button = add_button()
	quit_button.pressed.connect(func() -> void: quit_chosen.emit())
	new_village_button = add_button(EmberTheme.DANGER)
	new_village_button.pressed.connect(_on_new_village_pressed)
	retry_button = add_button(EmberTheme.PRIMARY)
	retry_button.pressed.connect(func() -> void: retry_chosen.emit())
	for button: Button in [quit_button, new_village_button, retry_button]:
		button.custom_minimum_size.x = UiMetrics.TOUCH_TARGET
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func show_problem(problem: VillageSession.SaveProblem) -> void:
	_problem = problem
	_is_confirming = false
	refresh()
	open()


func refresh() -> void:
	var is_newer := _problem == VillageSession.SaveProblem.UNSUPPORTED_VERSION
	var prefix := "problem.version" if is_newer else "problem.corrupt"
	set_title(UiText.translate(prefix + ".title"))
	_message.text = UiText.translate(prefix + ".body")
	retry_button.text = UiText.translate("problem.retry")
	quit_button.text = UiText.translate("problem.quit")
	new_village_button.visible = not is_newer
	new_village_button.text = UiText.translate("problem.confirm_new" if _is_confirming else "problem.new_village")


func get_message() -> String:
	return _message.text


func _on_new_village_pressed() -> void:
	if _is_confirming:
		new_village_chosen.emit()
		return
	_is_confirming = true
	refresh()
