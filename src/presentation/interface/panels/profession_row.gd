class_name ProfessionRow
extends PanelContainer

signal change_requested(profession_id: StringName, delta: int)

const FACT_ICONS: Dictionary[StringName, StringName] = {&"active": &"worker", &"idle": &"idle", &"slots": &"cat_housing"}

var profession_id: StringName
var minus_button: RepeatButton
var plus_button: RepeatButton
var portrait: IconStat
var _facts: Dictionary[StringName, Label] = {}
var _name: Label
var _count: Label


func _init() -> void:
	theme_type_variation = EmberTheme.CARD
	mouse_filter = Control.MOUSE_FILTER_PASS
	var layout := UiBuild.row()
	add_child(layout)
	portrait = IconStat.new()
	layout.add_child(portrait)
	var titles := UiBuild.column(UiMetrics.SMALL_GAP)
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(UiBuild.expand(titles))
	_name = UiBuild.label(EmberTheme.SMALL)
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(_name)
	var facts := UiBuild.row(UiMetrics.GAP)
	titles.add_child(facts)
	for fact: StringName in FACT_ICONS:
		var icon := UiBuild.picture(UiMetrics.ICON_SMALL)
		icon.texture = UiIcons.interface(FACT_ICONS[fact])
		facts.add_child(icon)
		var value := UiBuild.label(EmberTheme.SMALL)
		facts.add_child(value)
		_facts[fact] = value
	minus_button = _step_button(&"minus", -1)
	layout.add_child(minus_button)
	_count = UiBuild.label(EmberTheme.TITLE)
	_count.custom_minimum_size.x = UiMetrics.COUNT_WIDTH
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layout.add_child(_count)
	plus_button = _step_button(&"plus", 1)
	layout.add_child(plus_button)


func refresh(catalog: GameCatalog, index: int, summary: Dictionary) -> void:
	var definition := catalog.professions[index]
	profession_id = definition.id
	var entry: Dictionary = summary["professions"][definition.id]
	var display_name := UiText.translate(definition.name_key)
	var values := entry.duplicate()
	values["about"] = UiText.translate("info.profession." + String(definition.id))
	portrait.show_entry({"id": definition.id, "icon": UiIcons.profession(definition.id), "title": display_name, "hint": UiText.translate("info.profession_counts", values)})
	_name.text = display_name
	_count.text = str(entry["assigned"])
	for fact: StringName in FACT_ICONS:
		_facts[fact].text = str(entry[String(fact)])
	minus_button.disabled = entry["assigned"] <= 0
	plus_button.disabled = summary["unassigned"] <= 0


func get_fact_text(fact: StringName) -> String:
	return _facts[fact].text


func get_count_text() -> String:
	return _count.text


func _step_button(icon: StringName, delta: int) -> RepeatButton:
	var button := RepeatButton.new()
	UiBuild.set_icon(button, UiIcons.interface(icon), UiMetrics.ICON_STAT)
	button.stepped.connect(func() -> void: change_requested.emit(profession_id, delta))
	return button
