class_name StorageReportSystem
extends RefCounted

var _context: SimulationContext
var _ledger: ResourceLedger


func _init(context: SimulationContext, ledger: ResourceLedger) -> void:
	_context = context
	_ledger = ledger


func get_storage_report(building_id: int) -> Dictionary:
	var building := _context.state.find_building(building_id)
	if building == null or building.level == 0:
		return {}
	var own := _context.get_level_definition(building).storage_bonus
	var resources := {}
	for definition in _context.catalog.resources:
		if definition.storage_id != building.definition_id:
			continue
		resources[definition.id] = {
			"amount": _ledger.get_amount(definition.id),
			"reserved": _ledger.get_reserved(definition.id),
			"capacity": _ledger.get_capacity(definition.id),
			"own_capacity": int(own.get(definition.id, 0)),
			"incoming": _get_incoming(definition.id),
		}
	if resources.is_empty():
		return {}
	return {"storage_id": building.definition_id, "level": building.level, "resources": resources}


func _get_incoming(resource_id: StringName) -> int:
	var incoming := 0
	for cargo in _context.state.cargo:
		if cargo.resource_id == resource_id:
			incoming += cargo.amount
	for building in _context.state.buildings:
		if building.active_recipe_id != &"":
			incoming += int(_context.get_recipe(building.active_recipe_id).outputs.get(resource_id, 0))
	return incoming
