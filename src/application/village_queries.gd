class_name VillageQueries
extends RefCounted


static func count_buildings(simulation: VillageSimulation, definition_id: StringName) -> int:
	var count := 0
	for building in simulation.state.buildings:
		if building.definition_id == definition_id:
			count += 1
	return count


static func find_missing(simulation: VillageSimulation, cost: Dictionary[StringName, int]) -> Dictionary[StringName, int]:
	var missing: Dictionary[StringName, int] = {}
	for resource_id in cost:
		var protected: int = simulation.state.protected_stock.get(resource_id, 0)
		var spendable := maxi(0, simulation.get_available(resource_id) - protected)
		if cost[resource_id] > spendable:
			missing[resource_id] = cost[resource_id] - spendable
	return missing


static func find_unmet_requirements(simulation: VillageSimulation, level: BuildingLevelDefinition) -> Dictionary[StringName, int]:
	var unmet: Dictionary[StringName, int] = {}
	for definition_id in level.required_building_levels:
		var needed: int = level.required_building_levels[definition_id]
		var is_met := false
		for building in simulation.state.buildings:
			if building.definition_id == definition_id and building.level >= needed:
				is_met = true
		if not is_met:
			unmet[definition_id] = needed
	return unmet


static func check_build_option(simulation: VillageSimulation, definition: BuildingDefinition) -> CommandResult:
	if definition.max_count > 0 and count_buildings(simulation, definition.id) >= definition.max_count:
		return CommandResult.failure(CommandResult.Code.MAX_COUNT_REACHED)
	var level := definition.get_level(1)
	var unmet := find_unmet_requirements(simulation, level)
	if not unmet.is_empty():
		return CommandResult.failure(CommandResult.Code.REQUIREMENT_NOT_MET, {"required": unmet})
	var missing := find_missing(simulation, level.cost)
	if not missing.is_empty():
		return CommandResult.failure(CommandResult.Code.INSUFFICIENT_RESOURCES, {"missing": missing})
	return CommandResult.success()


static func preview_cancellation(simulation: VillageSimulation, building: BuildingState) -> Dictionary:
	var released: Dictionary[StringName, int] = {}
	var recovered: Dictionary[StringName, int] = {}
	var lost: Dictionary[StringName, int] = {}
	var construction := building.construction
	var permille := simulation.catalog.balance.consumed_material_refund_permille
	for resource_id in construction.cost:
		var reserved: int = construction.reserved.get(resource_id, 0)
		if reserved > 0:
			released[resource_id] = reserved
		var refund := (construction.cost[resource_id] - reserved) * permille / SimulationContext.PERMILLE
		_split_refund(simulation, resource_id, refund, recovered, lost)
	return {"released": released, "recovered": recovered, "lost": lost}


static func preview_demolition(simulation: VillageSimulation, building: BuildingState) -> Dictionary:
	var definition := simulation.catalog.get_building(building.definition_id)
	var total: Dictionary[StringName, int] = {}
	for level in range(1, building.level + 1):
		var cost := definition.get_level(level).cost
		for resource_id in cost:
			total[resource_id] = total.get(resource_id, 0) + cost[resource_id]
	var recovered: Dictionary[StringName, int] = {}
	var lost: Dictionary[StringName, int] = {}
	var permille := simulation.catalog.balance.demolition_refund_permille
	for resource_id in total:
		var refund := total[resource_id] * permille / SimulationContext.PERMILLE
		_split_refund(simulation, resource_id, refund, recovered, lost)
	return {"released": {}, "recovered": recovered, "lost": lost}


static func _split_refund(
	simulation: VillageSimulation,
	resource_id: StringName,
	refund: int,
	recovered: Dictionary[StringName, int],
	lost: Dictionary[StringName, int]
) -> void:
	var room := maxi(0, simulation.get_capacity(resource_id) - simulation.get_amount(resource_id))
	var accepted := mini(refund, room)
	if accepted > 0:
		recovered[resource_id] = accepted
	if refund > accepted:
		lost[resource_id] = refund - accepted
