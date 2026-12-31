class_name HouseholdSystem
extends RefCounted

const KIND_FOOD: StringName = &"food"
const KIND_SERVICE: StringName = &"service"
const KIND_COMFORT: StringName = &"comfort"
const KIND_CLOTHING: StringName = &"clothing"
const KIND_OCCUPANCY: StringName = &"occupancy"

var _context: SimulationContext
var _population: PopulationSystem
var _services: ServiceSystem
var _workforce: WorkforceSystem
var _ledger: ResourceLedger


func _init(context: SimulationContext, population: PopulationSystem, services: ServiceSystem, workforce: WorkforceSystem, ledger: ResourceLedger) -> void:
	_ledger = ledger
	_context = context
	_population = population
	_services = services
	_workforce = workforce


func collect_jobs(producers: Dictionary[int, int], comfort_permille: int) -> Array[WorkJob]:
	var jobs: Array[WorkJob] = []
	var growing := _get_advancing(false).filter(func(building: BuildingState) -> bool:
		return _has_basics(building, _get_next_level(building), comfort_permille))
	if growing.is_empty():
		return jobs
	var residents := _population.count_residents()
	var households: Array[BuildingState] = []
	var clothed: Dictionary[int, int] = {}
	var coverage: Dictionary = {}
	for building in growing:
		if residents.get(building.id, 0) < _get_capacity(building):
			continue
		if households.is_empty():
			households = _population.get_households()
			clothed = _count_clothed()
		var next := _get_next_level(building)
		var goal := next.evolution_seconds * 1000
		if _meets_all(building, next, households, residents, clothed, coverage, producers, comfort_permille):
			jobs.append(WorkJob.create(building, &"evolution_ms", 1, goal))
	return jobs


func evolve_next() -> bool:
	var ready := _get_advancing(true)
	if ready.is_empty():
		return false
	ready.sort_custom(func(a: BuildingState, b: BuildingState) -> bool: return a.level < b.level if a.level != b.level else a.id < b.id)
	var producers: Dictionary[int, int] = {}
	var builders: Dictionary[int, int] = {}
	_workforce.count_workers(producers, builders)
	var residents := _population.count_residents()
	var households := _population.get_households()
	var clothed := _count_clothed()
	var comfort := NeedsSystem.compute_comfort_permille(_context)
	var coverage: Dictionary = {}
	for building in ready:
		var next := _get_next_level(building)
		if not _ledger.find_missing(next.cost, ResourceLedger.Purpose.CONSTRUCTION).is_empty():
			continue
		if not _meets_all(building, next, households, residents, clothed, coverage, producers, comfort):
			continue
		for resource_id in next.cost:
			_ledger.consume(resource_id, next.cost[resource_id], ResourceLedger.Purpose.CONSTRUCTION)
		building.level += 1
		building.evolution_ms = 0
		_context.raise_event(SimulationEvent.Kind.HOUSE_EVOLVED, {"building_id": building.id, "level": building.level})
		return true
	return false


func _get_advancing(is_ready: bool) -> Array[BuildingState]:
	var found: Array[BuildingState] = []
	for building in _context.state.buildings:
		if building.level == 0 or building.construction != null:
			continue
		var definition := _context.get_building_definition(building.definition_id)
		if not definition.evolves_automatically or building.level >= definition.levels.size():
			continue
		if (building.evolution_ms >= definition.levels[building.level].evolution_seconds * 1000) == is_ready:
			found.append(building)
	return found


func has_waiting_homes() -> bool:
	return not _get_advancing(true).is_empty()


func _meets_all(
	building: BuildingState,
	next: BuildingLevelDefinition,
	households: Array[BuildingState],
	residents: Dictionary[int, int],
	clothed: Dictionary[int, int],
	coverage: Dictionary,
	producers: Dictionary[int, int],
	comfort_permille: int
) -> bool:
	var living: int = residents.get(building.id, 0)
	if living < _get_capacity(building) or not _has_basics(building, next, comfort_permille):
		return false
	if next.requires_winter_clothes and clothed.get(building.id, 0) < living:
		return false
	_cover(coverage, next, households, residents, producers)
	for service_id in next.required_services:
		if not (coverage[service_id] as Dictionary).has(building.id):
			return false
	return true


func _has_basics(building: BuildingState, next: BuildingLevelDefinition, comfort_permille: int) -> bool:
	if comfort_permille < next.required_comfort_permille:
		return false
	for food_id in next.required_foods:
		if building.last_meal.get(food_id, 0) < 1:
			return false
	return true


