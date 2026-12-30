class_name BuildCard
extends PanelContainer

signal chosen(definition_id: StringName)

var definition_id: StringName
var button: Button
var cost: AmountChips
var _badge: IconBadge
var _name: Label
var _detail: Label
var _effects: Label
var _status: Label


func _init() -> void:
	theme_type_variation = EmberTheme.CARD
	mouse_filter = Control.MOUSE_FILTER_PASS
	var layout := UiBuild.column(UiMetrics.SMALL_GAP)
	add_child(layout)
	var header := UiBuild.row()
	layout.add_child(header)
	_badge = IconBadge.new()
	header.add_child(_badge)
	var titles := UiBuild.column(0)
	header.add_child(UiBuild.expand(titles))
	_name = UiBuild.label(EmberTheme.HEADING, true)
	titles.add_child(_name)
	_detail = UiBuild.label(EmberTheme.SMALL, true)
	titles.add_child(_detail)
	_effects = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_effects)
	cost = AmountChips.new()
	layout.add_child(cost)
	var footer := UiBuild.row()
	layout.add_child(footer)
	_status = UiBuild.label(EmberTheme.SMALL, true)
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(_status)
	button = UiBuild.button(EmberTheme.PRIMARY)
	button.pressed.connect(func() -> void: chosen.emit(definition_id))
	footer.add_child(button)


func refresh(simulation: VillageSimulation, definition: BuildingDefinition, index: int) -> void:
	definition_id = definition.id
	var catalog := simulation.catalog
	var level := definition.get_level(1)
	var option := VillageQueries.check_build_option(simulation, definition)
	var display_name := UiText.translate(definition.name_key)
	_badge.show_identity(display_name, level.texture, UiPalette.badge_color(index))
	_name.text = display_name
	var is_maxed := option.code == CommandResult.Code.MAX_COUNT_REACHED
	_detail.text = UiText.translate("build.count", {"count": VillageQueries.count_buildings(simulation, definition.id)})
	if not is_maxed:
		var work_time := UiText.duration(level.construction_work_seconds * UiText.MILLISECONDS_PER_SECOND)
		_detail.text += " · " + UiText.translate("build.time", {"time": work_time})
	_effects.text = " · ".join(UiText.effects(catalog, level))
	_effects.visible = not is_maxed and not _effects.text.is_empty()
	cost.visible = not is_maxed
	cost.show_amounts(catalog, level.cost, VillageQueries.find_missing(simulation, level.cost))
	_status.theme_type_variation = EmberTheme.SMALL if option.is_ok() or is_maxed else EmberTheme.WARNING
	_status.text = UiText.translate("build.ready") if option.is_ok() else UiText.describe_result(catalog, option)
	button.text = UiText.translate("build.action")
	button.visible = not is_maxed
	button.disabled = not option.is_ok()


func get_status_text() -> String:
	return _status.text
