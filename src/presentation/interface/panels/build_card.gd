class_name BuildCard
extends Button

enum Availability {
	AFFORDABLE,
	MISSING,
	LOCKED,
	BUILT,
}

const STATUS_ICONS: Dictionary[Availability, StringName] = {
	Availability.AFFORDABLE: &"confirm",
	Availability.MISSING: &"cancel",
	Availability.LOCKED: &"lock",
	Availability.BUILT: &"full",
}

var definition_id: StringName
var availability: Availability = Availability.AFFORDABLE
var _picture: TextureRect
var _name: Label
var _status_icon: TextureRect
var _status: Label
var _costs: HFlowContainer
var _cost_icons: Array[TextureRect] = []
var _cost_labels: Array[Label] = []
var _content: VBoxContainer


func _init() -> void:
	theme_type_variation = EmberTheme.STAT
	mouse_filter = Control.MOUSE_FILTER_PASS
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(UiMetrics.CARD_WIDTH, UiMetrics.TOUCH_TARGET)
	Motion.add_press_feedback(self)
	_content = UiBuild.column(UiMetrics.SMALL_GAP)
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.offset_left = UiMetrics.GAP
	_content.offset_top = UiMetrics.GAP
	_content.offset_right = -UiMetrics.GAP
	_content.offset_bottom = -UiMetrics.GAP
	_content.minimum_size_changed.connect(_fit)
	add_child(_content)
	_picture = UiBuild.picture(UiMetrics.CARD_PICTURE_HEIGHT)
	_content.add_child(_picture)
	_name = UiBuild.label(EmberTheme.HEADING, true)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_name)
	_costs = UiBuild.flow()
	_costs.alignment = FlowContainer.ALIGNMENT_CENTER
	_content.add_child(_costs)
	var footer := UiBuild.row(UiMetrics.SMALL_GAP)
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_child(footer)
	_status_icon = UiBuild.picture(UiMetrics.ICON_SMALL)
	footer.add_child(_status_icon)
	_status = UiBuild.label(EmberTheme.SMALL)
	footer.add_child(_status)
	for node: Control in [_costs, footer]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh(simulation: VillageSimulation, definition: BuildingDefinition) -> void:
	definition_id = definition.id
	var level := definition.get_level(1)
	var option := VillageQueries.check_build_option(simulation, definition)
	availability = availability_of(option)
	var category := UiContent.build_category(simulation.catalog, definition)
	_picture.texture = level.texture if level.texture != null else UiContent.category_icon(category)
	_name.text = UiText.translate(definition.name_key)
	_status_icon.texture = UiIcons.interface(STATUS_ICONS[availability])
	_status.text = UiText.translate("build.status." + String(Availability.keys()[availability]).to_lower())
	_status.theme_type_variation = EmberTheme.SMALL if availability != Availability.MISSING else EmberTheme.WARNING
	var cost_entries: Array[Dictionary] = []
	if availability != Availability.BUILT:
		cost_entries = UiEntries.costs(simulation, level.cost)
	_show_costs(cost_entries)
	self_modulate.a = 1.0 if availability == Availability.AFFORDABLE else 0.75


func get_status_text() -> String:
	return _status.text


func get_cost_texts() -> PackedStringArray:
	var texts: PackedStringArray = []
	for index in _cost_labels.size():
		if (_cost_labels[index].get_parent() as Control).visible:
			texts.append(_cost_labels[index].text)
	return texts


static func availability_of(option: CommandResult) -> Availability:
	match option.code:
		CommandResult.Code.OK:
			return Availability.AFFORDABLE
		CommandResult.Code.MAX_COUNT_REACHED:
			return Availability.BUILT
		CommandResult.Code.REQUIREMENT_NOT_MET:
			return Availability.LOCKED
	return Availability.MISSING


func _show_costs(entries: Array[Dictionary]) -> void:
	while _cost_labels.size() < entries.size():
		var chip := UiBuild.row(UiMetrics.SMALL_GAP)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := UiBuild.picture(UiMetrics.ICON_SMALL)
		var label := UiBuild.label(EmberTheme.SMALL)
		chip.add_child(icon)
		chip.add_child(label)
		_costs.add_child(chip)
		_cost_icons.append(icon)
		_cost_labels.append(label)
	for index in _cost_labels.size():
		var chip := _cost_labels[index].get_parent() as Control
		chip.visible = index < entries.size()
		if not chip.visible:
			continue
		var entry := entries[index]
		var is_missing: bool = entry["state"] == IconStat.State.UNMET
		_cost_icons[index].texture = entry["icon"]
		_cost_labels[index].text = entry["text"] + (" ✗" if is_missing else "")
		_cost_labels[index].theme_type_variation = EmberTheme.WARNING if is_missing else EmberTheme.SMALL


func _fit() -> void:
	custom_minimum_size.y = _content.get_combined_minimum_size().y + UiMetrics.LARGE_GAP
