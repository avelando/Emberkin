class_name UpgradeSection
extends PanelSection

signal upgrade_requested

var button: Button
var effects: StatStrip
var cost: StatStrip
var _status: Label


func _init() -> void:
	super()
	effects = StatStrip.new()
	layout.add_child(effects)
	cost = StatStrip.new()
	layout.add_child(cost)
	_status = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_status)
	button = UiBuild.icon_button(UiIcons.interface(&"upgrade"), EmberTheme.PRIMARY, false)
	button.pressed.connect(func() -> void: upgrade_requested.emit())
	layout.add_child(button)


func refresh(simulation: VillageSimulation, building: BuildingState) -> void:
	var catalog := simulation.catalog
	var definition := catalog.get_building(building.definition_id)
	var next := definition.get_level(building.level + 1)
	var is_available := next != null
	button.visible = is_available
	if not is_available:
		set_heading(&"confirm", UiText.translate("building.max_level"))
		effects.show_entries([])
		cost.show_entries([])
		_status.visible = false
		return
	set_heading(&"upgrade", UiText.translate("building.upgrade", {"level": building.level + 1}))
	var entries := UiEntries.functions(catalog, definition, next)
	entries.append(UiEntries.work_time(next))
	effects.show_entries(entries)
	cost.show_entries(UiEntries.costs(simulation, next.cost))
	var check := simulation.check_upgrade(building.id)
	_status.visible = true
	_status.theme_type_variation = EmberTheme.SMALL if check.is_ok() else EmberTheme.WARNING
	_status.text = UiText.translate("building.upgrade_ready") if check.is_ok() else UiText.describe_result(catalog, check)
	button.text = UiText.translate("building.upgrade_action")
	button.disabled = not check.is_ok()


func get_status_text() -> String:
	return _status.text if _status.visible else get_heading()
