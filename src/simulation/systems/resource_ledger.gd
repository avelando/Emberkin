class_name ResourceLedger
extends RefCounted

enum Purpose {
	SURVIVAL,
	PRODUCTION,
	CONSTRUCTION,
}

var _context: SimulationContext


func _init(context: SimulationContext) -> void:
	_context = context


func get_amount(resource_id: StringName) -> int:
	return _context.state.amounts.get(resource_id, 0)


func get_reserved(resource_id: StringName) -> int:
	return _context.state.reserved.get(resource_id, 0)


func get_available(resource_id: StringName) -> int:
	return get_amount(resource_id) - get_reserved(resource_id)


func get_available_total(resource_ids: Array[StringName]) -> int:
	var total := 0
	for resource_id in resource_ids:
		total += get_available(resource_id)
	return total


func get_spendable(resource_id: StringName, purpose: Purpose) -> int:
	var spendable := get_available(resource_id)
	if purpose != Purpose.SURVIVAL:
		spendable -= int(_context.state.protected_stock.get(resource_id, 0))
	return maxi(0, spendable)


func get_capacity(resource_id: StringName) -> int:
	var definition := _context.catalog.get_resource(resource_id)
	if definition == null:
		return 0
	var capacity := definition.base_capacity
	for building in _context.state.buildings:
		if building.level > 0:
			capacity += int(_context.get_level_definition(building).storage_bonus.get(resource_id, 0))
	return capacity


func get_capacities() -> Dictionary[StringName, int]:
	var capacities: Dictionary[StringName, int] = {}
	for definition in _context.catalog.resources:
		capacities[definition.id] = definition.base_capacity
	for building in _context.state.buildings:
		if building.level > 0:
			var bonus := _context.get_level_definition(building).storage_bonus
			for resource_id in bonus:
				capacities[resource_id] = capacities.get(resource_id, 0) + bonus[resource_id]
	return capacities


func find_missing(cost: Dictionary[StringName, int], purpose: Purpose) -> Dictionary[StringName, int]:
	var missing: Dictionary[StringName, int] = {}
	for resource_id in cost:
		var shortfall := cost[resource_id] - get_spendable(resource_id, purpose)
		if shortfall > 0:
			missing[resource_id] = shortfall
	return missing


func add(resource_id: StringName, amount: int) -> int:
	var accepted := clampi(get_capacity(resource_id) - get_amount(resource_id), 0, maxi(0, amount))
	_context.state.amounts[resource_id] = get_amount(resource_id) + accepted
	return accepted


func consume(resource_id: StringName, amount: int, purpose: Purpose) -> int:
	var taken := clampi(amount, 0, get_spendable(resource_id, purpose))
	_remove(resource_id, taken)
	return taken


func reserve(cost: Dictionary[StringName, int]) -> void:
	for resource_id in cost:
		_context.state.reserved[resource_id] = get_reserved(resource_id) + cost[resource_id]


func release(cost: Dictionary[StringName, int]) -> void:
	for resource_id in cost:
		_context.state.reserved[resource_id] = get_reserved(resource_id) - cost[resource_id]


func consume_reserved(parcel: Dictionary[StringName, int]) -> void:
	release(parcel)
	for resource_id in parcel:
		_remove(resource_id, parcel[resource_id])


func record_capacity_drop() -> void:
	for definition in _context.catalog.resources:
		var amount := get_amount(definition.id)
		if amount > get_capacity(definition.id):
			_context.state.overflow_allowance[definition.id] = amount


func _remove(resource_id: StringName, amount: int) -> void:
	_context.state.amounts[resource_id] = get_amount(resource_id) - amount
	var allowance: Dictionary[StringName, int] = _context.state.overflow_allowance
	if not allowance.has(resource_id):
		return
	if get_amount(resource_id) <= get_capacity(resource_id):
		allowance.erase(resource_id)
	else:
		allowance[resource_id] = get_amount(resource_id)
