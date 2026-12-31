class_name RoadSystem
extends RefCounted

var _context: SimulationContext
var _ledger: ResourceLedger
var _validator: PlacementValidator


func _init(context: SimulationContext, ledger: ResourceLedger, validator: PlacementValidator) -> void:
	_context = context
	_ledger = ledger
	_validator = validator


func check(cell: Vector2i, road_id: StringName) -> CommandResult:
	var result := _check_type(road_id)
	if not result.is_ok():
		return result
	result = _validator.check_road_cell(cell)
	if not result.is_ok():
		return result
	var existing := _find(cell)
	if existing != null and existing.road_id == road_id:
		return CommandResult.success()
	return _check_cost(_context.catalog.get_road(road_id), 1)


func place(cells: Array[Vector2i], road_id: StringName) -> CommandResult:
	var result := _check_type(road_id)
	if not result.is_ok():
		return result
	if cells.is_empty():
		return CommandResult.failure(CommandResult.Code.INVALID_VALUE)
	var fresh: Array[Vector2i] = []
	var seen: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		var open := _validator.check_road_cell(cell)
		if not open.is_ok():
			return open
		if seen.has(cell):
			continue
		seen[cell] = true
		var existing := _find(cell)
		if existing == null or existing.road_id != road_id:
			fresh.append(cell)
	var road := _context.catalog.get_road(road_id)
	var affordable := _check_cost(road, fresh.size())
	if not affordable.is_ok():
		return affordable
	_pay(road, fresh.size())
	for cell in fresh:
		var existing := _find(cell)
		if existing == null:
			existing = RoadState.new()
			existing.cell = cell
			_context.state.roads.append(existing)
		existing.road_id = road_id
	return CommandResult.success({"placed": fresh.size()})


func remove(cells: Array[Vector2i]) -> CommandResult:
	var doomed: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		doomed[cell] = true
	var kept: Array[RoadState] = []
	for road in _context.state.roads:
		if not doomed.has(road.cell):
			kept.append(road)
	var removed := _context.state.roads.size() - kept.size()
	if removed == 0:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	_context.state.roads = kept
	return CommandResult.success({"removed": removed})


func get_roads() -> Array[Dictionary]:
	var roads: Array[Dictionary] = []
	for road in _context.state.roads:
		roads.append({"cell": road.cell, "road_id": road.road_id})
	return roads


func get_types() -> Array[Dictionary]:
	var types: Array[Dictionary] = []
	for road in _context.catalog.roads:
		types.append({
			"id": road.id,
			"name_key": road.name_key,
			"speed_permille": road.speed_permille,
			"cost": road.cost.duplicate(),
			"cells_per_cost": road.cells_per_cost,
			"paid_cells": int(_context.state.road_credit.get(road.id, 0)),
			"required_building_levels": road.required_building_levels.duplicate(),
			"is_unlocked": _find_missing_buildings(road).is_empty(),
		})
	return types


func _check_type(road_id: StringName) -> CommandResult:
	var road := _context.catalog.get_road(road_id)
	if road == null:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	var required := _find_missing_buildings(road)
	if not required.is_empty():
		return CommandResult.failure(CommandResult.Code.REQUIREMENT_NOT_MET, {"required": required})
	return CommandResult.success()


func _find_missing_buildings(road: RoadDefinition) -> Dictionary[StringName, int]:
	var missing: Dictionary[StringName, int] = {}
	for definition_id in road.required_building_levels:
		var level := road.required_building_levels[definition_id]
		if not _context.state.buildings.any(func(building: BuildingState) -> bool: return building.definition_id == definition_id and building.level >= level):
			missing[definition_id] = level
	return missing


func _get_batches(road: RoadDefinition, cell_count: int) -> int:
	var unpaid := maxi(0, cell_count - int(_context.state.road_credit.get(road.id, 0)))
	return (unpaid + road.cells_per_cost - 1) / road.cells_per_cost


func _get_total_cost(road: RoadDefinition, cell_count: int) -> Dictionary[StringName, int]:
	var total: Dictionary[StringName, int] = {}
	var batches := _get_batches(road, cell_count)
	if batches > 0:
		for resource_id in road.cost:
			total[resource_id] = road.cost[resource_id] * batches
	return total


func _check_cost(road: RoadDefinition, cell_count: int) -> CommandResult:
	var missing := _ledger.find_missing(_get_total_cost(road, cell_count), ResourceLedger.Purpose.CONSTRUCTION)
	if not missing.is_empty():
		return CommandResult.failure(CommandResult.Code.INSUFFICIENT_RESOURCES, {"missing": missing})
	return CommandResult.success()


func _pay(road: RoadDefinition, cell_count: int) -> void:
	if road.cost.is_empty():
		return
	var total := _get_total_cost(road, cell_count)
	var batches := _get_batches(road, cell_count)
	for resource_id in total:
		_ledger.consume(resource_id, total[resource_id], ResourceLedger.Purpose.CONSTRUCTION)
	var credit := int(_context.state.road_credit.get(road.id, 0)) + batches * road.cells_per_cost - cell_count
	if credit > 0:
		_context.state.road_credit[road.id] = credit
	else:
		_context.state.road_credit.erase(road.id)


func _find(cell: Vector2i) -> RoadState:
	for road in _context.state.roads:
		if road.cell == cell:
			return road
	return null
