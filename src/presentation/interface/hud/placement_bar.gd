class_name PlacementBar
extends PanelContainer

signal cancel_pressed
signal confirm_pressed

var cancel_button: Button
var confirm_button: Button
var definition_id: StringName = &""
var _prompt: Label


func _init() -> void:
	theme_type_variation = EmberTheme.HUD_CARD
	visible = false
	var layout := UiBuild.row(UiMetrics.LARGE_GAP)
	add_child(layout)
	_prompt = UiBuild.label(EmberTheme.HEADING)
	_prompt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	layout.add_child(_prompt)
	cancel_button = UiBuild.button()
	cancel_button.pressed.connect(func() -> void: cancel_pressed.emit())
	layout.add_child(cancel_button)
	confirm_button = UiBuild.button(EmberTheme.PRIMARY)
	confirm_button.pressed.connect(func() -> void: confirm_pressed.emit())
	layout.add_child(confirm_button)


func refresh(catalog: GameCatalog) -> void:
	if definition_id == &"":
		return
	_prompt.text = UiText.translate("placement.prompt", {"name": UiText.building_name(catalog, definition_id)})
	cancel_button.text = UiText.translate("placement.cancel")
	confirm_button.text = UiText.translate("placement.confirm")


func show_validity(is_valid: bool, reason: String) -> void:
	confirm_button.disabled = not is_valid
	if not is_valid:
		_prompt.text = reason


func get_prompt() -> String:
	return _prompt.text
