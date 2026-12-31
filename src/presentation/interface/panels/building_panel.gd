class_name BuildingPanel
extends SidePanel

signal confirmation_requested(title: String, lines: PackedStringArray, accept_text: String, action: Callable)

const BLOCK_ICONS: Dictionary[BuildingState.BlockReason, StringName] = {
	BuildingState.BlockReason.DISABLED: &"pause",
	BuildingState.BlockReason.UNDER_CONSTRUCTION: &"build",
	BuildingState.BlockReason.NO_WORKERS: &"idle",
	BuildingState.BlockReason.MISSING_INPUTS: &"cancel",
	BuildingState.BlockReason.STORAGE_FULL: &"full",
	BuildingState.BlockReason.NO_MATURE_TREES: &"time",
	BuildingState.BlockReason.OUT_OF_SEASON: &"winter",
}

var building_id: int = -1
var construction_section: ConstructionSection
var production_section: ProductionSection
var food_section: FoodSection
var household_section: HouseholdSection
var service_section: ServiceSection
var storage_section: StorageSection
var workers_section: PanelSection
var effects_section: PanelSection
var upgrade_section: UpgradeSection
var effects: StatStrip
var workers: StatStrip
var enable_button: Button
var demolish_button: Button
var solve_button: Button
var overview_button: Button
var _portrait: TextureRect
var _level: Label
var _status_icon: TextureRect
var _status: Label
var _solution: Label
var _names: Label
var _slots: HFlowContainer
var _solve_route: Dictionary = {}


func _init() -> void:
	super()
	_build_summary()
	construction_section = ConstructionSection.new()
	construction_section.cancel_requested.connect(_ask_cancel)
	body.add_child(construction_section)
	household_section = HouseholdSection.new()
	body.add_child(household_section)
	food_section = FoodSection.new()
	body.add_child(food_section)
	service_section = ServiceSection.new()
	body.add_child(service_section)
	storage_section = StorageSection.new()
	body.add_child(storage_section)
	production_section = ProductionSection.new()
	production_section.recipe_chosen.connect(_on_recipe_chosen)
	body.add_child(production_section)
	workers_section = PanelSection.new()
	body.add_child(workers_section)
	var staff := UiBuild.row()
	workers_section.layout.add_child(staff)
	workers = StatStrip.new()
	workers.custom_minimum_size.x = UiMetrics.STAT_WIDTH
	staff.add_child(workers)
	_slots = UiBuild.flow()
	_slots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	staff.add_child(UiBuild.expand(_slots))
	_names = UiBuild.label(EmberTheme.SMALL, true)
	workers_section.layout.add_child(_names)
	effects_section = PanelSection.new()
	body.add_child(effects_section)
	effects = StatStrip.new()
	effects_section.layout.add_child(effects)
	upgrade_section = UpgradeSection.new()
	upgrade_section.upgrade_requested.connect(_on_upgrade_requested)
	body.add_child(upgrade_section)
	var actions := UiBuild.row()
	body.add_child(actions)
	enable_button = UiBuild.icon_button(UiIcons.interface(&"pause"))
	enable_button.pressed.connect(_on_enable_pressed)
	actions.add_child(UiBuild.expand(enable_button))
	demolish_button = UiBuild.icon_button(UiIcons.interface(&"demolish"), EmberTheme.DANGER)
	demolish_button.pressed.connect(_ask_demolish)
	actions.add_child(UiBuild.expand(demolish_button))


func show_building(id: int) -> void:
	if id != building_id:
		scroll_to_top()
	building_id = id
	refresh()


