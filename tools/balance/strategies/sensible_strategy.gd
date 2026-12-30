class_name SensibleStrategy
extends BalanceStrategy

const UPGRADE_ORDER: Array[StringName] = [&"warehouse", &"farm", &"lumber_hut", &"textile_workshop", &"campfire", &"builder_workshop", &"house"]

var _farmers: int = 4
var _lumberjacks: int = 3
var _decisions: int = 0


func get_id() -> String:
	return "sensible"


func get_wait_ms() -> int:
	return 2 * MINUTE_MS


func act() -> void:
	_decisions += 1
	_adjust_workers()
	_plan_construction()
	_staff()


func _adjust_workers() -> void:
	var population := actions.get_population()
	if actions.get_need_severity(&"food") >= 1:
		_farmers += 2
	elif actions.get_fill(&"food") > 0.85:
		_farmers -= 1
	if actions.get_need_severity(&"firewood") >= 1 or actions.get_fill(&"wood") < 0.2:
		_lumberjacks += 1
	elif actions.get_fill(&"wood") > 0.85 and actions.get_fill(&"firewood") > 0.85:
		_lumberjacks -= 1
	_farmers = clampi(_farmers, 2, population * 3 / 5)
	_lumberjacks = clampi(_lumberjacks, 2, maxi(2, population / 3))


func _plan_construction() -> void:
	for definition_id: StringName in [&"farm", &"lumber_hut"]:
		if actions.count(definition_id) == 0:
			actions.place(definition_id)
	if actions.count_sites() >= 2 or actions.count(&"farm") == 0 or actions.count(&"lumber_hut") == 0:
		return
	if _decisions % 4 == 0 and actions.get_need_severity(&"food") < 1 and _upgrade_something():
		return
	if _needs_house():
		actions.place(&"house")
		return
	if _farmers > actions.get_slots(actions.FARMER):
		actions.place(&"farm")
		return
	if _lumberjacks > actions.get_slots(actions.LUMBERJACK):
		actions.place(&"lumber_hut")
		return
	if actions.count(&"textile_workshop") == 0 and actions.get_need_severity(&"winter_clothes") >= 0 and actions.count(&"house") > 0:
		actions.place(&"textile_workshop")
		return
	if actions.count(&"builder_workshop") == 0 and actions.get_population() >= 22:
		actions.place(&"builder_workshop")
		return
	if actions.count_sites() == 0:
		_upgrade_something()


func _needs_house() -> bool:
	if actions.get_need_severity(&"food") >= 2:
		return false
	return actions.get_need_severity(&"housing") >= 0 and actions.get_population() + 2 >= actions.get_shelter() and actions.get_population() < actions.simulation.catalog.balance.max_population


func _upgrade_something() -> bool:
	var order := UPGRADE_ORDER.duplicate()
	order.sort_custom(func(a: StringName, b: StringName) -> bool: return actions.get_best_level(a) < actions.get_best_level(b))
	for definition_id: StringName in order:
		if actions.upgrade(definition_id):
			return true
	return false


func _staff() -> void:
	var targets := {actions.BUILDER: mini(actions.get_builder_demand(), 6)}
	targets[actions.FARMER] = mini(_farmers, actions.get_slots(actions.FARMER, false))
	targets[actions.LUMBERJACK] = mini(_lumberjacks, actions.get_slots(actions.LUMBERJACK, false))
	targets[actions.TAILOR] = actions.get_slots(actions.TAILOR, false) if _wants_tailors() else 0
	actions.assign(targets)


func _wants_tailors() -> bool:
	return actions.get_need_severity(&"winter_clothes") >= 0 or actions.get_fill(&"cloth") < 0.3
