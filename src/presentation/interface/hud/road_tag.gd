class_name RoadTag
extends PanelContainer

var entries: HBoxContainer
var _reason: Label
var _anchor: Vector2


func _init() -> void:
	theme_type_variation = EmberTheme.HUD_CARD
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var layout := UiBuild.column(UiMetrics.SMALL_GAP)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	entries = UiBuild.row(UiMetrics.GAP)
	entries.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entries.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(entries)
	_reason = UiBuild.label(EmberTheme.WARNING)
	_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(_reason)


func show_plan(plan: RoadPlan, screen_position: Vector2) -> void:
	var parts: Array[Dictionary] = []
	if not plan.cells.is_empty():
		parts.append({"icon": UiIcons.interface(&"eraser" if plan.is_erasing() else &"roads"), "text": str(plan.cells.size())})
	for resource_id in plan.cost:
		parts.append({"icon": UiIcons.resource(resource_id), "text": str(plan.cost[resource_id])})
	if not plan.skipped.is_empty():
		parts.append({"icon": UiIcons.interface(&"cancel"), "text": str(plan.skipped.size())})
	UiBuild.fill_pairs(entries, parts)
	_reason.text = _describe(plan)
	_reason.visible = not _reason.text.is_empty()
	visible = not parts.is_empty() or _reason.visible
	_anchor = screen_position
	_settle()
	_settle.call_deferred()


func get_text() -> String:
	var found: PackedStringArray = []
	for child in entries.get_children():
		if child is Label and child.visible:
			found.append((child as Label).text)
	return " ".join(found)


func get_reason() -> String:
	return _reason.text if _reason.visible else ""


func _describe(plan: RoadPlan) -> String:
	if not plan.skipped.is_empty():
		var key := "road.skip." + String(CommandResult.Code.find_key(plan.main_skip_code())).to_lower()
		var text := UiText.translate(key)
		return UiText.translate("road.skip.other") if text == key else text
	if plan.cells.is_empty() and plan.is_erasing():
		return UiText.translate("road.nothing")
	return ""


func _settle() -> void:
	if not is_inside_tree():
		return
	reset_size()
	var needed := get_combined_minimum_size()
	var view := get_viewport_rect().size
	var margin := float(UiMetrics.SCREEN_MARGIN)
	var wanted := _anchor - Vector2(needed.x / 2.0, needed.y + UiMetrics.FINGER_CLEARANCE)
	if wanted.y < UiMetrics.TOP_BAR_HEIGHT:
		wanted.y = _anchor.y + UiMetrics.FINGER_CLEARANCE
	global_position = wanted.clamp(Vector2(margin, margin), (view - needed - Vector2(margin, margin)).max(Vector2(margin, margin)))