func refresh() -> void:
	super()
	if not can_refresh() or building_id < 0:
		return
	var building := _get_building()
	if building == null:
		building_id = -1
		close_requested.emit()
		return
	var simulation := session.simulation
	var catalog := simulation.catalog
	var definition := catalog.get_building(building.definition_id)
	var level := definition.get_level(building.level)
	_refresh_summary(building, definition, level)
	construction_section.visible = building.is_under_construction()
	construction_section.refresh(simulation, building)
	_refresh_household(building)
	_refresh_food(building)
	service_section.visible = level != null and definition.service_id != &""
	if service_section.visible:
		service_section.refresh(simulation, definition.service_id)
	storage_section.visible = level != null and not level.storage_bonus.is_empty()
	if storage_section.visible:
		storage_section.refresh(simulation, definition.id)
	_refresh_workers(building, definition, level)
	production_section.visible = level != null and not level.recipe_ids.is_empty()
	if production_section.visible:
		production_section.refresh(simulation, building, level)
	_refresh_effects(definition, level)
	upgrade_section.visible = level != null and not definition.evolves_automatically and not building.is_under_construction()
	if upgrade_section.visible:
		upgrade_section.refresh(simulation, building)
	enable_button.visible = level != null and level.worker_slots > 0
	UiBuild.set_icon(enable_button, UiIcons.interface(&"pause" if building.is_enabled else &"resume"))
	UiBuild.caption(enable_button, UiText.translate("building.disable" if building.is_enabled else "building.enable"))
	demolish_button.visible = level != null and definition.is_demolishable and not building.is_under_construction()
	UiBuild.caption(demolish_button, UiText.translate("building.demolish"))
	overview_button.visible = definition.id == UiContent.CAMPFIRE
	overview_button.text = UiText.translate("hud.village")


func get_level_text() -> String:
	return _level.text


func get_status_text() -> String:
	return _status.text


func get_solution_text() -> String:
	return _solution.text if _solution.visible else ""


func get_workers_text() -> String:
	return workers.get_text(&"workers") if workers_section.visible else ""


func _build_summary() -> void:
	var card := UiBuild.card()
	body.add_child(card)
	var layout := UiBuild.column()
	card.add_child(layout)
	var top := UiBuild.row(UiMetrics.LARGE_GAP)
	layout.add_child(top)
	_portrait = UiBuild.picture(UiMetrics.PORTRAIT_SIZE)
	top.add_child(_portrait)
	var titles := UiBuild.column()
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(UiBuild.expand(titles))
	_level = UiBuild.label(EmberTheme.HEADING, true)
	titles.add_child(_level)
	var status_row := UiBuild.row()
	titles.add_child(status_row)
	_status_icon = UiBuild.picture(UiMetrics.ICON_SMALL)
	status_row.add_child(_status_icon)
	_status = UiBuild.label(EmberTheme.SMALL, true)
	status_row.add_child(_status)
	_solution = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_solution)
	solve_button = UiBuild.icon_button(UiIcons.interface(&"locate"), EmberTheme.PRIMARY, false)
	solve_button.pressed.connect(_on_solve_pressed)
	layout.add_child(solve_button)
	overview_button = UiBuild.icon_button(UiIcons.interface(&"villagers"), &"", false)
	overview_button.pressed.connect(_on_overview_pressed)
	layout.add_child(overview_button)


func _refresh_summary(building: BuildingState, definition: BuildingDefinition, level: BuildingLevelDefinition) -> void:
	var catalog := session.simulation.catalog
	var shown := definition.get_level(maxi(building.level, 1))
	_portrait.texture = shown.texture if shown.texture != null else UiContent.category_icon(UiContent.build_category(catalog, definition))
	set_title(UiText.translate(definition.name_key))
	_level.text = UiText.translate("building.level_new") if level == null else UiText.translate("building.level", {"level": building.level})
	var reason := building.block_reason
	_status.text = UiText.block_reason(reason)
	_status_icon.texture = UiIcons.interface(BLOCK_ICONS.get(reason, &"confirm"))
	var is_blocked := reason != BuildingState.BlockReason.NONE and reason != BuildingState.BlockReason.UNDER_CONSTRUCTION
	_solution.visible = is_blocked
	_solve_route = UiContent.block_route(session.simulation, building)
	solve_button.visible = is_blocked and not _solve_route.is_empty()
	if is_blocked:
		_solution.text = UiText.translate("solve." + String(BuildingState.BlockReason.keys()[reason]).to_lower())
		solve_button.text = UiText.translate("action.solve")


func _refresh_household(building: BuildingState) -> void:
	var report := session.simulation.get_household_report(building.id)
	household_section.visible = not report.is_empty()
	if household_section.visible:
		household_section.refresh(session.simulation, report)


func _refresh_food(building: BuildingState) -> void:
	var report := session.simulation.get_feeding_report(building.id)
	food_section.visible = not report.is_empty()
	if food_section.visible:
		food_section.refresh(session.simulation, report)


