class_name ProductionSection
extends PanelContainer

signal recipe_chosen(recipe_id: StringName)

const AUTOMATIC := &""

var recipe_buttons: Array[Button] = []
var _title: Label
var _current: Label
var _progress: ProgressBar
var _choice_title: Label
var _choices: VBoxContainer
var _recipe_ids: Array[StringName] = []


func _init() -> void:
	theme_type_variation = EmberTheme.CARD
	mouse_filter = Control.MOUSE_FILTER_PASS
	var layout := UiBuild.column()
	add_child(layout)
	_title = UiBuild.label(EmberTheme.HEADING)
	_current = UiBuild.label(EmberTheme.SMALL, true)
	_progress = UiBuild.progress()
	_choice_title = UiBuild.label(EmberTheme.SMALL)
	_choices = UiBuild.column()
	for node: Control in [_title, _current, _progress, _choice_title, _choices]:
		layout.add_child(node)


func refresh(simulation: VillageSimulation, building: BuildingState, level: BuildingLevelDefinition) -> void:
	var catalog := simulation.catalog
	_title.text = UiText.translate("building.production")
	if building.active_recipe_id == &"":
		_current.text = UiText.translate("building.idle_production")
	else:
		var recipe := catalog.get_recipe(building.active_recipe_id)
		_current.text = UiText.translate("building.producing", {"recipe": UiText.translate(recipe.name_key)})
	_progress.value = simulation.get_production_progress(building.id)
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
		var key := "recipe.automatic" if recipe_id == AUTOMATIC else catalog.get_recipe(recipe_id).name_key
		var is_selected := building.selected_recipe_id == recipe_id
		button.set_pressed_no_signal(is_selected)
		button.text = ("✓ " if is_selected else "") + UiText.translate(key)
		button.theme_type_variation = EmberTheme.PRIMARY if is_selected else &""


func get_current_text() -> String:
	return _current.text


func get_progress() -> float:
	return _progress.value


func get_recipe_button(recipe_id: StringName) -> Button:
	var index := _recipe_ids.find(recipe_id)
	return recipe_buttons[index] if index >= 0 else null


func _add_recipe_button() -> void:
	var button := UiBuild.button()
	button.toggle_mode = true
	var index := recipe_buttons.size()
	button.pressed.connect(func() -> void: recipe_chosen.emit(_recipe_ids[index]))
	_choices.add_child(button)
	recipe_buttons.append(button)
