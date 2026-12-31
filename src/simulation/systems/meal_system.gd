class_name MealSystem
extends RefCounted

var _context: SimulationContext
var _ledger: ResourceLedger


func _init(context: SimulationContext, ledger: ResourceLedger) -> void:
	_context = context
	_ledger = ledger


func get_demand() -> int:
	return _context.state.villagers.size()


func serve_meal(hunger_step_permille: int) -> int:
	var demand := get_demand()
	var residents: Dictionary[int, int] = {}
	for villager in _context.state.villagers:
		if villager.has_home():
			residents[villager.home_id] = residents.get(villager.home_id, 0) + 1
	var eaten: Dictionary[StringName, int] = {}
	var housed := 0
	for building in _context.state.buildings:
		var mouths: int = residents.get(building.id, 0)
		housed += mouths
		building.last_meal = _serve(mouths, eaten)
	_serve(demand - housed, eaten)
	_context.state.last_meal = eaten
	var taken := 0
	for food_id in eaten:
		taken += eaten[food_id]
		_context.raise_event(SimulationEvent.Kind.RESOURCE_CONSUMED, {"resource_id": food_id, "amount": eaten[food_id]})
	var missing := demand - taken
	if missing <= 0:
		return 0
	_context.raise_event(SimulationEvent.Kind.RESOURCE_SHORTAGE, {"resource_id": SimulationContext.FOOD, "missing": missing})
	return maxi(1, hunger_step_permille * missing / demand)


func _serve(mouths: int, eaten: Dictionary[StringName, int]) -> Dictionary[StringName, int]:
	var meal: Dictionary[StringName, int] = {}
	var remaining := mouths
	var served := true
	while remaining > 0 and served:
		served = false
		for food_id in _context.food_ids:
			if remaining > 0 and _ledger.consume(food_id, 1, ResourceLedger.Purpose.SURVIVAL) == 1:
				meal[food_id] = meal.get(food_id, 0) + 1
				eaten[food_id] = eaten.get(food_id, 0) + 1
				remaining -= 1
				served = true
	return meal
