class_name PlacementValidator
extends RefCounted

var _context: SimulationContext
var _ledger: ResourceLedger


func _init(context: SimulationContext, ledger: ResourceLedger) -> void:
	_context = context
	_ledger = ledger


func check_placement(definition_id: StringName, cell: Vector2i) -> CommandResult:
	var definition := _context.get_building_definition(definition_id)
	if definition == null or definition.get_level(1) == null:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	if not definition.is_buildable:
		return CommandResult.failure(CommandResult.Code.NOT_ALLOWED)
	if definition.max_count > 0 and _count_buildings(definition_id) >= definition.max_count:
		return CommandResult.failure(CommandResult.Code.MAX_COUNT_REACHED)
	var area := Rect2i(cell, definition.footprint)
	var terrain := _check_area(area)
	if not terrain.is_ok():
		return terrain
	if definition.required_terrain != &"" and not _touches(area, definition.required_terrain):
		return CommandResult.failure(CommandResult.Code["NEEDS_%s" % String(definition.required_terrain).to_upper()])
	return _check_level(definition.get_level(1))


func check_upgrade(building_id: int) -> CommandResult:
	var building := _context.state.find_building(building_id)
	if building == null:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	var definition := _context.get_building_definition(building.definition_id)
	if definition.evolves_automatically:
		return CommandResult.failure(CommandResult.Code.NOT_ALLOWED, {"reason": "automatic_evolution"})
	if building.is_under_construction():
		return CommandResult.failure(CommandResult.Code.ALREADY_UNDER_CONSTRUCTION)
	if building.level >= definition.get_max_level():
		return CommandResult.failure(CommandResult.Code.MAX_LEVEL_REACHED)
	return _check_level(definition.get_level(building.level + 1))


func get_area(building: BuildingState) -> Rect2i:
	return Rect2i(building.cell, _context.get_building_definition(building.definition_id).footprint)


func _check_area(area: Rect2i) -> CommandResult:
	if not Rect2i(Vector2i.ZERO, _context.catalog.map.size).encloses(area):
		return CommandResult.failure(CommandResult.Code.OUT_OF_BOUNDS)
	for building in _context.state.buildings:
		if get_area(building).intersects(area):
			return CommandResult.failure(CommandResult.Code.OVERLAPS_BUILDING, {"building_id": building.id})
	for cell in _context.catalog.map.get_impassable_cells():
		if area.has_point(cell):
			return CommandResult.failure(CommandResult.Code.BLOCKED_TERRAIN)
	for spot in _context.state.spots:
		if area.has_point(spot.cell):
			return CommandResult.failure(CommandResult.Code.BLOCKED_TERRAIN, {"reason": "gathering_spot"})
	for camp_cell in _context.catalog.map.camp_cells:
		if area.has_point(camp_cell):
			return CommandResult.failure(CommandResult.Code.BLOCKED_TERRAIN, {"reason": "camp"})
	for tree in _context.state.trees:
		if area.has_point(tree.cell):
			return CommandResult.failure(CommandResult.Code.BLOCKED_TERRAIN)
	return CommandResult.success()


func _touches(area: Rect2i, terrain: StringName) -> bool:
	for cell in _context.catalog.map.get_terrain_cells(terrain):
		var across := area.grow_individual(1, 0, 1, 0).has_point(cell)
		var along := area.grow_individual(0, 1, 0, 1).has_point(cell)
		if across or along:
			return true
	return false


func _check_level(level: BuildingLevelDefinition) -> CommandResult:
	var required: Dictionary[StringName, int] = {}
	for definition_id in level.required_building_levels:
		if not _has_building_level(definition_id, level.required_building_levels[definition_id]):
			required[definition_id] = level.required_building_levels[definition_id]
	if not required.is_empty():
		return CommandResult.failure(CommandResult.Code.REQUIREMENT_NOT_MET, {"required": required})
	var missing := _ledger.find_missing(level.cost, ResourceLedger.Purpose.CONSTRUCTION)
	if not missing.is_empty():
		return CommandResult.failure(CommandResult.Code.INSUFFICIENT_RESOURCES, {"missing": missing})
	return CommandResult.success()


func _count_buildings(definition_id: StringName) -> int:
	var count := 0
	for building in _context.state.buildings:
		if building.definition_id == definition_id:
			count += 1
	return count


func _has_building_level(definition_id: StringName, level: int) -> bool:
	for building in _context.state.buildings:
		if building.definition_id == definition_id and building.level >= level:
			return true
	return false
