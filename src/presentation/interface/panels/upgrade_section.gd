class_name UpgradeSection
extends PanelContainer

signal upgrade_requested

var button: Button
var cost: AmountChips
var _title: Label
var _effects: VBoxContainer
var _status: Label


func _init() -> void:
	theme_type_variation = EmberTheme.CARD
	mouse_filter = Control.MOUSE_FILTER_PASS
	var layout := UiBuild.column()
	add_child(layout)
	_title = UiBuild.label(EmberTheme.HEADING, true)
	_effects = UiBuild.column(0)
	cost = AmountChips.new()
	_status = UiBuild.label(EmberTheme.SMALL, true)
	button = UiBuild.button(EmberTheme.PRIMARY)
	button.pressed.connect(func() -> void: upgrade_requested.emit())
	for node: Control in [_title, _effects, cost, _status, button]:
		layout.add_child(node)


func refresh(simulation: VillageSimulation, building: BuildingState) -> void:
	var catalog := simulation.catalog
	var definition := catalog.get_building(building.definition_id)
	var next := definition.get_level(building.level + 1)
	var is_available := next != null
	_effects.visible = is_available
	cost.visible = is_available
	button.visible = is_available
	if not is_available:
		_title.text = UiText.translate("building.max_level")
		_status.visible = false
		return
	_status.visible = true
	_title.text = UiText.translate("building.upgrade", {"level": building.level + 1})
	var lines := UiText.effects(catalog, next)
	lines.append(UiText.translate("build.time", {"time": UiText.duration(next.construction_work_seconds * UiText.MILLISECONDS_PER_SECOND)}))
	UiBuild.set_lines(_effects, lines, EmberTheme.SMALL)
	var check := simulation.check_upgrade(building.id)
	cost.show_amounts(catalog, next.cost, VillageQueries.find_missing(simulation, next.cost))
	_status.theme_type_variation = EmberTheme.SMALL if check.is_ok() else EmberTheme.WARNING
	_status.text = UiText.translate("building.upgrade_ready") if check.is_ok() else UiText.describe_result(catalog, check)
	button.text = UiText.translate("building.upgrade_action")
	button.disabled = not check.is_ok()


func get_status_text() -> String:
	return _status.text if _status.visible else _title.text
