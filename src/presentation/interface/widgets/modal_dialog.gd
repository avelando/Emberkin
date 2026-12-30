class_name ModalDialog
extends Control

var body: VBoxContainer
var buttons: HBoxContainer
var _title: Label
var _scroll: ScrollContainer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var shade := ColorRect.new()
	shade.color = UiPalette.SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = EmberTheme.DRAWER
	panel.custom_minimum_size.x = UiMetrics.DIALOG_WIDTH
	center.add_child(panel)
	var layout := UiBuild.column(UiMetrics.LARGE_GAP)
	panel.add_child(layout)
	_title = UiBuild.label(EmberTheme.TITLE, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(_scroll)
	body = UiBuild.column()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(body)
	buttons = UiBuild.row(UiMetrics.LARGE_GAP)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(buttons)
	body.minimum_size_changed.connect(_fit_body)
	resized.connect(_fit_body)


func set_title(text: String) -> void:
	_title.text = text


func get_title() -> String:
	return _title.text


func open() -> void:
	visible = true
	_fit_body()


func close() -> void:
	visible = false


func add_button(variation: StringName = &"") -> Button:
	var button := UiBuild.button(variation)
	button.custom_minimum_size.x = UiMetrics.TOUCH_TARGET * 2.5
	buttons.add_child(button)
	return button


func _fit_body() -> void:
	var limit := size.y * UiMetrics.DIALOG_BODY_HEIGHT_RATIO
	_scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, limit)
