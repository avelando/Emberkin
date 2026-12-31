class_name ServiceSection
extends PanelSection

var stats: StatStrip
var _progress: ProgressBar


func _init() -> void:
	super()
	stats = StatStrip.new()
	layout.add_child(stats)
	_progress = UiBuild.progress()
	layout.add_child(_progress)


func refresh(simulation: VillageSimulation, service_id: StringName, reach_people: int = -1) -> void:
	var report := simulation.get_service_report(service_id)
	var name := UiText.translate("service." + String(service_id))
	set_heading(service_id, name)
	var served: int = report["people_served"]
	var total: int = report["people_total"]
	var capacity: int = report["capacity_now"]
	var full: int = report["capacity_full_staff"]
	var entries: Array[Dictionary] = [
		UiEntries.make(&"served", UiIcons.interface(&"villagers"), "%d/%d" % [served, total], "info.served", {"count": served, "total": total}, IconStat.State.MET if served >= total else IconStat.State.UNMET),
		UiEntries.make(&"capacity", UiIcons.interface(service_id), str(capacity), "info.capacity", {"value": capacity}),
		UiEntries.make(&"capacity_full", UiIcons.interface(&"worker"), str(full), "info.capacity_full", {"value": full}),
	]
	if reach_people >= 0:
		entries.append(UiEntries.make(&"reach", UiIcons.interface(&"reach"), str(reach_people), "info.reach", {"value": reach_people}))
	stats.show_entries(entries)
	_progress.value = float(served) / float(total) if total > 0 else 0.0
