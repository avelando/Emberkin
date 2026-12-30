class_name ConstructionSection
extends PanelContainer

signal cancel_requested

var cancel_button: Button
var _title: Label
var _progress: ProgressBar
var _status: Label


func _init() -> void:
	theme_type_variation = EmberTheme.CARD
	mouse_filter = Control.MOUSE_FILTER_PASS
	var layout := UiBuild.column()
	add_child(layout)
	_title = UiBuild.label(EmberTheme.HEADING, true)
	_progress = UiBuild.progress()
	_status = UiBuild.label(EmberTheme.SMALL, true)
	cancel_button = UiBuild.button(EmberTheme.DANGER)
	cancel_button.pressed.connect(func() -> void: cancel_requested.emit())
	for node: Control in [_title, _progress, _status, cancel_button]:
		layout.add_child(node)


func refresh(simulation: VillageSimulation, building: BuildingState) -> void:
	var construction := building.construction
	if construction == null:
		return
	if building.level == 0:
		_title.text = UiText.translate("building.construction_new")
	else:
		_title.text = UiText.translate("building.construction_upgrade", {"level": construction.target_level})
	_progress.value = simulation.get_construction_progress(building.id)
	if construction.is_active:
		var builders := 0
		for villager in simulation.get_workers(building.id):
			builders += int(villager.profession_id == SimulationContext.BUILDER_PROFESSION)
		_status.text = UiText.translate("building.builders", {
			"count": builders,
			"slots": simulation.catalog.get_building(building.definition_id).builder_slots,
		})
		if builders == 0:
			_status.text += "\n" + UiText.translate("works.no_builders")
	else:
		_status.text = UiText.translate("building.construction_waiting")
	cancel_button.text = UiText.translate("building.cancel")


func get_status_text() -> String:
	return _status.text


func get_progress() -> float:
	return _progress.value
