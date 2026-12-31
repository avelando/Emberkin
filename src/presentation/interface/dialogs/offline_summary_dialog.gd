class_name OfflineSummaryDialog
extends ModalDialog

var continue_button: Button
var gains: StatStrip
var losses: StatStrip
var _lines: VBoxContainer
var _resources_title: Label
var _events: VBoxContainer
var _shown_summary: OfflineSummary
var _shown_window: OfflineWindow


func _init() -> void:
	super()
	_lines = UiBuild.column()
	body.add_child(_lines)
	var card := UiBuild.card()
	body.add_child(card)
	var changes := UiBuild.column()
	card.add_child(changes)
	_resources_title = UiBuild.label(EmberTheme.HEADING, true)
	gains = StatStrip.new()
	losses = StatStrip.new()
	for node: Control in [_resources_title, gains, losses]:
		changes.add_child(node)
	_events = UiBuild.column(UiMetrics.SMALL_GAP)
	body.add_child(_events)
	continue_button = add_button(EmberTheme.PRIMARY)
	UiBuild.set_icon(continue_button, UiIcons.interface(&"confirm"), UiMetrics.ICON_STAT, false)
	continue_button.pressed.connect(close)


func show_summary(simulation: VillageSimulation, summary: OfflineSummary, window: OfflineWindow) -> void:
	_shown_summary = summary
	_shown_window = window
	refresh(simulation)
	open()


func refresh(simulation: VillageSimulation) -> void:
	if _shown_summary == null:
		return
	set_title(UiText.translate("offline.title"))
	continue_button.text = UiText.translate("offline.continue")
	var lines: PackedStringArray = [UiText.translate("offline.away", {"time": UiText.duration(_shown_summary.elapsed_ms)})]
	if _shown_window.was_clamped:
		lines.append(UiText.translate("offline.clamped", {"time": UiText.duration(_shown_window.elapsed_ms)}))
	UiBuild.set_lines(_lines, lines, &"")
	var gained := {}
	var lost := {}
	for resource_id in _shown_summary.resource_differences:
		var difference := _shown_summary.resource_differences[resource_id]
		if difference > 0:
			gained[resource_id] = difference
		else:
			lost[resource_id] = -difference
	_resources_title.text = UiText.translate("offline.no_changes" if gained.is_empty() and lost.is_empty() else "offline.resources")
	gains.show_entries(UiEntries.amounts(simulation.catalog, gained, "+"))
	losses.show_entries(UiEntries.amounts(simulation.catalog, lost, "−"))
	UiBuild.set_lines(_events, _describe_events(simulation), &"")


func get_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for container: VBoxContainer in [_lines, _events]:
		for child: Label in container.get_children():
			if child.visible:
				lines.append(child.text)
	return lines


func _describe_events(simulation: VillageSimulation) -> PackedStringArray:
	var catalog := simulation.catalog
	var lines: PackedStringArray = []
	if not _shown_summary.constructions_completed.is_empty():
		lines.append(UiText.translate("offline.constructions"))
		for entry in _shown_summary.constructions_completed:
			var building := simulation.state.find_building(entry["details"]["building_id"])
			if building != null:
				lines.append("• " + UiText.translate("offline.construction_entry", {
					"name": UiText.building_name(catalog, building.definition_id),
					"level": entry["details"]["level"],
				}))
	var names: PackedStringArray = []
	for entry in _shown_summary.arrivals:
		var villager := simulation.state.find_villager(entry["details"]["villager_id"])
		if villager != null:
			names.append(villager.given_name)
	if not names.is_empty():
		lines.append(UiText.translate("offline.arrivals") + ": " + ", ".join(names))
	if _shown_summary.seasons_passed > 0:
		lines.append(UiText.translate("offline.seasons", {"count": _shown_summary.seasons_passed}))
	var shortages := {}
	for notice in _shown_summary.shortages:
		var resource_id: StringName = notice["details"]["resource_id"]
		shortages[resource_id] = shortages.get(resource_id, 0) + notice["count"]
	if not shortages.is_empty():
		lines.append(UiText.translate("offline.shortages"))
		for resource_id: StringName in shortages:
			lines.append("• " + UiText.translate("offline.shortage_entry", {
				"name": UiText.resource_name(catalog, resource_id),
				"count": shortages[resource_id],
			}))
	var full: PackedStringArray = []
	for notice in _shown_summary.storage_full_notices:
		var building := simulation.state.find_building(notice["details"]["building_id"])
		if building != null:
			var display_name := UiText.building_name(catalog, building.definition_id)
			if not full.has(display_name):
				full.append(display_name)
	if not full.is_empty():
		lines.append(UiText.translate("offline.storage") + ": " + ", ".join(full))
	return lines
