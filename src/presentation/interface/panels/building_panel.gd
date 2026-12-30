class_name BuildingPanel
extends SidePanel

signal confirmation_requested(title: String, lines: PackedStringArray, accept_text: String, action: Callable)

var building_id: int = -1
var construction_section: ConstructionSection
var production_section: ProductionSection
var upgrade_section: UpgradeSection
var enable_button: Button
var demolish_button: Button
var _badge: IconBadge
var _level: Label
var _status: Label
var _workers: Label
var _names: Label
var _effects_card: PanelContainer
var _effects_title: Label
var _effects: VBoxContainer
var _actions: VBoxContainer


func _init() -> void:
	super()
	_build_header()
	construction_section = ConstructionSection.new()
	construction_section.cancel_requested.connect(_ask_cancel)
	body.add_child(construction_section)
	production_section = ProductionSection.new()
	production_section.recipe_chosen.connect(_on_recipe_chosen)
	body.add_child(production_section)
	_effects_card = UiBuild.card()
	body.add_child(_effects_card)
	var effects_layout := UiBuild.column(UiMetrics.SMALL_GAP)
	_effects_card.add_child(effects_layout)
	_effects_title = UiBuild.label(EmberTheme.HEADING)
	effects_layout.add_child(_effects_title)
	_effects = UiBuild.column(0)
	effects_layout.add_child(_effects)
	upgrade_section = UpgradeSection.new()
	upgrade_section.upgrade_requested.connect(_on_upgrade_requested)
	body.add_child(upgrade_section)
	_actions = UiBuild.column()
	body.add_child(_actions)
	enable_button = UiBuild.button()
	enable_button.pressed.connect(_on_enable_pressed)
	_actions.add_child(enable_button)
	demolish_button = UiBuild.button(EmberTheme.DANGER)
	demolish_button.pressed.connect(_ask_demolish)
	_actions.add_child(demolish_button)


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
	var display_name := UiText.translate(definition.name_key)
	var shown_level := definition.get_level(maxi(building.level, 1))
	_badge.show_identity(display_name, shown_level.texture, UiPalette.badge_color(catalog.buildings.find(definition)))
	set_title(display_name)
	_level.text = UiText.translate("building.level_new") if level == null else UiText.translate("building.level", {"level": building.level})
	_status.text = UiText.block_reason(building.block_reason)
	_refresh_workers(building, level)
	construction_section.visible = building.is_under_construction()
	construction_section.refresh(simulation, building)
	production_section.visible = level != null and not level.recipe_ids.is_empty()
	if production_section.visible:
		production_section.refresh(simulation, building, level)
	var effects := PackedStringArray() if level == null else UiText.effects(catalog, level)
	_effects_card.visible = not effects.is_empty()
	_effects_title.text = UiText.translate("building.effects")
	UiBuild.set_lines(_effects, effects, EmberTheme.SMALL)
	upgrade_section.visible = level != null and not definition.evolves_automatically and not building.is_under_construction()
	if upgrade_section.visible:
		upgrade_section.refresh(simulation, building)
	enable_button.visible = level != null and level.worker_slots > 0
	enable_button.text = UiText.translate("building.disable" if building.is_enabled else "building.enable")
	demolish_button.visible = level != null and definition.is_demolishable and not building.is_under_construction()
	demolish_button.text = UiText.translate("building.demolish")


func get_level_text() -> String:
	return _level.text


func get_status_text() -> String:
	return _status.text


func get_workers_text() -> String:
	return _workers.text if _workers.visible else ""


func _build_header() -> void:
	var card := UiBuild.card()
	body.add_child(card)
	var layout := UiBuild.column(UiMetrics.SMALL_GAP)
	card.add_child(layout)
	var header := UiBuild.row()
	layout.add_child(header)
	_badge = IconBadge.new()
	header.add_child(_badge)
	var titles := UiBuild.column(0)
	header.add_child(UiBuild.expand(titles))
	_level = UiBuild.label(EmberTheme.HEADING, true)
	titles.add_child(_level)
	_status = UiBuild.label(EmberTheme.SMALL, true)
	titles.add_child(_status)
	_workers = UiBuild.label(&"", true)
	layout.add_child(_workers)
	_names = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_names)


func _refresh_workers(building: BuildingState, level: BuildingLevelDefinition) -> void:
	var producers: PackedStringArray = []
	for villager in session.simulation.get_workers(building.id):
		if villager.profession_id != SimulationContext.BUILDER_PROFESSION:
			producers.append(villager.given_name)
	var slots := level.worker_slots if level != null and building.is_enabled else 0
	_workers.visible = level != null and level.worker_slots > 0
	_workers.text = UiText.translate("building.workers", {"count": producers.size(), "slots": slots})
	_names.visible = _workers.visible and not producers.is_empty()
	_names.text = ", ".join(producers)


func _get_building() -> BuildingState:
	return session.simulation.state.find_building(building_id)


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
