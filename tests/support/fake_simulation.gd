class_name FakeSimulation
extends RefCounted

signal event_raised(event: SimulationEvent)

var catalog: GameCatalog
var state := VillageState.new()
var advanced_deltas: Array[int] = []
var _schedule: Array[SimulationEvent] = []
var _changes: Array[Dictionary] = []


func schedule_event(kind: SimulationEvent.Kind, at_ms: int, details: Dictionary = {}) -> void:
	_schedule.append(SimulationEvent.create(kind, at_ms, details))


func schedule_change(resource_id: StringName, at_ms: int, amount: int) -> void:
	_changes.append({"resource_id": resource_id, "at_ms": at_ms, "amount": amount})


func advance(delta_ms: int) -> void:
	advanced_deltas.append(delta_ms)
	var start_ms := state.elapsed_ms
	state.elapsed_ms += delta_ms
	for change in _changes:
		if change["at_ms"] > start_ms and change["at_ms"] <= state.elapsed_ms:
			var resource_id: StringName = change["resource_id"]
			state.amounts[resource_id] = state.amounts.get(resource_id, 0) + change["amount"]
	for event in _schedule:
		if event.at_ms > start_ms and event.at_ms <= state.elapsed_ms:
			event_raised.emit(event)
