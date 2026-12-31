class_name ConstructionSystem
extends RefCounted

var _context: SimulationContext
var _ledger: ResourceLedger
var _validator: PlacementValidator


func _init(context: SimulationContext, ledger: ResourceLedger, validator: PlacementValidator) -> void:
	_context = context
	_ledger = ledger
	_validator = validator


func place(definition_id: StringName, cell: Vector2i) -> CommandResult:
	var check := _validator.check_placement(definition_id, cell)
	if not check.is_ok():
		return check
	var building := BuildingState.new()
	building.id = _context.state.next_building_id
	_context.state.next_building_id += 1
	building.definition_id = definition_id
	building.cell = cell
	_context.state.buildings.append(building)
	_start_construction(building, 1)
	return CommandResult.success({"building_id": building.id})


func upgrade(building_id: int) -> CommandResult:
	var check := _validator.check_upgrade(building_id)
	if not check.is_ok():
		return check
	var building := _context.state.find_building(building_id)
	_start_construction(building, building.level + 1)
	return CommandResult.success({"building_id": building_id})


func cancel(building_id: int) -> CommandResult:
	var building := _context.state.find_building(building_id)
	if building == null:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	var construction := building.construction
	if construction == null:
		return CommandResult.failure(CommandResult.Code.NOT_UNDER_CONSTRUCTION)
	_ledger.release(construction.reserved)
	for resource_id in construction.cost:
		var consumed: int = construction.cost[resource_id] - int(construction.reserved.get(resource_id, 0))
		_ledger.add(resource_id, consumed * _context.catalog.balance.consumed_material_refund_permille / SimulationContext.PERMILLE)
	building.construction = null
	if building.level == 0:
		_context.state.buildings.erase(building)
	_context.raise_event(SimulationEvent.Kind.CONSTRUCTION_CANCELLED, {"building_id": building_id})
	return CommandResult.success()


func demolish(building_id: int) -> CommandResult:
	var building := _context.state.find_building(building_id)
	if building == null:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	if building.is_under_construction():
		return CommandResult.failure(CommandResult.Code.ALREADY_UNDER_CONSTRUCTION)
	var definition := _context.get_building_definition(building.definition_id)
	if not definition.is_demolishable or definition.keeps_one and _is_last_standing(building):
		return CommandResult.failure(CommandResult.Code.NOT_ALLOWED, {"reason": "protected_building"})
	if not _residents_fit_without(building):
		return CommandResult.failure(CommandResult.Code.NOT_ALLOWED, {"reason": "residents_without_shelter"})
	for tree in _context.state.trees:
		if tree.reserved_by == building_id:
			tree.reserved_by = -1
	_context.state.buildings.erase(building)
	_ledger.record_capacity_drop()
	var permille := _context.catalog.balance.demolition_refund_permille
	var total: Dictionary[StringName, int] = {}
	for level in range(1, building.level + 1):
		var cost := definition.get_level(level).cost
		for resource_id in cost:
			total[resource_id] = total.get(resource_id, 0) + cost[resource_id]
	for resource_id in total:
		_ledger.add(resource_id, total[resource_id] * permille / SimulationContext.PERMILLE)
	_context.raise_event(SimulationEvent.Kind.BUILDING_DEMOLISHED, {"building_id": building_id, "definition_id": definition.id})
	return CommandResult.success()


func update_active_sites() -> void:
	var limit := _context.catalog.balance.base_concurrent_constructions
	var sites: Array[BuildingState] = []
	for building in _context.state.buildings:
		if building.is_operational():
			limit += _context.get_level_definition(building).concurrent_construction_bonus
		if building.construction != null:
			sites.append(building)
	sites.sort_custom(func(a: BuildingState, b: BuildingState) -> bool: return a.construction.sequence < b.construction.sequence)
	for index in sites.size():
		sites[index].construction.is_active = index < limit


func consume_due_stages(builders: Dictionary[int, int]) -> void:
	var stages := _context.catalog.balance.construction_stages
	for building in _context.state.buildings:
		var construction := building.construction
		if construction == null or not construction.is_active or builders.get(building.id, 0) == 0:
			continue
		while construction.stages_consumed < stages and construction.work_done >= _get_stage_goal(construction):
			_consume_stage(building)


func collect_jobs(builders: Dictionary[int, int], comfort_permille: int) -> Array[WorkJob]:
	var permille := SimulationContext.PERMILLE
	var speed := permille
	for building in _context.state.buildings:
		if building.is_operational():
			speed += _context.get_level_definition(building).construction_speed_bonus_permille
	var jobs: Array[WorkJob] = []
	for building in _context.state.buildings:
		var construction := building.construction
		if construction == null or not construction.is_active:
			continue
		var rate: int = builders.get(building.id, 0) * (speed * comfort_permille / permille)
		var goal := _get_stage_goal(construction)
		if rate > 0 and construction.work_done < goal:
			jobs.append(WorkJob.create(construction, &"work_done", rate, goal))
	return jobs


func complete_finished() -> bool:
	var completed := false
	for building in _context.state.buildings:
		var construction := building.construction
		if construction == null or construction.work_done < construction.work_required:
			continue
		if construction.stages_consumed < _context.catalog.balance.construction_stages:
			continue
		building.level = construction.target_level
		building.construction = null
		completed = true
		_context.raise_event(SimulationEvent.Kind.CONSTRUCTION_COMPLETED, {"building_id": building.id, "level": building.level})
	return completed


func _start_construction(building: BuildingState, target_level: int) -> void:
	var level := _context.get_building_definition(building.definition_id).get_level(target_level)
	var construction := ConstructionState.new()
	construction.sequence = _context.state.next_construction_sequence
	_context.state.next_construction_sequence += 1
	construction.target_level = target_level
	construction.work_required = maxi(1, level.construction_work_seconds) * SimulationContext.WORK_SCALE
	construction.cost = level.cost.duplicate()
	construction.reserved = level.cost.duplicate()
	_ledger.reserve(construction.reserved)
	building.construction = construction


func _get_stage_goal(construction: ConstructionState) -> int:
	return construction.work_required * construction.stages_consumed / _context.catalog.balance.construction_stages


func _consume_stage(building: BuildingState) -> void:
	var construction := building.construction
	var stages := _context.catalog.balance.construction_stages
	var stage := construction.stages_consumed
	var parcel: Dictionary[StringName, int] = {}
	for resource_id in construction.cost:
		var total := construction.cost[resource_id]
		parcel[resource_id] = total * (stage + 1) / stages - total * stage / stages
	_ledger.consume_reserved(parcel)
	for resource_id in parcel:
		construction.reserved[resource_id] -= parcel[resource_id]
	construction.stages_consumed += 1
	if stage == 0:
		_context.raise_event(SimulationEvent.Kind.CONSTRUCTION_STARTED, {"building_id": building.id})


func _is_last_standing(removed: BuildingState) -> bool:
	for building in _context.state.buildings:
		if building != removed and building.definition_id == removed.definition_id and building.level > 0:
			return false
	return true


func _residents_fit_without(removed: BuildingState) -> bool:
	var shelter := _context.catalog.balance.camp_capacity
	for building in _context.state.buildings:
		if building != removed and building.level > 0:
			shelter += _context.get_level_definition(building).housing_capacity
	return _context.state.villagers.size() <= shelter
