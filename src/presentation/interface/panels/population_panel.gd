class_name PopulationPanel
extends SidePanel

const STATS: Array[StringName] = [&"total", &"unassigned", &"posts", &"housing", &"camping", &"without_clothes"]

var rows: Array[ProfessionRow] = []
var _stat_names: Dictionary[StringName, Label] = {}
var _stat_values: Dictionary[StringName, Label] = {}
var _row_list: VBoxContainer
var _hint: Label


func _init() -> void:
	super()
	var card := UiBuild.card()
	body.add_child(card)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(grid)
	for stat in STATS:
		var stat_name := UiBuild.label(EmberTheme.SMALL)
		var value := UiBuild.label(EmberTheme.VALUE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(UiBuild.expand(stat_name))
		grid.add_child(value)
		_stat_names[stat] = stat_name
		_stat_values[stat] = value
	_row_list = UiBuild.column()
	body.add_child(_row_list)
	_hint = UiBuild.label(EmberTheme.SMALL, true)
	body.add_child(_hint)


func refresh() -> void:
	super()
	if not can_refresh():
		return
	var catalog := session.simulation.catalog
	var summary := session.simulation.get_population_summary()
	set_title(UiText.translate("population.title"))
	var values := {
		&"total": str(summary["total"]),
		&"unassigned": str(summary["unassigned"]),
		&"posts": UiText.translate("population.posts_value", {"occupied": summary["occupied_slots"], "total": summary["total_slots"]}),
		&"housing": str(summary["housing_capacity"]),
		&"camping": str(summary["camping"]),
		&"without_clothes": str(summary["without_winter_clothes"]),
	}
	for stat in STATS:
		_stat_names[stat].text = UiText.translate("population." + String(stat))
		_stat_values[stat].text = values[stat]
	while rows.size() < catalog.professions.size():
		var row := ProfessionRow.new()
		row.change_requested.connect(_on_change_requested)
		_row_list.add_child(row)
		rows.append(row)
	for index in rows.size():
		rows[index].refresh(catalog, index, summary)
	_hint.text = UiText.translate("population.hint")


func get_stat_text(stat: StringName) -> String:
	return _stat_values[stat].text


func get_row(profession_id: StringName) -> ProfessionRow:
	for row in rows:
		if row.profession_id == profession_id:
			return row
	return null


func _on_change_requested(profession_id: StringName, delta: int) -> void:
	var entry: Dictionary = session.simulation.get_population_summary()["professions"][profession_id]
	session.set_profession_count(profession_id, maxi(0, entry["assigned"] + delta))
	refresh()
