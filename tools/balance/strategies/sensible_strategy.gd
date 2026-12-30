class_name SensibleStrategy
extends BalanceStrategy

const UPGRADE_ORDER: Array[StringName] = [&"warehouse", &"sawmill", &"mine", &"stockyard", &"farm", &"lumber_hut", &"fishing_house", &"textile_workshop", &"campfire", &"builder_workshop", &"orchard", &"bandstand", &"healer_hut"]
const BUILDER_WORKSHOP_POPULATION := 22

var _farmers: int = 4
var _lumberjacks: int = 3
var _fishers: int = 2
var _pickers: int = 2
var _decisions: int = 0


func get_id() -> String:
	return "sensible"


func get_wait_ms() -> int:
	return 2 * MINUTE_MS


func act() -> void:
	_decisions += 1
	actions.gather()
	_adjust_workers()
	_plan_construction()
	_staff()


func _adjust_workers() -> void:
	var population := actions.get_population()
	var hungry := actions.get_need_severity(&"food") >= 1
	_farmers = _adjust(_farmers, &"grain", 2 if hungry else 0)
	_fishers = _adjust(_fishers, &"fish", 1 if hungry else 0)
	_pickers = _adjust(_pickers, &"fruit", 0)
	if actions.get_need_severity(&"firewood") >= 1 or actions.get_fill(&"wood") < 0.2:
		_lumberjacks += 1
	elif actions.get_fill(&"wood") > 0.85 and actions.get_fill(&"firewood") > 0.85:
		_lumberjacks -= 1
	_farmers = clampi(_farmers, 2, population * 2 / 5)
	_fishers = clampi(_fishers, 2, maxi(2, population / 4))
	_pickers = clampi(_pickers, 1, maxi(1, population / 6))
	_lumberjacks = clampi(_lumberjacks, 2, maxi(2, population / 3))


func _adjust(workers: int, food_id: StringName, urgency: int) -> int:
	if urgency > 0:
		return workers + urgency
	if actions.get_fill(food_id) < 0.2:
		return workers + 1
	if actions.get_fill(food_id) > 0.85:
		return workers - 1
	return workers


func _plan_construction() -> void:
	for definition_id: StringName in [&"farm", &"lumber_hut"]:
		if actions.count(definition_id) == 0:
			actions.place(definition_id)
	if actions.count_sites() >= 2 or actions.count(&"farm") == 0 or actions.count(&"lumber_hut") == 0:
		return
	if _decisions % 3 == 0 and actions.get_need_severity(&"food") < 1 and _upgrade_something():
		return
	if _needs_house():
		actions.place(&"house")
		return
	if actions.count(&"textile_workshop") == 0 and actions.get_need_severity(&"winter_clothes") >= 0 and actions.count(&"house") > 0:
		actions.place(&"textile_workshop")
		return
	if actions.build_material_chain():
		return
	if _build_for_households():
		return
	if _farmers > actions.get_slots(actions.FARMER) - _get_orchard_slots():
		actions.place(&"farm")
		return
	if _lumberjacks > actions.get_slots(actions.LUMBERJACK):
		actions.place(&"lumber_hut")
		return
	if actions.count(&"fishing_house") > 0 and _fishers > actions.get_slots(actions.FISHER):
		actions.place(&"fishing_house")
		return
	if actions.count(&"builder_workshop") == 0 and actions.get_population() >= BUILDER_WORKSHOP_POPULATION:
		actions.place(&"builder_workshop")
		return
	if actions.count_sites() == 0:
		_upgrade_something()


func _build_for_households() -> bool:
	if actions.count(&"house") == 0:
		return false
	var wanted: Array[StringName] = []
	if actions.count(&"fishing_house") == 0:
		wanted.append(&"fishing_house")
	if actions.count(&"bandstand") == 0 and actions.count_full_houses() > 0:
		wanted.append(&"bandstand")
	if actions.count(&"orchard") == 0 and actions.count_evolved(2) > 0:
		wanted.append(&"orchard")
	if actions.count(&"healer_hut") == 0 and actions.count_evolved(2) > 0:
		wanted.append(&"healer_hut")
	for definition_id: StringName in wanted:
		if actions.place(definition_id).is_ok():
			return true
	for definition_id: StringName in [&"bandstand", &"healer_hut"]:
		var profession := actions.simulation.catalog.get_building(definition_id).profession_id
		if actions.count(definition_id) > 0 and actions.count_evolved(1) > 0 and actions.get_slots(profession) < actions.get_service_workers(definition_id):
			if actions.upgrade(definition_id) or actions.place(definition_id).is_ok():
				return true
	return false


func _needs_house() -> bool:
	if actions.get_need_severity(&"food") >= 2:
		return false
	return actions.get_population() + 2 >= actions.get_house_capacity() and actions.get_population() < actions.simulation.catalog.balance.max_population


func _get_orchard_slots() -> int:
	var slots := 0
	for building in actions.find_buildings(&"orchard"):
		var level := maxi(1, building.level)
		slots += actions.simulation.catalog.get_building(&"orchard").get_level(level).worker_slots
	return slots


func _upgrade_something() -> bool:
	var order := UPGRADE_ORDER.duplicate()
	order.sort_custom(func(a: StringName, b: StringName) -> bool: return actions.get_best_level(a) < actions.get_best_level(b))
	for definition_id: StringName in order:
		if actions.upgrade(definition_id):
			return true
	return false


func _staff() -> void:
	var pickers := _pickers if actions.count(&"orchard") > 0 and not actions.simulation.get_season().requires_winter_clothes else 0
	var targets := {actions.BUILDER: mini(actions.get_builder_demand(), 6)}
	actions.pause_surplus(&"farm", _farmers)
	targets[actions.FARMER] = mini(_farmers + pickers, actions.get_slots(actions.FARMER, false))
	targets[actions.FISHER] = mini(_fishers, actions.get_slots(actions.FISHER, false))
	targets[actions.LUMBERJACK] = mini(_lumberjacks, actions.get_slots(actions.LUMBERJACK, false))
	for definition_id: StringName in [&"bandstand", &"healer_hut"]:
		var profession := actions.simulation.catalog.get_building(definition_id).profession_id
		targets[profession] = mini(actions.get_service_workers(definition_id), actions.get_slots(profession, false)) if actions.count(definition_id) > 0 else 0
	targets[actions.TAILOR] = actions.get_slots(actions.TAILOR, false) if _wants_tailors() else 0
	actions.add_material_targets(targets)
	actions.assign(targets)


func _wants_tailors() -> bool:
	return actions.get_need_severity(&"winter_clothes") >= 0 or actions.get_fill(&"cloth") < 0.3
