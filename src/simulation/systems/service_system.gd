class_name ServiceSystem
extends RefCounted

var _context: SimulationContext
var _workforce: WorkforceSystem


func _init(context: SimulationContext, workforce: WorkforceSystem) -> void:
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
