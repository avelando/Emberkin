class_name OverviewPanel
extends SidePanel

signal building_selected(building_id: int)

const SUMMARY := &"summary"
const JOBS := &"jobs"
const FOOD := &"food"
const WORKS := &"works"
const TAB_ICONS: Dictionary[StringName, StringName] = {
	SUMMARY: &"campfire",
	JOBS: &"villagers",
	FOOD: &"cat_food",
	WORKS: &"build",
}

var tabs: TabStrip
var page: StringName = SUMMARY
var people: StatStrip
var needs: StatStrip
var services: StatStrip
var food_totals: StatStrip
var rows: Array[ProfessionRow] = []
var food_rows: Dictionary[StringName, StatStrip] = {}
var site_rows: Array[SiteRow] = []
var building_buttons: Array[Button] = []
var campfire_button: Button
var _button_targets: Array[int] = []
var _pages: Dictionary[StringName, VBoxContainer] = {}
var _row_list: VBoxContainer
var _food_list: VBoxContainer
var _needs_title: Label
var _services_title: Label
var _hint: Label
var _queue_title: Label
var _empty: Label
var _queue: VBoxContainer
var _all_title: Label
var _all: VBoxContainer


func _init() -> void:
	super()
	tabs = TabStrip.new()
	tabs.selected.connect(show_page)
	header.add_child(tabs)
	for id: StringName in TAB_ICONS:
		var column := UiBuild.column(UiMetrics.GAP + UiMetrics.SMALL_GAP)
		column.visible = false
		body.add_child(column)
		_pages[id] = column
	_build_summary(_pages[SUMMARY])
	_row_list = UiBuild.column()
	_pages[JOBS].add_child(_row_list)
	_hint = UiBuild.label(EmberTheme.SMALL, true)
	_pages[JOBS].add_child(_hint)
	_build_food(_pages[FOOD])
	_build_works(_pages[WORKS])


func show_page(id: StringName) -> void:
	page = id
	scroll_to_top()
	refresh()


func refresh() -> void:
	super()
	if not can_refresh():
		return
	var entries: Array[Dictionary] = []
	for id: StringName in TAB_ICONS:
		entries.append({"id": id, "icon": UiIcons.interface(TAB_ICONS[id]), "title": UiText.translate("overview." + String(id)), "text": UiText.translate("overview." + String(id))})
	tabs.show_tabs(entries)
	tabs.select(page)
	set_title(UiText.translate("overview.title"))
	for id: StringName in _pages:
		_pages[id].visible = id == page
	match page:
		SUMMARY:
			_refresh_summary()
		JOBS:
			_refresh_jobs()
		FOOD:
			_refresh_food()
		WORKS:
			_refresh_queue()
			_refresh_buildings()


func get_row(profession_id: StringName) -> ProfessionRow:
	for row in rows:
		if row.profession_id == profession_id:
			return row
	return null


func _build_summary(column: VBoxContainer) -> void:
	people = StatStrip.new()
	column.add_child(people)
	_needs_title = UiBuild.label(EmberTheme.HEADING, true)
	column.add_child(_needs_title)
	needs = StatStrip.new()
	column.add_child(needs)
	_services_title = UiBuild.label(EmberTheme.HEADING, true)
	column.add_child(_services_title)
	services = StatStrip.new()
	column.add_child(services)
	campfire_button = UiBuild.icon_button(UiIcons.interface(&"campfire"), &"", false)
	campfire_button.pressed.connect(_on_campfire_pressed)
	column.add_child(campfire_button)


func _build_food(column: VBoxContainer) -> void:
	food_totals = StatStrip.new()
	column.add_child(food_totals)
	_food_list = UiBuild.column()
	column.add_child(_food_list)


func _build_works(column: VBoxContainer) -> void:
	_queue_title = UiBuild.label(EmberTheme.HEADING)
	_empty = UiBuild.label(EmberTheme.SMALL, true)
	_queue = UiBuild.column()
	_all_title = UiBuild.label(EmberTheme.HEADING)
	_all = UiBuild.column()
	for node: Control in [_queue_title, _empty, _queue, _all_title, _all]:
		column.add_child(node)


