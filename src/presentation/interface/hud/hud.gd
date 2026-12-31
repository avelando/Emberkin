class_name Hud
extends Control

signal panel_requested(panel: StringName)
signal view_requested(view: StringName)

const VILLAGERS := &"villagers"
const VILLAGE := &"village"
const BUILD := &"build"
const ROADS := &"roads"
const SETTINGS := &"settings"
const HOME := &"home"
const ISLAND := &"island"
const VIEW_ICONS: Dictionary[StringName, StringName] = {
	HOME: &"locate",
	ISLAND: &"island",
}
const TOOLBAR: Array[StringName] = [BUILD, ROADS, VILLAGERS, VILLAGE, SETTINGS]
const TOOLBAR_ICONS: Dictionary[StringName, StringName] = {
	BUILD: &"build",
	ROADS: &"roads",
	VILLAGERS: &"villagers",
	VILLAGE: &"campfire",
	SETTINGS: &"settings",
}
const HAPPINESS := &"happiness"
const POPULATION := &"villagers"

var session: VillageSession
var stats: Dictionary[StringName, IconStat] = {}
var season_chip: SeasonChip
var alerts: AlertColumn
var toolbar: HBoxContainer
var toolbar_buttons: Dictionary[StringName, Button] = {}
var top_bar: HBoxContainer
var view_buttons: Dictionary[StringName, Button] = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top_bar()
	_build_alerts()
	_build_toolbar()
	_build_view_buttons()


func bind(village_session: VillageSession) -> void:
	session = village_session


func refresh() -> void:
	if session == null or session.simulation == null:
		return
	var simulation := session.simulation
	_refresh_food(simulation)
	for resource_id in UiContent.MAIN_RESOURCES:
		_refresh_resource(simulation, resource_id)
	_refresh_people(simulation)
	_refresh_happiness(simulation)
	season_chip.refresh(simulation)
	alerts.refresh(simulation)
	toolbar_buttons[ROADS].visible = simulation.has_method(UiContent.ROAD_COMMAND)
	for panel: StringName in toolbar_buttons:
		UiBuild.caption(toolbar_buttons[panel], UiText.translate("hud." + String(panel)))
	for view: StringName in view_buttons:
		view_buttons[view].tooltip_text = UiText.translate("hud.view." + String(view))


func get_stat_text(id: StringName) -> String:
	return stats[id].get_value_text() if stats.has(id) and stats[id].visible else ""


func _refresh_food(simulation: VillageSimulation) -> void:
	var total := 0
	var limit := 0
	var lines: PackedStringArray = []
	for definition in simulation.catalog.get_resources_in(UiContent.FOOD):
		var amount := simulation.get_amount(definition.id)
		total += amount
		limit += simulation.get_capacity(definition.id)
		lines.append(UiText.translate("list.item", {"name": UiText.translate(definition.name_key), "amount": amount}))
	var entry := UiEntries.make(UiContent.FOOD, UiIcons.resource(UiContent.FOOD), str(total), "info.food", {"amount": total, "capacity": limit, "list": ", ".join(lines)})
	entry["number"] = total
	entry["state"] = IconStat.State.FULL if total >= limit else IconStat.State.NONE
	entry["route"] = UiContent.building_route(UiContent.WAREHOUSE)
	stats[UiContent.FOOD].show_entry(entry)


func _refresh_resource(simulation: VillageSimulation, resource_id: StringName) -> void:
	var amount := simulation.get_amount(resource_id)
	var limit := simulation.get_capacity(resource_id)
	var reserved: int = simulation.state.reserved.get(resource_id, 0)
	var entry := UiEntries.resource(simulation.catalog, resource_id, str(amount))
	var values := {"amount": amount, "capacity": limit, "reserved": reserved}
	entry["hint"] = "%s\n%s" % [entry["hint"], UiText.translate("info.stock.reserved" if reserved > 0 else "info.stock", values)]
	entry["number"] = amount
	entry["state"] = IconStat.State.FULL if amount >= limit else IconStat.State.NONE
	entry["route"] = UiContent.building_route(UiContent.storage_of(simulation.catalog, resource_id))
	stats[resource_id].show_entry(entry)


func _refresh_people(simulation: VillageSimulation) -> void:
	var summary := simulation.get_population_summary()
	var entry := UiEntries.make(POPULATION, UiIcons.interface(&"villagers"), str(summary["total"]), "info.villagers", summary)
	entry["number"] = summary["total"]
	entry["state"] = IconStat.State.INFO if summary["idle"] > 0 else IconStat.State.NONE
	entry["route"] = UiContent.jobs_route()
	stats[POPULATION].show_entry(entry)


func _refresh_happiness(simulation: VillageSimulation) -> void:
	var is_offered := simulation.has_method(UiContent.HAPPINESS_QUERY)
	stats[HAPPINESS].visible = is_offered
	if not is_offered:
		return
	var percent := UiText.percent(simulation.call(UiContent.HAPPINESS_QUERY))
	stats[HAPPINESS].show_entry(UiEntries.make(HAPPINESS, UiIcons.interface(&"happiness"), "%d%%" % percent, "info.happiness", {"value": percent}))


func _build_top_bar() -> void:
	top_bar = UiBuild.row(UiMetrics.GAP)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = UiMetrics.TOP_BAR_HEIGHT
	add_child(top_bar)
	var ids: Array[StringName] = [UiContent.FOOD]
	ids.append_array(UiContent.MAIN_RESOURCES)
	ids.append_array([POPULATION, HAPPINESS])
	for id in ids:
		var chip := IconStat.new(false, UiMetrics.ICON_CHIP, EmberTheme.CHIP)
		chip.custom_minimum_size.x = UiMetrics.CHIP_WIDTH
		chip.add_theme_font_size_override(&"font_size", EmberTheme.VALUE_SIZE)
		top_bar.add_child(chip)
		stats[id] = chip
	stats[HAPPINESS].visible = false
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(UiBuild.expand(spacer))
	season_chip = SeasonChip.new()
	top_bar.add_child(season_chip)


func _build_alerts() -> void:
	alerts = AlertColumn.new()
	alerts.position.y = UiMetrics.TOP_BAR_HEIGHT + UiMetrics.SCREEN_MARGIN
	add_child(alerts)


func _build_toolbar() -> void:
	toolbar = UiBuild.row()
	toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	toolbar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(toolbar)
	for panel in TOOLBAR:
		var button := UiBuild.icon_button(UiIcons.interface(TOOLBAR_ICONS[panel]), EmberTheme.PRIMARY if panel == BUILD else &"")
		button.custom_minimum_size.x = UiMetrics.ACTION_WIDTH
		button.pressed.connect(func() -> void: panel_requested.emit(panel))
		toolbar.add_child(button)
		toolbar_buttons[panel] = button


func _build_view_buttons() -> void:
	var views := UiBuild.column()
	views.mouse_filter = Control.MOUSE_FILTER_IGNORE
	views.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	views.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	views.offset_top = UiMetrics.TOP_BAR_HEIGHT + UiMetrics.SCREEN_MARGIN
	add_child(views)
	for view: StringName in VIEW_ICONS:
		var button := UiBuild.icon_button(UiIcons.interface(VIEW_ICONS[view]))
		button.pressed.connect(func() -> void: view_requested.emit(view))
		views.add_child(button)
		view_buttons[view] = button
