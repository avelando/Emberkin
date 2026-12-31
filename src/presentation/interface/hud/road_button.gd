class_name RoadButton
extends Button

const MARKER := preload("res://assets/icons/ui/confirm.svg")

var is_selected := false
var is_locked := false
var _swatch: TextureRect
var _speed: HBoxContainer
var _cost: HBoxContainer


func _init(is_road: bool) -> void:
	custom_minimum_size = Vector2(UiMetrics.ROAD_WIDTH, UiMetrics.ROAD_HEIGHT) if is_road else Vector2(UiMetrics.ACTION_WIDTH, UiMetrics.TOUCH_TARGET)
	mouse_filter = Control.MOUSE_FILTER_PASS
	focus_mode = Control.FOCUS_NONE
	size_flags_vertical = Control.SIZE_SHRINK_END
	Motion.add_press_feedback(self)
	if not is_road:
		return
	var layout := UiBuild.column(UiMetrics.SMALL_GAP)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, UiMetrics.GAP)
	add_child(layout)
	_swatch = UiBuild.picture(UiMetrics.SWATCH_HEIGHT)
	_swatch.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	layout.add_child(_swatch)
	_speed = _line(layout)
	_cost = _line(layout)


func show_road(swatch: Texture2D, speed: String, cost: Array[Dictionary]) -> void:
	_swatch.texture = swatch
	var speed_parts: Array[Dictionary] = [{"icon": UiIcons.interface(&"speed"), "text": speed}]
	UiBuild.fill_pairs(_speed, speed_parts)
	UiBuild.fill_pairs(_cost, cost)


func set_selected(selected: bool) -> void:
	is_selected = selected
	theme_type_variation = EmberTheme.TAB_SELECTED if selected else EmberTheme.TAB
	queue_redraw()


func get_cost_text() -> String:
	var parts: PackedStringArray = []
	for child in _cost.get_children():
		if child is Label and child.visible:
			parts.append((child as Label).text)
	return " ".join(parts)


func _line(layout: VBoxContainer) -> HBoxContainer:
	var line := UiBuild.row(UiMetrics.SMALL_GAP)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(line)
	return line


func _draw() -> void:
	if not is_selected:
		return
	var side := float(UiMetrics.ICON_MARKER)
	draw_texture_rect(MARKER, Rect2(size.x - side, -side / 3.0, side, side), false)