func _refresh_summary() -> void:
	var simulation := session.simulation
	var summary := simulation.get_population_summary()
	var comfort := UiText.percent(simulation.get_comfort_permille())
	var entries: Array[Dictionary] = [
		_count(&"total", &"villagers", str(summary["total"]), "info.villagers", summary),
		_count(&"unassigned", &"villager", str(summary["unassigned"]), "info.unassigned", {"value": summary["unassigned"]}),
		_count(&"idle", &"idle", str(summary["idle"]), "info.idle", {"value": summary["idle"]}),
		_count(&"posts", &"worker", "%d/%d" % [summary["occupied_slots"], summary["total_slots"]], "info.posts_filled", summary),
		_count(&"housing", &"bed", "%d/%d" % [summary["housed"], summary["housing_capacity"]], "info.beds", summary),
		_count(&"camping", &"campfire", str(summary["camping"]), "info.camping", {"value": summary["camping"]}),
		UiEntries.make(&"without_clothes", UiIcons.resource(&"winter_clothes"), str(summary["without_winter_clothes"]), "info.without_clothes", {"value": summary["without_winter_clothes"]}),
		_count(&"comfort", &"comfort", "%d%%" % comfort, "info.comfort", {"value": comfort}),
	]
	if simulation.has_method(UiContent.HAPPINESS_QUERY):
		var happiness := UiText.percent(simulation.call(UiContent.HAPPINESS_QUERY))
		entries.append(_count(&"happiness", &"happiness", "%d%%" % happiness, "info.happiness", {"value": happiness}))
	people.show_entries(entries)
	var urgent: Array[Dictionary] = []
	for need in AlertColumn.most_urgent(simulation.get_needs()):
		urgent.append(AlertColumn.describe(simulation.catalog, need))
	needs.show_entries(urgent)
	_needs_title.text = UiText.translate("need.none" if urgent.is_empty() else "overview.needs")
	_refresh_services()
	campfire_button.text = UiText.translate("building.campfire")


func _refresh_services() -> void:
	var simulation := session.simulation
	var entries: Array[Dictionary] = []
	for definition in simulation.catalog.buildings:
		if definition.service_id == &"":
			continue
		var report := simulation.get_service_report(definition.service_id)
		var name := UiText.translate("service." + String(definition.service_id))
		var served: int = report["people_served"]
		var total: int = report["people_total"]
		var state := IconStat.State.MET if served >= total else IconStat.State.UNMET
		var entry := UiEntries.make(definition.service_id, UiIcons.interface(definition.service_id), "%d/%d" % [served, total], "info.service", {"name": name, "count": served, "total": total}, state)
		entry["route"] = UiContent.building_route(definition.id)
		entries.append(entry)
	services.show_entries(entries)
	_services_title.text = UiText.translate("overview.services")


func _refresh_jobs() -> void:
	var catalog := session.simulation.catalog
	var summary := session.simulation.get_population_summary()
	while rows.size() < catalog.professions.size():
		var row := ProfessionRow.new()
		row.change_requested.connect(_on_change_requested)
		_row_list.add_child(row)
		rows.append(row)
	for index in rows.size():
		rows[index].refresh(catalog, index, summary)
	_hint.text = UiText.translate("population.hint")


