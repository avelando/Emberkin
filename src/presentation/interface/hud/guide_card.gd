class_name GuideCard
extends PanelContainer

signal follow_requested(route: Dictionary)
signal dismissed

var show_button: Button
var dismiss_button: Button
var step_id: StringName = &""
var _route: Dictionary = {}
var _icon: TextureRect
var _text: Label


func _init() -> void:
	theme_type_variation = EmberTheme.TOAST
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = UiMetrics.GUIDE_WIDTH
	visible = false
	var layout := UiBuild.row()
	add_child(layout)
	_icon = UiBuild.picture(UiMetrics.ICON_ACTION)
	layout.add_child(_icon)
	_text = UiBuild.label(&"", true)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layout.add_child(_text)
	show_button = UiBuild.icon_button(UiIcons.interface(&"locate"), EmberTheme.PRIMARY)
	show_button.pressed.connect(func() -> void: follow_requested.emit(_route))
	layout.add_child(show_button)
	dismiss_button = UiBuild.icon_button(UiIcons.interface(&"close"))
	dismiss_button.pressed.connect(func() -> void: dismissed.emit())
	layout.add_child(dismiss_button)


func show_step(step: Dictionary) -> void:
	if step.is_empty():
		step_id = &""
		visible = false
		return
	step_id = step["id"]
	_route = step["route"]
	_icon.texture = step["icon"]
	_text.text = UiText.translate("guide." + String(step_id))
	show_button.tooltip_text = UiText.translate("action.go")
	dismiss_button.tooltip_text = UiText.translate("guide.dismiss")
	visible = true


func get_text() -> String:
	return _text.text if visible else ""
