class_name ProfessionRow
extends PanelContainer

signal change_requested(profession_id: StringName, delta: int)

var profession_id: StringName
var minus_button: RepeatButton
var plus_button: RepeatButton
var _badge: IconBadge
var _name: Label
var _count: Label
var _detail: Label


func _init() -> void:
	theme_type_variation = EmberTheme.CARD
	mouse_filter = Control.MOUSE_FILTER_PASS
	var layout := UiBuild.column(UiMetrics.SMALL_GAP)
	add_child(layout)
	var header := UiBuild.row()
	layout.add_child(header)
	_badge = IconBadge.new()
	header.add_child(_badge)
	_name = UiBuild.label(EmberTheme.HEADING)
	header.add_child(UiBuild.expand(_name))
	minus_button = _step_button("−", -1)
	header.add_child(minus_button)
	_count = UiBuild.label(EmberTheme.TITLE)
	_count.custom_minimum_size.x = UiMetrics.COUNT_WIDTH
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(_count)
	plus_button = _step_button("+", 1)
	header.add_child(plus_button)
	_detail = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_detail)


func refresh(catalog: GameCatalog, index: int, summary: Dictionary) -> void:
	var definition := catalog.professions[index]
	profession_id = definition.id
	var entry: Dictionary = summary["professions"][definition.id]
	var display_name := UiText.translate(definition.name_key)
	_badge.show_identity(display_name, definition.icon, UiPalette.badge_color(index + 1))
	_name.text = display_name
	_count.text = str(entry["assigned"])
	_detail.text = UiText.translate("population.profession_detail", entry)
	minus_button.disabled = entry["assigned"] <= 0
	plus_button.disabled = summary["unassigned"] <= 0


func get_count_text() -> String:
	return _count.text


func get_detail_text() -> String:
	return _detail.text


func _step_button(symbol: String, delta: int) -> RepeatButton:
	var button := RepeatButton.new()
	button.text = symbol
	button.stepped.connect(func() -> void: change_requested.emit(profession_id, delta))
	return button
