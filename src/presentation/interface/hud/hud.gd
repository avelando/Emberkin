class_name Hud
extends Control

signal resource_selected(resource_id: StringName)
signal panel_requested(panel: StringName)

const POPULATION := &"population"
const BUILD := &"build"
const WORKS := &"works"
const SETTINGS := &"settings"
const TOOLBAR: Dictionary[StringName, String] = {
	BUILD: "hud.build",
	POPULATION: "hud.villagers",
	WORKS: "hud.works",
	SETTINGS: "hud.settings",
}

var session: VillageSession
var chips: Array[ResourceChip] = []
var season_card: SeasonCard
var needs_list: NeedsList
var population_button: Button
var toolbar: HBoxContainer
var toolbar_buttons: Dictionary[StringName, Button] = {}
var _top_bar: HBoxContainer
var _chip_row: HBoxContainer
var _population_title: Label
var _population_detail: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top_bar()
	_build_side_column()
	_build_toolbar()


func bind(village_session: VillageSession) -> void:
	session = village_session


func refresh() -> void:
	if session == null or session.simulation == null:
		return
	var simulation := session.simulation
	_ensure_chips(simulation.catalog.resources.size())
	for index in chips.size():
		chips[index].refresh(simulation, index)
	season_card.refresh(simulation)
	needs_list.refresh(simulation)
	var summary := simulation.get_population_summary()
	_population_title.text = UiText.translate("hud.population", {"total": summary["total"]})
	_population_detail.text = UiText.translate("hud.population_detail", summary)
	for panel: StringName in toolbar_buttons:
		toolbar_buttons[panel].text = UiText.translate(TOOLBAR[panel])


func get_population_lines() -> PackedStringArray:
	return [_population_title.text, _population_detail.text]


func _build_top_bar() -> void:
	_top_bar = UiBuild.row()
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_bottom = UiMetrics.TOP_BAR_HEIGHT
	add_child(_top_bar)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_top_bar.add_child(UiBuild.expand(scroll))
	_chip_row = UiBuild.row()
	_chip_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_chip_row)
	season_card = SeasonCard.new()
	_top_bar.add_child(season_card)


func _build_side_column() -> void:
	var column := UiBuild.column()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.position.y = UiMetrics.TOP_BAR_HEIGHT + UiMetrics.SCREEN_MARGIN
	column.custom_minimum_size.x = UiMetrics.SIDE_COLUMN_WIDTH
	add_child(column)
	population_button = UiBuild.button()
	population_button.custom_minimum_size = Vector2(UiMetrics.SIDE_COLUMN_WIDTH, UiMetrics.TOUCH_TARGET)
	population_button.pressed.connect(func() -> void: panel_requested.emit(POPULATION))
	column.add_child(population_button)
	var text := UiBuild.column(0)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	population_button.add_child(text)
	_population_title = UiBuild.label(EmberTheme.HEADING)
	_population_detail = UiBuild.label(EmberTheme.SMALL)
	for label: Label in [_population_title, _population_detail]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_child(label)
	needs_list = NeedsList.new()
	column.add_child(needs_list)


func _build_toolbar() -> void:
	toolbar = UiBuild.row()
	toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	toolbar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(toolbar)
	for panel: StringName in TOOLBAR:
		var button := UiBuild.button(EmberTheme.PRIMARY if panel == BUILD else &"")
		button.custom_minimum_size.x = UiMetrics.TOOLBAR_BUTTON_WIDTH
		button.pressed.connect(func() -> void: panel_requested.emit(panel))
		toolbar.add_child(button)
		toolbar_buttons[panel] = button


func _ensure_chips(count: int) -> void:
	while chips.size() < count:
		var chip := ResourceChip.new()
		var index := chips.size()
		chip.pressed.connect(func() -> void: resource_selected.emit(chips[index].resource_id))
		_chip_row.add_child(chip)
		chips.append(chip)
