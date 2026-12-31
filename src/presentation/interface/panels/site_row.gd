class_name SiteRow
extends PanelContainer

signal opened(building_id: int)

var building_id: int = -1
var open_button: Button
var _picture: TextureRect
var _name: Label
var _progress: ProgressBar
var _status: Label


func _init() -> void:
	theme_type_variation = EmberTheme.CARD
	mouse_filter = Control.MOUSE_FILTER_PASS
	var row := UiBuild.row()
	add_child(row)
	_picture = UiBuild.picture(UiMetrics.TOUCH_TARGET)
	row.add_child(_picture)
	var layout := UiBuild.column(UiMetrics.SMALL_GAP)
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(UiBuild.expand(layout))
	_name = UiBuild.label(EmberTheme.HEADING, true)
	layout.add_child(_name)
	_progress = UiBuild.progress()
	layout.add_child(_progress)
	_status = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_status)
	open_button = UiBuild.icon_button(UiIcons.interface(&"locate"))
	open_button.pressed.connect(func() -> void: opened.emit(building_id))
	row.add_child(open_button)


func refresh(simulation: VillageSimulation, building: BuildingState) -> void:
	building_id = building.id
	var construction := building.construction
	var definition := simulation.catalog.get_building(building.definition_id)
	var level := definition.get_level(maxi(1, building.level))
	_picture.texture = level.texture if level.texture != null else UiContent.category_icon(UiContent.build_category(simulation.catalog, definition))
	var display_name := UiText.translate(definition.name_key)
	if building.level > 0:
		display_name += " · " + UiText.translate("building.level", {"level": construction.target_level})
	_name.text = display_name
	_progress.value = simulation.get_construction_progress(building.id)
	var builders := 0
	for villager in simulation.get_workers(building.id):
		builders += int(villager.profession_id == SimulationContext.BUILDER_PROFESSION)
	if not construction.is_active:
		_status.text = UiText.translate("works.waiting")
	elif builders == 0:
		_status.text = UiText.translate("works.no_builders")
	else:
		_status.text = UiText.translate("works.active", {"count": builders})
	open_button.tooltip_text = UiText.translate("works.open")


func get_lines() -> PackedStringArray:
	return [_name.text, _status.text]