func get_report(building_id: int) -> Dictionary:
	var building := _context.state.find_building(building_id)
	if building == null or building.level == 0:
		return {}
	if not _context.get_building_definition(building.definition_id).evolves_automatically:
		return {}
	var residents := _population.count_residents()
	var households := _population.get_households()
	var next := _get_next_level(building)
	var needs: Array[Dictionary] = []
	var materials := {}
	var progress := 0.0
	var is_waiting := false
	if next != null:
		var producers: Dictionary[int, int] = {}
		var builders: Dictionary[int, int] = {}
		_workforce.count_workers(producers, builders)
		var coverage: Dictionary = {}
		_cover(coverage, next, households, residents, producers)
		var comfort := NeedsSystem.compute_comfort_permille(_context)
		needs = _evaluate(building, next, residents, _count_clothed(), coverage, comfort)
		if next.evolution_seconds > 0:
			progress = float(building.evolution_ms) / float(next.evolution_seconds * 1000)
		for resource_id in next.cost:
			materials[resource_id] = {
				"required": next.cost[resource_id],
				"available": _ledger.get_spendable(resource_id, ResourceLedger.Purpose.CONSTRUCTION),
			}
		var is_complete := building.evolution_ms >= next.evolution_seconds * 1000
		is_waiting = is_complete and _are_all_met(needs) and not _ledger.find_missing(next.cost, ResourceLedger.Purpose.CONSTRUCTION).is_empty()
	var capacity := _get_capacity(building)
	return {
		"residents": residents.get(building.id, 0),
		"capacity": capacity,
		"next_capacity": next.housing_capacity if next != null else capacity,
		"is_maximum": next == null,
		"progress": progress,
		"needs": needs,
		"materials": materials,
		"is_waiting_for_materials": is_waiting,
	}


func _cover(
	coverage: Dictionary,
	next: BuildingLevelDefinition,
	households: Array[BuildingState],
	residents: Dictionary[int, int],
	producers: Dictionary[int, int]
) -> void:
	for service_id in next.required_services:
		if not coverage.has(service_id):
			var reachable := _services.find_reachable(service_id, households, producers)
			coverage[service_id] = _services.find_covered(reachable, residents, _services.get_capacity(service_id, producers))


func _are_all_met(needs: Array[Dictionary]) -> bool:
	return needs.all(func(need: Dictionary) -> bool: return need["is_met"])


func get_reach_preview(definition_id: StringName, cell: Vector2i) -> Dictionary:
	var definition := _context.get_building_definition(definition_id)
	if definition == null or definition.service_id == &"":
		return {}
	var cells := _services.find_cells_within(definition, cell)
	var within: Dictionary[Vector2i, bool] = {}
	for reached in cells:
		within[reached] = true
	var residents := _population.count_residents()
	var household_ids: Array[int] = []
	var people := 0
	for household in _population.get_households():
		var area := Rect2i(household.cell, _context.get_building_definition(household.definition_id).footprint)
		var ring := area.grow(1)
		var is_reached := ring.intersects(Rect2i(cell, definition.footprint))
		for x in range(ring.position.x, ring.end.x):
			for y in range(ring.position.y, ring.end.y):
				var beside := x >= area.position.x and x < area.end.x or y >= area.position.y and y < area.end.y
				is_reached = is_reached or (beside and within.has(Vector2i(x, y)))
		if is_reached:
			household_ids.append(household.id)
			people += residents.get(household.id, 0)
	return {"cells": cells, "household_ids": household_ids, "people": people}


func get_service_report(service_id: StringName) -> Dictionary:
	var producers: Dictionary[int, int] = {}
	var builders: Dictionary[int, int] = {}
	_workforce.count_workers(producers, builders)
	var capacity := _services.get_capacity(service_id, producers)
	var reachable := _services.find_reachable(service_id, _population.get_households(), producers)
	var covered := _services.find_covered(reachable, _population.count_residents(), capacity)
	var served := 0
	for household_id in covered:
		served += covered[household_id]
	return {
		"capacity_now": capacity,
		"capacity_full_staff": _services.get_full_staff_capacity(service_id),
		"people_served": served,
		"people_total": _context.state.villagers.size(),
	}


func _evaluate(
	building: BuildingState,
	next: BuildingLevelDefinition,
	residents: Dictionary[int, int],
	clothed: Dictionary[int, int],
	coverage: Dictionary,
	comfort_permille: int
) -> Array[Dictionary]:
	var living: int = residents.get(building.id, 0)
	var needs: Array[Dictionary] = [
		_create_need(SimulationContext.OCCUPANCY, KIND_OCCUPANCY, living, _get_capacity(building))
	]
	for food_id in next.required_foods:
		needs.append(_create_need(food_id, KIND_FOOD, building.last_meal.get(food_id, 0), 1))
	for service_id in next.required_services:
		needs.append(_create_need(service_id, KIND_SERVICE, int((coverage[service_id] as Dictionary).has(building.id)), 1))
	if next.required_comfort_permille > 0:
		needs.append(_create_need(SimulationContext.COMFORT, KIND_COMFORT, comfort_permille, next.required_comfort_permille))
	if next.requires_winter_clothes:
		needs.append(_create_need(SimulationContext.WINTER_CLOTHES, KIND_CLOTHING, clothed.get(building.id, 0), living))
	return needs


func _create_need(id: StringName, kind: StringName, current: int, required: int) -> Dictionary:
	return {"id": id, "kind": kind, "is_met": current >= required, "current": current, "required": required}


func _count_clothed() -> Dictionary[int, int]:
	var clothed: Dictionary[int, int] = {}
	for villager in _context.state.villagers:
		if villager.has_home() and villager.has_winter_clothes:
			clothed[villager.home_id] = clothed.get(villager.home_id, 0) + 1
	return clothed


func _get_capacity(building: BuildingState) -> int:
	return _context.get_level_definition(building).housing_capacity


func _get_next_level(building: BuildingState) -> BuildingLevelDefinition:
	var definition := _context.get_building_definition(building.definition_id)
	if not definition.evolves_automatically:
		return null
	return definition.get_level(building.level + 1)
