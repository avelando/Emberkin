class_name ServiceSystem
extends RefCounted

var _context: SimulationContext
var _workforce: WorkforceSystem
var _routes: RouteSystem


func _init(context: SimulationContext, workforce: WorkforceSystem, routes: RouteSystem) -> void:
	_routes = routes
	_context = context
	_workforce = workforce


func get_capacity(service_id: StringName, producers: Dictionary[int, int]) -> int:
	var capacity := 0
	for building in _get_providers(service_id):
		var level := _context.get_level_definition(building)
		capacity += int(producers.get(building.id, 0)) * level.service_capacity_per_worker
	return capacity


func get_full_staff_capacity(service_id: StringName) -> int:
	var capacity := 0
	for building in _get_providers(service_id):
		var level := _context.get_level_definition(building)
		capacity += _workforce.get_production_slots(building) * level.service_capacity_per_worker
	return capacity


func find_reachable(service_id: StringName, households: Array[BuildingState], producers: Dictionary[int, int]) -> Array[BuildingState]:
	var staffed := _get_providers(service_id).filter(func(provider: BuildingState) -> bool: return producers.get(provider.id, 0) > 0)
	return households.filter(func(household: BuildingState) -> bool:
		return staffed.any(func(provider: BuildingState) -> bool: return _routes.is_within_reach(provider, household)))


func find_cells_within(definition: BuildingDefinition, cell: Vector2i) -> Array[Vector2i]:
	return _routes.find_cells_within(Rect2i(cell, definition.footprint), definition.get_level(1))


func find_covered(households: Array[BuildingState], residents: Dictionary[int, int], capacity: int) -> Dictionary[int, int]:
	var covered: Dictionary[int, int] = {}
	var remaining := capacity
	for household in households:
		var size: int = residents.get(household.id, 0)
		if size > 0 and size <= remaining:
			covered[household.id] = size
			remaining -= size
	return covered


func _get_providers(service_id: StringName) -> Array[BuildingState]:
	var providers: Array[BuildingState] = []
	for building in _context.state.buildings:
		if building.is_operational() and _context.get_building_definition(building.definition_id).service_id == service_id:
			providers.append(building)
	return providers
