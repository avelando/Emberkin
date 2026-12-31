class_name PanelSection
extends PanelContainer

var layout: VBoxContainer
var _title_icon: TextureRect
var _title: Label


func _init() -> void:
	theme_type_variation = EmberTheme.CARD
	mouse_filter = Control.MOUSE_FILTER_PASS
	layout = UiBuild.column()
	add_child(layout)
	var title_row := UiBuild.row()
	layout.add_child(title_row)
	_title_icon = UiBuild.picture(UiMetrics.ICON_SMALL)
	title_row.add_child(_title_icon)
	_title = UiBuild.label(EmberTheme.HEADING, true)
	title_row.add_child(_title)


func set_heading(icon: StringName, text: String) -> void:
	_title_icon.texture = UiIcons.interface(icon)
	_title.text = text


func get_heading() -> String:
	return _title.text
