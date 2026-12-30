class_name SingleResourceStrategy
extends BalanceStrategy

var _definition_id: StringName
var _profession_id: StringName
var _recipe_id: StringName
var _id: String


func _init(strategy_id: String, definition_id: StringName, profession_id: StringName, recipe_id: StringName) -> void:
	_id = strategy_id
	_definition_id = definition_id
	_profession_id = profession_id
	_recipe_id = recipe_id


func get_id() -> String:
	return _id


func get_wait_ms() -> int:
	return 5 * MINUTE_MS


func act() -> void:
	var slots := actions.get_slots(_profession_id)
	if actions.count_sites() == 0 and slots < actions.get_population():
		actions.place(_definition_id)
	var targets := {actions.BUILDER: actions.get_builder_demand()}
	targets[_profession_id] = actions.get_slots(_profession_id, false)
	actions.assign(targets)
	actions.select_recipe(_definition_id, _recipe_id)
