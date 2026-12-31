class_name ConstructionSection
extends PanelSection

signal cancel_requested

var cancel_button: Button
var stats: StatStrip
var _progress: ProgressBar
var _status: Label


func _init() -> void:
	super()
	_progress = UiBuild.progress()
	layout.add_child(_progress)
	stats = StatStrip.new()
	layout.add_child(stats)
	_status = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_status)
	cancel_button = UiBuild.icon_button(UiIcons.interface(&"cancel"), EmberTheme.DANGER, false)
	cancel_button.pressed.connect(func() -> void: cancel_requested.emit())
	layout.add_child(cancel_button)


func refresh(simulation: VillageSimulation, building: BuildingState) -> void:
	var construction := building.construction
	if construction == null:
		return
	if building.level == 0:
		set_heading(&"build", UiText.translate("building.construction_new"))
	else:
		set_heading(&"upgrade", UiText.translate("building.construction_upgrade", {"level": construction.target_level}))
	var ratio := simulation.get_construction_progress(building.id)
	_progress.value = ratio
	var builders := 0
	for villager in simulation.get_workers(building.id):
		builders += int(villager.profession_id == SimulationContext.BUILDER_PROFESSION)
	var slots := simulation.catalog.get_building(building.definition_id).builder_slots
	var percent := floori(ratio * 100.0)
	var entries: Array[Dictionary] = [
		UiEntries.make(&"progress", UiIcons.interface(&"time"), "%d%%" % percent, "info.progress", {"value": percent}),
		UiEntries.make(&"builders", UiIcons.profession(&"builder"), "%d/%d" % [builders, slots], "info.builders", {"count": builders, "slots": slots}, IconStat.State.WARNING if construction.is_active and builders == 0 else IconStat.State.NONE),
	]
	if construction.is_active and builders == 0:
		entries[1]["route"] = UiContent.jobs_route()
	stats.show_entries(entries)
	if not construction.is_active:
		_status.text = UiText.translate("building.construction_waiting")
	elif builders == 0:
		_status.text = UiText.translate("works.no_builders")
	else:
		_status.text = UiText.translate("building.building_now")
	cancel_button.text = UiText.translate("building.cancel")


func get_status_text() -> String:
	return _status.text


func get_progress() -> float:
	return _progress.value
