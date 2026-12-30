class_name CarelessStrategy
extends BalanceStrategy


func get_id() -> String:
	return "careless"


func get_wait_ms() -> int:
	return 5 * MINUTE_MS


func act() -> void:
	var hungry := actions.get_need_severity(&"food") >= 1
	var short_of_slots := actions.get_slots(actions.FARMER) <= actions.get_population() * 2 / 3
	if actions.count(&"farm") == 0 or (hungry and short_of_slots and actions.count_sites() == 0):
		actions.place(&"farm")
	var targets := {actions.BUILDER: actions.get_builder_demand()}
	targets[actions.FARMER] = actions.get_slots(actions.FARMER, false)
	actions.assign(targets)
	actions.select_recipe(&"farm", &"grow_grain")
