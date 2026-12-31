class_name HouseholdSection
extends PanelSection

var residents: StatStrip
var needs: StatStrip
var materials: StatStrip
var ring: ProgressRing
var _needs_title: Label
var _materials_title: Label
var _status: Label


func _init() -> void:
	super()
	var top := UiBuild.row(UiMetrics.LARGE_GAP)
	layout.add_child(top)
	ring = ProgressRing.new()
	top.add_child(ring)
	residents = StatStrip.new()
	top.add_child(UiBuild.expand(residents))
	_status = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_status)
	_needs_title = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_needs_title)
	needs = StatStrip.new()
	layout.add_child(needs)
	_materials_title = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_materials_title)
	materials = StatStrip.new()
	layout.add_child(materials)


func refresh(simulation: VillageSimulation, report: Dictionary) -> void:
	set_heading(&"housing", UiText.translate("household.title"))
	var count: int = report["residents"]
	var capacity: int = report["capacity"]
	var next: int = report["next_capacity"]
	var is_maximum: bool = report["is_maximum"]
	var entries: Array[Dictionary] = [
		UiEntries.make(&"residents", UiIcons.interface(&"villagers"), "%d/%d" % [count, capacity], "info.residents", {"count": count, "capacity": capacity}),
	]
	if not is_maximum:
		entries.append(UiEntries.make(&"next", UiIcons.interface(&"upgrade"), str(next), "info.next_capacity", {"value": next}))
	residents.show_entries(entries)
	ring.visible = not is_maximum
	ring.show_value(report["progress"])
	var list: Array[Dictionary] = []
	var all_met := true
	for need: Dictionary in report["needs"]:
		list.append(_need_entry(simulation.catalog, need))
		all_met = all_met and need["is_met"]
	needs.show_entries(list)
	var required := {}
	var available := {}
	var costs: Array[Dictionary] = []
	var report_materials: Dictionary = report.get("materials", {})
	for definition in simulation.catalog.resources:
		if not report_materials.has(definition.id):
			continue
		required = report_materials[definition.id]
		var is_enough: bool = required["available"] >= required["required"]
		costs.append(UiEntries.resource(simulation.catalog, definition.id, "%d/%d" % [required["available"], required["required"]], IconStat.State.MET if is_enough else IconStat.State.UNMET))
	materials.show_entries(costs)
	_needs_title.visible = not list.is_empty()
	_needs_title.text = UiText.translate("household.needs")
	_materials_title.visible = not costs.is_empty()
	_materials_title.text = UiText.translate("household.materials")
	if is_maximum:
		_status.text = UiText.translate("household.maximum")
	elif report.get("is_waiting_for_materials", false):
		_status.text = UiText.translate("household.waiting_materials")
	else:
		_status.text = UiText.translate("household.growing" if all_met else "household.paused")


func get_status_text() -> String:
	return _status.text


func _need_entry(catalog: GameCatalog, need: Dictionary) -> Dictionary:
	var id: StringName = need["id"]
	var kind: StringName = need["kind"]
	var is_met: bool = need["is_met"]
	var state := IconStat.State.MET if is_met else IconStat.State.UNMET
	var met_text := UiText.translate("need_state.met" if is_met else "need_state.unmet")
	var current: int = need["current"]
	var required: int = need["required"]
	var entry: Dictionary
	match kind:
		HouseholdSystem.KIND_FOOD:
			entry = UiEntries.resource(catalog, id, UiText.resource_name(catalog, id), state)
			entry["hint"] = UiText.translate("info.need.food", {"state": met_text})
			entry["route"] = UiContent.building_route(UiContent.producer_of(catalog, id))
		HouseholdSystem.KIND_SERVICE:
			entry = UiEntries.make(id, UiIcons.interface(id), UiText.translate("service." + String(id)), "info.need.service", {"name": UiText.translate("service." + String(id)), "state": met_text}, state)
			entry["route"] = UiContent.building_route(_provider_of(catalog, id))
		HouseholdSystem.KIND_COMFORT:
			entry = UiEntries.make(id, UiIcons.interface(&"comfort"), "%d%%" % UiText.percent(current), "info.need.comfort", {"value": UiText.percent(required), "state": met_text}, state)
		HouseholdSystem.KIND_CLOTHING:
			entry = UiEntries.make(id, UiIcons.resource(id), "%d/%d" % [current, required], "info.need.clothing", {"count": current, "total": required, "state": met_text}, state)
			entry["route"] = UiContent.building_route(UiContent.producer_of(catalog, id))
		_:
			entry = UiEntries.make(id, UiIcons.interface(&"villager"), "%d/%d" % [current, required], "info.need.occupancy", {"count": current, "total": required, "state": met_text}, state)
	entry["id"] = id
	if is_met:
		entry.erase("route")
	return entry


func _provider_of(catalog: GameCatalog, service_id: StringName) -> StringName:
	for definition in catalog.buildings:
		if definition.service_id == service_id:
			return definition.id
	return &""
