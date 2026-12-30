class_name GatheringSystem
extends RefCounted

var _context: SimulationContext
var _ledger: ResourceLedger
var _production: ProductionSystem


func _init(context: SimulationContext, ledger: ResourceLedger, production: ProductionSystem) -> void:
	_context = context
	_ledger = ledger
	_production = production


func get_spots() -> Array[Dictionary]:
	var spots: Array[Dictionary] = []
	for spot in _context.state.spots:
		var definition := _context.catalog.get_spot(spot.kind)
		var amount := _get_amount(spot, definition)
		var remaining_ms := 0
		if amount < definition.maximum:
			remaining_ms = spot.updated_ms + (definition.maximum - spot.amount) * _get_interval_ms(definition) - _context.state.elapsed_ms
		spots.append({
			"id": spot.id,
			"kind": spot.kind,
			"cell": spot.cell,
			"resource_id": definition.resource_id,
			"amount": amount,
			"maximum": definition.maximum,
			"minutes_to_full": (remaining_ms + 59999) / 60000,
		})
	return spots


func collect(spot_id: int) -> CommandResult:
	var spot := _context.state.find_spot(spot_id)
	if spot == null:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	var definition := _context.catalog.get_spot(spot.kind)
	var amount := _get_amount(spot, definition)
	if amount == 0:
		return CommandResult.failure(CommandResult.Code.SPOT_EMPTY)
	var taken := mini(amount, _production.get_room(definition.resource_id, _ledger.get_capacity(definition.resource_id)))
	if taken == 0:
		return CommandResult.failure(CommandResult.Code.STORAGE_FULL)
	if amount == definition.maximum:
		spot.updated_ms = _context.state.elapsed_ms
	else:
		spot.updated_ms += (amount - spot.amount) * _get_interval_ms(definition)
	spot.amount = amount - taken
	_ledger.add(definition.resource_id, taken)
	return CommandResult.success({"resource_id": definition.resource_id, "amount": taken})


func _get_amount(spot: SpotState, definition: GatheringSpotDefinition) -> int:
	var regrown := (_context.state.elapsed_ms - spot.updated_ms) / _get_interval_ms(definition)
	return mini(definition.maximum, spot.amount + regrown)


func _get_interval_ms(definition: GatheringSpotDefinition) -> int:
	return maxi(1, definition.regeneration_seconds) * 1000
