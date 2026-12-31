class_name SidePanel
extends PanelContainer

signal close_requested

var session: VillageSession
var body: VBoxContainer
var header: VBoxContainer
var close_button: Button
var back_button: Button
var footer: VBoxContainer
var _title: Label
var _scroll: ScrollContainer


func _init() -> void:
	theme_type_variation = EmberTheme.DRAWER
	mouse_filter = Control.MOUSE_FILTER_STOP
	var layout := UiBuild.column()
	add_child(layout)
	var title_row := UiBuild.row()
	layout.add_child(title_row)
	back_button = UiBuild.icon_button(UiIcons.interface(&"back"))
	back_button.visible = false
	title_row.add_child(back_button)
	_title = UiBuild.label(EmberTheme.TITLE, true)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_title)
	close_button = UiBuild.icon_button(UiIcons.interface(&"close"))
	close_button.pressed.connect(func() -> void: close_requested.emit())
	title_row.add_child(close_button)
	header = UiBuild.column()
	layout.add_child(header)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(_scroll)
	var gutter := MarginContainer.new()
	gutter.add_theme_constant_override(&"margin_right", UiMetrics.GAP)
	gutter.add_theme_constant_override(&"margin_bottom", UiMetrics.GAP)
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gutter.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(gutter)
	body = UiBuild.column(UiMetrics.GAP + UiMetrics.SMALL_GAP)
	gutter.add_child(body)
	footer = UiBuild.column()
	footer.visible = false
	layout.add_child(footer)


func bind(village_session: VillageSession) -> void:
	session = village_session


func refresh() -> void:
	close_button.tooltip_text = UiText.translate("panel.close")


func set_title(text: String) -> void:
	_title.text = text


func get_title() -> String:
	return _title.text


func scroll_to_top() -> void:
	_scroll.scroll_vertical = 0


func scroll_to_end() -> void:
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func can_refresh() -> bool:
	return session != null and session.simulation != null
