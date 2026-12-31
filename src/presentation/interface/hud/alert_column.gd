class_name AlertColumn
extends VBoxContainer

const MAXIMUM_ENTRIES := 4
const STATES: Dictionary[int, IconStat.State] = {
	NeedsSystem.Severity.CRITICAL: IconStat.State.CRITICAL,
	NeedsSystem.Severity.WARNING: IconStat.State.WARNING,
	NeedsSystem.Severity.INFO: IconStat.State.INFO,
}

var badges: Array[IconStat] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", UiMetrics.GAP)
	for index in MAXIMUM_ENTRIES:
		var badge := IconStat.new(true, UiMetrics.ICON_ACTION, EmberTheme.CHIP)
		badge.visible = false
		add_child(badge)
		badges.append(badge)


func refresh(simulation: VillageSimulation) -> void:
	var needs := most_urgent(simulation.get_needs())
	for index in MAXIMUM_ENTRIES:
		badges[index].visible = index < needs.size()
		if badges[index].visible:
			badges[index].show_entry(describe(simulation.catalog, needs[index]))


func get_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for badge in badges:
		if badge.visible:
			ids.append(badge.entry["id"])
	return ids


static func describe(catalog: GameCatalog, need: Dictionary) -> Dictionary:
	var id: StringName = need["id"]
	var entry := {
		"id": id,
		"icon": UiContent.need_icon(need),
		"state": STATES[need["severity"]],
		"title": UiText.translate("alert." + String(id)),
		"hint": UiText.need(catalog, need),
	}
	var route := UiContent.need_route(catalog, need)
	if not route.is_empty():
		entry["route"] = route
	return entry


static func most_urgent(needs: Array[Dictionary]) -> Array[Dictionary]:
	var ordered: Array[Dictionary] = []
	for severity: int in [NeedsSystem.Severity.CRITICAL, NeedsSystem.Severity.WARNING, NeedsSystem.Severity.INFO]:
		for need in needs:
			if need["severity"] == severity:
				ordered.append(need)
	return ordered.slice(0, MAXIMUM_ENTRIES)
