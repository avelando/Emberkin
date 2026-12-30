class_name WorksPanel
extends SidePanel

signal building_selected(building_id: int)

var site_rows: Array[SiteRow] = []
var building_buttons: Array[Button] = []
var _button_targets: Array[int] = []
var _queue_title: Label
var _empty: Label
var _queue: VBoxContainer
var _all_title: Label
var _all: VBoxContainer


func _init() -> void:
	super()
	_queue_title = UiBuild.label(EmberTheme.HEADING)
	_empty = UiBuild.label(EmberTheme.SMALL, true)
	_queue = UiBuild.column()
	_all_title = UiBuild.label(EmberTheme.HEADING)
	_all = UiBuild.column()
	for node: Control in [_queue_title, _empty, _queue, _all_title, _all]:
		body.add_child(node)


func refresh() -> void:
	super()
	if not can_refresh():
		return
	set_title(UiText.translate("works.title"))
	_refresh_queue()
	_refresh_buildings()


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
	for index in building_buttons.size():
		var button := building_buttons[index]
		button.visible = index < built.size()
		if not button.visible:
			continue
		var building := built[index]
		_button_targets[index] = building.id
		button.text = "%s · %s\n%s" % [
			UiText.building_name(session.simulation.catalog, building.definition_id),
			UiText.translate("building.level", {"level": building.level}),
			UiText.block_reason(building.block_reason),
		]


func _add_building_button() -> void:
	var button := UiBuild.button()
	var index := building_buttons.size()
	button.pressed.connect(func() -> void: building_selected.emit(_button_targets[index]))
	_all.add_child(button)
	building_buttons.append(button)
	_button_targets.append(-1)
