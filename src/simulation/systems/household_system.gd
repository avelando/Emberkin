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


func _init(context: SimulationContext, population: PopulationSystem, services: ServiceSystem, workforce: WorkforceSystem) -> void:
	_context = context
	_population = population
	_services = services
	_workforce = workforce


func collect_jobs(producers: Dictionary[int, int], comfort_permille: int) -> Array[WorkJob]:
	var jobs: Array[WorkJob] = []
	var residents := _population.count_residents()
	var households := _population.get_households()
	var clothed := _count_clothed()
	var coverage: Dictionary = {}
	for building in households:
		var next := _get_next_level(building)
		if next == null or building.is_under_construction() or residents.get(building.id, 0) < _get_capacity(building):
			continue
		var goal := next.evolution_seconds * 1000
		if building.evolution_ms >= goal:
			jobs.append(WorkJob.create(building, &"evolution_ms", 1, goal))
			continue
		for service_id in next.required_services:
			if not coverage.has(service_id):
				coverage[service_id] = _services.find_covered(households, residents, _services.get_capacity(service_id, producers))
		var needs := _evaluate(building, next, residents, clothed, coverage, comfort_permille)
		if needs.all(func(need: Dictionary) -> bool: return need["is_met"]):
			jobs.append(WorkJob.create(building, &"evolution_ms", 1, goal))
	return jobs


func complete_finished() -> bool:
	var evolved := false
	for building in _population.get_households():
		var next := _get_next_level(building)
		if next == null or building.is_under_construction() or building.evolution_ms < next.evolution_seconds * 1000:
			continue
		building.level += 1
		building.evolution_ms = 0
		evolved = true
		_context.raise_event(SimulationEvent.Kind.HOUSE_EVOLVED, {"building_id": building.id, "level": building.level})
	return evolved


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
	var progress := 0.0
	if next != null:
		var producers: Dictionary[int, int] = {}
		var builders: Dictionary[int, int] = {}
		_workforce.count_workers(producers, builders)
		var coverage: Dictionary = {}
		for service_id in next.required_services:
			coverage[service_id] = _services.find_covered(households, residents, _services.get_capacity(service_id, producers))
		var comfort := NeedsSystem.compute_comfort_permille(_context)
		needs = _evaluate(building, next, residents, _count_clothed(), coverage, comfort)
		if next.evolution_seconds > 0:
			progress = float(building.evolution_ms) / float(next.evolution_seconds * 1000)
	var capacity := _get_capacity(building)
	return {
		"residents": residents.get(building.id, 0),
		"capacity": capacity,
		"next_capacity": next.housing_capacity if next != null else capacity,
		"is_maximum": next == null,
		"progress": progress,
		"needs": needs,
	}


func get_service_report(service_id: StringName) -> Dictionary:
	var producers: Dictionary[int, int] = {}
	var builders: Dictionary[int, int] = {}
	_workforce.count_workers(producers, builders)
	var capacity := _services.get_capacity(service_id, producers)
	var covered := _services.find_covered(_population.get_households(), _population.count_residents(), capacity)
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