func _refresh_workers(building: BuildingState, definition: BuildingDefinition, level: BuildingLevelDefinition) -> void:
	workers_section.visible = level != null and level.worker_slots > 0
	if not workers_section.visible:
		return
	var producers: PackedStringArray = []
	for villager in session.simulation.get_workers(building.id):
		if villager.profession_id != SimulationContext.BUILDER_PROFESSION:
			producers.append(villager.given_name)
	var slots := level.worker_slots if building.is_enabled else 0
	var count := producers.size()
	workers_section.set_heading(&"worker", UiText.translate("building.workers_title"))
	var icon := UiIcons.profession(definition.profession_id) if definition.profession_id != &"" else UiIcons.interface(&"villager")
	var entry := UiEntries.make(&"workers", icon, "%d/%d" % [count, slots], "info.workers", {"count": count, "slots": slots}, IconStat.State.WARNING if count < slots else IconStat.State.NONE)
	entry["route"] = UiContent.jobs_route()
	workers.show_entries([entry])
	_show_slots(count, slots)
	_names.visible = count > 0
	_names.text = ", ".join(producers)


func _show_slots(filled: int, total: int) -> void:
	while _slots.get_child_count() < total:
		_slots.add_child(UiBuild.picture(UiMetrics.ICON_STAT))
	for index in _slots.get_child_count():
		var slot := _slots.get_child(index) as TextureRect
		slot.visible = index < total
		slot.texture = UiIcons.interface(&"villager" if index < filled else &"plus")
		slot.modulate.a = 1.0 if index < filled else 0.4


func _refresh_effects(definition: BuildingDefinition, level: BuildingLevelDefinition) -> void:
	var entries: Array[Dictionary] = []
	if level != null and not definition.evolves_automatically:
		entries = UiEntries.functions(session.simulation.catalog, definition, level)
	effects_section.visible = not entries.is_empty()
	effects_section.set_heading(&"info", UiText.translate("building.effects"))
	effects.show_entries(entries)


func _get_building() -> BuildingState:
	return session.simulation.state.find_building(building_id)


func _follow(route: Dictionary) -> void:
	var node := get_parent()
	while node != null and not node.has_method(&"follow"):
		node = node.get_parent()
	if node != null:
		node.call(&"follow", route)


func _on_solve_pressed() -> void:
	_follow(_solve_route)


func _on_overview_pressed() -> void:
	var node := get_parent()
	while node != null and not node.has_method(&"open_panel"):
		node = node.get_parent()
	if node != null:
		node.call(&"open_panel", Hud.VILLAGE)


func _on_recipe_chosen(recipe_id: StringName) -> void:
	session.select_recipe(building_id, recipe_id)
	refresh()


func _on_upgrade_requested() -> void:
	session.upgrade_building(building_id)
	refresh()


func _on_enable_pressed() -> void:
	var building := _get_building()
	if building != null:
		session.set_building_enabled(building_id, not building.is_enabled)
		refresh()


func _ask_cancel() -> void:
	var building := _get_building()
	if building == null or building.construction == null:
		return
	var preview := VillageQueries.preview_cancellation(session.simulation, building)
	var target := building_id
	confirmation_requested.emit(
		UiText.translate("confirm.cancel.title"),
		_describe_refund(preview),
		UiText.translate("confirm.cancel.accept"),
		func() -> void: session.cancel_construction(target))


func _ask_demolish() -> void:
	var building := _get_building()
	if building == null:
		return
	var preview := VillageQueries.preview_demolition(session.simulation, building)
	var target := building_id
	confirmation_requested.emit(
		UiText.translate("confirm.demolish.title", {"name": get_title()}),
		_describe_refund(preview),
		UiText.translate("confirm.demolish.accept"),
		func() -> void: session.demolish_building(target))


func _describe_refund(preview: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	for part: String in ["released", "recovered", "lost"]:
		var counts: Dictionary = preview[part]
		if not counts.is_empty():
			lines.append(UiText.translate("confirm." + part, {"list": UiText.amounts(session.simulation.catalog, counts)}))
	if preview["released"].is_empty() and preview["recovered"].is_empty():
		lines.insert(0, UiText.translate("confirm.nothing"))
	return lines