func _refresh_food() -> void:
	var simulation := session.simulation
	var catalog := simulation.catalog
	var report := simulation.get_food_report()
	var fed: int = report["people_fed"]
	var total: int = report["people"]
	var minutes: int = report["stock_minutes"]
	food_totals.show_entries([
		_count(&"fed", &"hunger", "%d/%d" % [fed, total], "info.fed", {"count": fed, "total": total}, IconStat.State.MET if fed >= total else IconStat.State.UNMET),
		_count(&"stock_minutes", &"time", UiText.translate("time.minutes_only", {"minutes": minutes}), "info.stock_minutes", {"value": minutes}),
	])
	var foods: Dictionary = report["foods"]
	for definition in catalog.get_resources_in(UiContent.FOOD):
		if not foods.has(definition.id):
			continue
		var food: Dictionary = foods[definition.id]
		var strip := _food_row(definition.id)
		var limit := simulation.get_capacity(definition.id)
		var produced := String.num(food["produced_per_meal"], 1).trim_suffix(".0")
		var state := IconStat.State.FULL if food["stock"] >= limit else IconStat.State.NONE
		var stock := UiEntries.resource(catalog, definition.id, "%d/%d" % [food["stock"], limit], state)
		stock["route"] = UiContent.building_route(UiContent.producer_of(catalog, definition.id))
		stock["action_text"] = UiText.translate("action.go")
		strip.show_entries([
			stock,
			_count(&"produced", &"plus", produced, "info.produced", {"value": produced}),
			_count(&"eaten", &"minus", str(food["eaten_per_meal"]), "info.eaten", {"value": food["eaten_per_meal"]}),
			_count(&"feeds", &"villagers", str(food["people_fed"]), "info.food_feeds", {"value": food["people_fed"]}),
		])


func _food_row(food_id: StringName) -> StatStrip:
	if not food_rows.has(food_id):
		var card := UiBuild.card()
		var strip := StatStrip.new()
		card.add_child(strip)
		_food_list.add_child(card)
		food_rows[food_id] = strip
	return food_rows[food_id]


func _count(id: StringName, icon: StringName, text: String, key: String, values: Dictionary, state: IconStat.State = IconStat.State.NONE) -> Dictionary:
	return UiEntries.make(id, UiIcons.interface(icon), text, key, values, state)


func _refresh_queue() -> void:
	var sites: Array[BuildingState] = []
	for building in session.simulation.state.buildings:
		if building.is_under_construction():
			sites.append(building)
	sites.sort_custom(func(a: BuildingState, b: BuildingState) -> bool: return a.construction.sequence < b.construction.sequence)
	_queue_title.text = UiText.translate("works.queue")
	_empty.text = UiText.translate("works.queue_empty")
	_empty.visible = sites.is_empty()
	while site_rows.size() < sites.size():
		var row := SiteRow.new()
		row.opened.connect(func(id: int) -> void: building_selected.emit(id))
		_queue.add_child(row)
		site_rows.append(row)
	for index in site_rows.size():
		site_rows[index].visible = index < sites.size()
		if site_rows[index].visible:
			site_rows[index].refresh(session.simulation, sites[index])


func _refresh_buildings() -> void:
	var built: Array[BuildingState] = []
	for building in session.simulation.state.buildings:
		if building.level > 0:
			built.append(building)
	_all_title.text = UiText.translate("works.all")
	while building_buttons.size() < built.size():
		_add_building_button()
	var catalog := session.simulation.catalog
	for index in building_buttons.size():
		var button := building_buttons[index]
		button.visible = index < built.size()
		if not button.visible:
			continue
		var building := built[index]
		_button_targets[index] = building.id
		var definition := catalog.get_building(building.definition_id)
		var level := definition.get_level(building.level)
		var icon := level.texture if level.texture != null else UiContent.category_icon(UiContent.build_category(catalog, definition))
		if button.icon != icon:
			UiBuild.set_icon(button, icon, UiMetrics.TOUCH_TARGET, false)
		button.text = "%s · %s\n%s" % [
			UiText.translate(definition.name_key),
			UiText.translate("building.level", {"level": building.level}),
			UiText.block_reason(building.block_reason),
		]


func _add_building_button() -> void:
	var button := UiBuild.button(EmberTheme.TAB)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var index := building_buttons.size()
	button.pressed.connect(func() -> void: building_selected.emit(_button_targets[index]))
	_all.add_child(button)
	building_buttons.append(button)
	_button_targets.append(-1)


func _on_change_requested(profession_id: StringName, delta: int) -> void:
	var entry: Dictionary = session.simulation.get_population_summary()["professions"][profession_id]
	session.set_profession_count(profession_id, maxi(0, entry["assigned"] + delta))
	refresh()


func _on_campfire_pressed() -> void:
	for building in session.simulation.state.buildings:
		if building.definition_id == UiContent.CAMPFIRE:
			building_selected.emit(building.id)
			return
