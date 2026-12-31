class_name ProductionSection
extends PanelSection

signal recipe_chosen(recipe_id: StringName)

const AUTOMATIC := &""

var recipe_buttons: Array[Button] = []
var flow_stats: StatStrip
var cargo: CargoLine
var _current: Label
var _progress: ProgressBar
var _choice_title: Label
var _choices: HFlowContainer
var _recipe_ids: Array[StringName] = []


func _init() -> void:
	super()
	_current = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_current)
	flow_stats = StatStrip.new()
	layout.add_child(flow_stats)
	_progress = UiBuild.progress()
	layout.add_child(_progress)
	cargo = CargoLine.new()
	layout.add_child(cargo)
	_choice_title = UiBuild.label(EmberTheme.SMALL)
	layout.add_child(_choice_title)
	_choices = UiBuild.flow()
	layout.add_child(_choices)


func refresh(simulation: VillageSimulation, building: BuildingState, level: BuildingLevelDefinition) -> void:
	var catalog := simulation.catalog
	set_heading(&"cat_materials", UiText.translate("building.production"))
	var active := catalog.get_recipe(building.active_recipe_id) if building.active_recipe_id != &"" else null
	_current.text = UiText.translate("building.idle_production") if active == null else UiText.translate("building.producing", {"recipe": UiText.translate(active.name_key)})
	var entries: Array[Dictionary] = []
	if active != null:
		for resource_id in active.inputs:
			var entry := UiEntries.resource(catalog, resource_id, "−%d" % active.inputs[resource_id])
			entry["id"] = StringName("in_" + String(resource_id))
			entries.append(entry)
		for resource_id in active.outputs:
			entries.append(UiEntries.resource(catalog, resource_id, "+%d" % active.outputs[resource_id]))
	flow_stats.show_entries(entries)
	_progress.value = simulation.get_production_progress(building.id)
	cargo.show_next_arrival(simulation, building.id)
	var is_choosable := level.recipe_ids.size() > 1
	_choice_title.visible = is_choosable
	_choices.visible = is_choosable
	if not is_choosable:
		return
	_choice_title.text = UiText.translate("building.recipe_choice")
	_recipe_ids = [AUTOMATIC]
	_recipe_ids.append_array(level.recipe_ids)
	while recipe_buttons.size() < _recipe_ids.size():
		_add_recipe_button()
	for index in recipe_buttons.size():
		var button := recipe_buttons[index]
		button.visible = index < _recipe_ids.size()
		if not button.visible:
			continue
		var recipe_id := _recipe_ids[index]
		var icon := UiIcons.interface(&"automatic")
		var key := "recipe.automatic"
		if recipe_id != AUTOMATIC:
			var recipe := catalog.get_recipe(recipe_id)
			key = recipe.name_key
			icon = UiIcons.resource(recipe.outputs.keys()[0])
		if button.icon != icon:
			UiBuild.set_icon(button, icon, UiMetrics.ICON_STAT)
		var is_selected := building.selected_recipe_id == recipe_id
		UiBuild.caption(button, ("✓ " if is_selected else "") + UiText.translate(key))
		button.theme_type_variation = EmberTheme.TAB_SELECTED if is_selected else EmberTheme.TAB


func get_current_text() -> String:
	return _current.text


func get_progress() -> float:
	return _progress.value


func get_recipe_button(recipe_id: StringName) -> Button:
	var index := _recipe_ids.find(recipe_id)
	return recipe_buttons[index] if index >= 0 else null


func _add_recipe_button() -> void:
	var button := UiBuild.button(EmberTheme.TAB)
	button.custom_minimum_size.x = UiMetrics.CARD_WIDTH - UiMetrics.LARGE_GAP * 2
	var index := recipe_buttons.size()
	button.pressed.connect(func() -> void: recipe_chosen.emit(_recipe_ids[index]))
	_choices.add_child(button)
	recipe_buttons.append(button)
