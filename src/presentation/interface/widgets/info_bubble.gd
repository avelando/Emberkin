class_name InfoBubble
extends Control

const LIFETIME_SECONDS := 9.0

var panel: PanelContainer
var action_button: Button
var _title: Label
var _hint: Label
var _icon: TextureRect
var _action: Callable
var _anchor: Rect2
var _timer: Timer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	panel = PanelContainer.new()
	panel.theme_type_variation = EmberTheme.BUBBLE
	panel.custom_minimum_size.x = UiMetrics.BUBBLE_WIDTH
	add_child(panel)
	var layout := UiBuild.column()
	panel.add_child(layout)
	var header := UiBuild.row()
	layout.add_child(header)
	_icon = UiBuild.picture(UiMetrics.ICON_CHIP)
	header.add_child(_icon)
	_title = UiBuild.label(EmberTheme.HEADING)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_title)
	_hint = UiBuild.label(&"", true)
	_hint.custom_minimum_size.x = UiMetrics.BUBBLE_WIDTH - UiMetrics.LARGE_GAP * 3
	layout.add_child(_hint)
	action_button = UiBuild.icon_button(UiIcons.interface(&"locate"), EmberTheme.PRIMARY, false)
	action_button.pressed.connect(_run_action)
	layout.add_child(action_button)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(close)
	add_child(_timer)


func show_for(anchor: Control, entry: Dictionary, action: Callable) -> void:
	_action = action
	_title.text = entry.get("title", "")
	_hint.text = entry.get("hint", "")
	_icon.texture = entry.get("icon")
	action_button.visible = action.is_valid()
	action_button.text = entry.get("action_text", UiText.translate("action.go"))
	visible = true
	_anchor = anchor.get_global_rect()
	_settle()
	_settle.call_deferred()
	Motion.reveal(panel, Vector2.ZERO)
	if is_inside_tree():
		_timer.start(LIFETIME_SECONDS)


func close() -> void:
	visible = false


func get_title() -> String:
	return _title.text if visible else ""


func get_hint() -> String:
	return _hint.text if visible else ""


func _settle() -> void:
	panel.reset_size()
	_place(_anchor)


func _place(anchor: Rect2) -> void:
	var needed := panel.get_combined_minimum_size()
	var origin := anchor.position - global_position
	var margin := float(UiMetrics.SCREEN_MARGIN)
	var x := origin.x + anchor.size.x / 2.0 - needed.x / 2.0
	var y := origin.y + anchor.size.y + UiMetrics.GAP
	if y + needed.y > size.y - margin:
		y = origin.y - needed.y - UiMetrics.GAP
	panel.position = Vector2(
		clampf(x, margin, maxf(margin, size.x - needed.x - margin)),
		clampf(y, margin, maxf(margin, size.y - needed.y - margin)))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var press := event as InputEventMouseButton
	var touch := event as InputEventScreenTouch
	var position_pressed := Vector2.INF
	if press != null and press.pressed:
		position_pressed = press.position
	elif touch != null and touch.pressed:
		position_pressed = touch.position
	if position_pressed != Vector2.INF and not panel.get_global_rect().has_point(position_pressed):
		close()


func _run_action() -> void:
	close()
	if _action.is_valid():
		_action.call()
