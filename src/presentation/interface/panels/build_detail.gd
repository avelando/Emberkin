class_name BuildDetail
extends VBoxContainer

signal build_requested(definition_id: StringName)

var definition_id: StringName = &""
var build_button: Button
var functions: StatStrip
var costs: StatStrip
var required: StatStrip
var _picture: TextureRect
var footer: VBoxContainer
var _count: Label
var _missing_icon: TextureRect
var _missing: Label
var _missing_row: HBoxContainer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override(&"separation", UiMetrics.GAP)
	_picture = UiBuild.picture(UiMetrics.PREVIEW_HEIGHT)
	add_child(_picture)
	_count = UiBuild.label(EmberTheme.SMALL, true)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_count)
	functions = StatStrip.new()
	functions.alignment = FlowContainer.ALIGNMENT_CENTER
	add_child(functions)
	required = StatStrip.new()
	add_child(required)
	_missing_row = UiBuild.row()
	add_child(_missing_row)
	_missing_icon = UiBuild.picture(UiMetrics.ICON_STAT)
	_missing_row.add_child(_missing_icon)
	_missing = UiBuild.label(EmberTheme.SMALL, true)
	_missing.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_missing_row.add_child(_missing)
	footer = UiBuild.column()
	var purchase := UiBuild.row()
	footer.add_child(purchase)
	costs = StatStrip.new()
	purchase.add_child(UiBuild.expand(costs))
	build_button = UiBuild.icon_button(UiIcons.interface(&"build"), EmberTheme.PRIMARY)
	build_button.custom_minimum_size.x = UiMetrics.ACTION_WIDTH + UiMetrics.LARGE_GAP * 2
	build_button.size_flags_vertical = Control.SIZE_SHRINK_END
	build_button.pressed.connect(func() -> void: build_requested.emit(definition_id))
	purchase.add_child(build_button)


func refresh(simulation: VillageSimulation, definition: BuildingDefinition) -> void:
	definition_id = definition.id
	var catalog := simulation.catalog
	var level := definition.get_level(1)
	var option := VillageQueries.check_build_option(simulation, definition)
	var availability := BuildCard.availability_of(option)
	var category := UiContent.build_category(catalog, definition)
	_picture.texture = level.texture if level.texture != null else UiContent.category_icon(category)
	_count.text = UiText.translate("build.count", {"count": VillageQueries.count_buildings(simulation, definition.id)})
	var entries: Array[Dictionary] = [UiEntries.footprint(definition)]
	entries.append_array(UiEntries.functions(catalog, definition, level))
	_add_food_preview(entries, simulation, definition)
	entries.append(UiEntries.work_time(level))
	functions.show_entries(entries)
	var is_built := availability == BuildCard.Availability.BUILT
	required.show_entries(_required_entries(catalog, option))
	var cost_entries: Array[Dictionary] = []
	if not is_built:
		cost_entries = UiEntries.costs(simulation, level.cost)
	costs.show_entries(cost_entries)
	_missing_row.visible = availability != BuildCard.Availability.AFFORDABLE
	_missing_icon.texture = UiIcons.interface(BuildCard.STATUS_ICONS[availability])
	_missing.text = "" if option.is_ok() else UiText.describe_result(catalog, option)
	build_button.visible = not is_built
	build_button.disabled = not option.is_ok()
	UiBuild.caption(build_button, UiText.translate("build.action"))


func get_missing_text() -> String:
	return _missing.text if _missing_row.visible else ""


func _required_entries(catalog: GameCatalog, option: CommandResult) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var unmet: Dictionary = option.details.get("required", {})
	for required_id: StringName in unmet:
		var level := catalog.get_building(required_id).get_level(1)
		var values := {"name": UiText.building_name(catalog, required_id), "level": unmet[required_id]}
		var icon := level.texture if level.texture != null else UiContent.category_icon(UiContent.build_category(catalog, catalog.get_building(required_id)))
		var entry := UiEntries.make(required_id, icon, UiText.translate("command.required_item", values), "info.required", values, IconStat.State.UNMET)
		entry["route"] = UiContent.building_route(required_id)
		entries.append(entry)
	return entries


func _add_food_preview(entries: Array[Dictionary], simulation: VillageSimulation, definition: BuildingDefinition) -> void:
	var people := -1
	if simulation.has_method(UiContent.PREVIEW_QUERY):
		var preview: Dictionary = simulation.call(UiContent.PREVIEW_QUERY, definition.id)
		people = preview.get("people_fed_full_staff", -1)
	else:
		for building in simulation.state.buildings:
			if building.definition_id == definition.id and building.level == 1:
				people = simulation.get_feeding_report(building.id).get("people_fed_full_staff", -1)
				break
	if people >= 0:
		entries.append(UiEntries.make(&"feeds", UiIcons.interface(&"hunger"), str(people), "info.feeds_full", {"value": people}))
