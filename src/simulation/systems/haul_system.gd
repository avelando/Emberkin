class_name HaulSystem
extends RefCounted

var _context: SimulationContext
var _ledger: ResourceLedger
var _routes: RouteSystem


func _init(context: SimulationContext, ledger: ResourceLedger, routes: RouteSystem) -> void:
	_context = context
	_ledger = ledger
	_routes = routes


func get_carried(resource_id: StringName) -> int:
	var carried := 0
	for cargo in _context.state.cargo:
		if cargo.resource_id == resource_id:
			carried += cargo.amount
	return carried


func dispatch(building: BuildingState, resource_id: StringName, produced: int) -> int:
	var room := _routes.get_capacity(resource_id) - _ledger.get_amount(resource_id) - get_carried(resource_id)
	var accepted := clampi(room, 0, maxi(0, produced))
	if accepted == 0:
		return 0
	var trip := _routes.find_delivery(building, resource_id)
	var round_ms := maxi(1, _context.catalog.balance.haul_rounding_milliseconds)
	var cargo := CargoState.new()
	cargo.id = _context.state.next_cargo_id
	_context.state.next_cargo_id += 1
	cargo.from_building_id = building.id
	cargo.to_building_id = trip.x
	cargo.resource_id = resource_id
	cargo.amount = accepted
	cargo.departure_ms = _context.state.elapsed_ms
	cargo.arrival_ms = (cargo.departure_ms + maxi(1, trip.y) + round_ms - 1) / round_ms * round_ms
	_context.state.cargo.append(cargo)
	return accepted


func get_time_to_next_arrival(limit_ms: int) -> int:
	var soonest := limit_ms
	for cargo in _context.state.cargo:
		soonest = mini(soonest, maxi(1, cargo.arrival_ms - _context.state.elapsed_ms))
	return soonest


func resolve_arrivals() -> Array[StringName]:
	var delivered: Array[StringName] = []
	var travelling: Array[CargoState] = []
	for cargo in _context.state.cargo:
		if cargo.arrival_ms > _context.state.elapsed_ms:
			travelling.append(cargo)
			continue
		delivered.append(cargo.resource_id)
		var amount := _ledger.get_amount(cargo.resource_id) + cargo.amount
		_context.state.amounts[cargo.resource_id] = amount
		if amount > _routes.get_capacity(cargo.resource_id):
			_context.state.overflow_allowance[cargo.resource_id] = amount
		_context.raise_event(SimulationEvent.Kind.CARGO_DELIVERED, {"cargo_id": cargo.id, "building_id": cargo.to_building_id, "resource_id": cargo.resource_id, "amount": cargo.amount})
	if travelling.size() != _context.state.cargo.size():
		_context.state.cargo = travelling
	return delivered


func get_cargo() -> Array[Dictionary]:
	var cargo_list: Array[Dictionary] = []
	for cargo in _context.state.cargo:
		cargo_list.append({
			"id": cargo.id,
			"from_building_id": cargo.from_building_id,
			"to_building_id": cargo.to_building_id,
			"resource_id": cargo.resource_id,
			"amount": cargo.amount,
			"departure_ms": cargo.departure_ms,
			"arrival_ms": cargo.arrival_ms,
		})
	return cargo_list
