class_name NeedsSystem
extends RefCounted

enum Severity {
	INFO,
	WARNING,
	CRITICAL,
}

var _context: SimulationContext
var _ledger: ResourceLedger
var _meals: MealSystem


func _init(context: SimulationContext, ledger: ResourceLedger, meals: MealSystem) -> void:
	_context = context
	_ledger = ledger
	_meals = meals


static func compute_comfort_permille(context: SimulationContext) -> int:
	var balance := context.catalog.balance
	var permille := SimulationContext.PERMILLE
	var comfort := permille
	comfort -= context.state.hunger_permille * balance.hunger_productivity_penalty_permille / permille
	comfort -= context.state.cold_permille * balance.cold_productivity_penalty_permille / permille
	return clampi(comfort, balance.minimum_productivity_permille, permille)


func get_comfort_permille() -> int:
	return compute_comfort_permille(_context)


func get_firewood_demand(season: SeasonDefinition) -> int:
	var saving := 0
	for building in _context.state.buildings:
		if building.is_operational():
			saving += _context.get_level_definition(building).firewood_saving_permille
	var factor := SimulationContext.PERMILLE - clampi(saving, 0, SimulationContext.PERMILLE)
	var units := _context.state.villagers.size() * season.firewood_per_ten_villagers * factor
	var divisor := 10 * SimulationContext.PERMILLE
	return (units + divisor - 1) / divisor


func dress_villagers() -> void:
	for villager in _context.state.villagers:
		if villager.has_winter_clothes:
			continue
		if _ledger.consume(SimulationContext.WINTER_CLOTHES, 1, ResourceLedger.Purpose.SURVIVAL) == 0:
			return
		villager.has_winter_clothes = true


func get_time_to_consumption() -> int:
	var interval := _context.catalog.balance.consumption_interval_seconds * 1000
	return maxi(1, interval - _context.state.consumption_elapsed_ms)


func resolve_consumption() -> void:
	var state := _context.state
	var balance := _context.catalog.balance
	if state.consumption_elapsed_ms < balance.consumption_interval_seconds * 1000:
		return
	state.consumption_elapsed_ms = 0
	var hunger_increase := _meals.serve_meal(balance.hunger_step_permille)
	state.hunger_permille = _apply_need(state.hunger_permille, hunger_increase)
	var season := _context.get_season()
	var cold_increase := _supply(SimulationContext.FIREWOOD, get_firewood_demand(season), balance.cold_step_permille)
	if season.requires_winter_clothes and not state.villagers.is_empty():
		var unclothed := _count_unclothed()
		if unclothed > 0:
			cold_increase += maxi(1, balance.cold_step_permille * unclothed / state.villagers.size())
	state.cold_permille = _apply_need(state.cold_permille, cold_increase)


func get_needs(population: PopulationSystem, season_remaining_ms: int) -> Array[Dictionary]:
	var needs: Array[Dictionary] = []
	_add_food_need(needs)
	_add_firewood_need(needs, season_remaining_ms)
	_add_clothes_need(needs)
	var total := _context.state.villagers.size()
	var shelter := population.get_housing_capacity() + _context.catalog.balance.camp_capacity
	var camping := total - mini(total, population.get_housing_capacity())
	if camping > 0:
		var severity := Severity.WARNING if total >= shelter else Severity.INFO
		needs.append(_create_need(&"housing", severity, {"camping": camping}))
	_add_builder_need(needs)
	var full: Array[StringName] = []
	for definition in _context.catalog.resources:
		if _ledger.get_amount(definition.id) >= _ledger.get_capacity(definition.id):
			full.append(definition.id)
	if not full.is_empty():
		needs.append(_create_need(&"storage", Severity.INFO, {"resources": full}))
	if season_remaining_ms <= _context.catalog.balance.season_warning_seconds * 1000:
		var details := {"season_id": _context.get_next_season().id, "remaining_ms": season_remaining_ms}
		needs.append(_create_need(&"season", Severity.INFO, details))
	return needs


func _add_food_need(needs: Array[Dictionary]) -> void:
	var available := _ledger.get_available_total(_context.food_ids)
	var demand := _meals.get_demand()
	var comfortable := _context.catalog.balance.arrival_minimum_food_per_villager * _context.state.villagers.size()
	var details := {"available": available, "demand": demand, "hunger_permille": _context.state.hunger_permille}
	if available < demand:
		needs.append(_create_need(SimulationContext.FOOD, Severity.CRITICAL, details))
	elif _context.state.hunger_permille > 0 or available < comfortable:
		needs.append(_create_need(SimulationContext.FOOD, Severity.WARNING, details))


func _add_firewood_need(needs: Array[Dictionary], season_remaining_ms: int) -> void:
	var available := _ledger.get_available(SimulationContext.FIREWOOD)
	var demand := get_firewood_demand(_context.get_season())
	var details := {"available": available, "demand": demand, "cold_permille": _context.state.cold_permille}
	var next_demand := get_firewood_demand(_context.get_next_season())
	var warning := _context.catalog.balance.season_warning_seconds * 1000
	if available < demand:
		needs.append(_create_need(SimulationContext.FIREWOOD, Severity.CRITICAL, details))
	elif _context.state.cold_permille > 0 or (season_remaining_ms <= warning and available < next_demand):
		needs.append(_create_need(SimulationContext.FIREWOOD, Severity.WARNING, details))


func _add_clothes_need(needs: Array[Dictionary]) -> void:
	var unclothed := _count_unclothed()
	if unclothed == 0:
		return
	var severity := Severity.INFO
	if _context.get_season().requires_winter_clothes:
		severity = Severity.CRITICAL
	elif _context.get_next_season().requires_winter_clothes:
		severity = Severity.WARNING
	needs.append(_create_need(SimulationContext.WINTER_CLOTHES, severity, {"without": unclothed}))


func _add_builder_need(needs: Array[Dictionary]) -> void:
	var manned := {}
	for villager in _context.state.villagers:
		if villager.profession_id == SimulationContext.BUILDER_PROFESSION:
			manned[villager.workplace_id] = true
	var waiting: Array[int] = []
	for building in _context.state.buildings:
		if building.construction != null and building.construction.is_active and not manned.has(building.id):
			waiting.append(building.id)
	if not waiting.is_empty():
		needs.append(_create_need(&"builders", Severity.WARNING, {"building_ids": waiting}))


func _create_need(id: StringName, severity: Severity, details: Dictionary) -> Dictionary:
	return {"id": id, "severity": severity, "details": details}


func _count_unclothed() -> int:
	var count := 0
	for villager in _context.state.villagers:
		count += int(not villager.has_winter_clothes)
	return count


func _supply(resource_id: StringName, demand: int, step_permille: int) -> int:
	if demand <= 0:
		return 0
	var taken := _ledger.consume(resource_id, demand, ResourceLedger.Purpose.SURVIVAL)
	if taken > 0:
		_context.raise_event(SimulationEvent.Kind.RESOURCE_CONSUMED, {"resource_id": resource_id, "amount": taken})
	var missing := demand - taken
	if missing == 0:
		return 0
	_context.raise_event(SimulationEvent.Kind.RESOURCE_SHORTAGE, {"resource_id": resource_id, "missing": missing})
	return maxi(1, step_permille * missing / demand)


func _apply_need(current: int, increase: int) -> int:
	if increase > 0:
		return mini(SimulationContext.PERMILLE, current + increase)
	return maxi(0, current - _context.catalog.balance.recovery_step_permille)
