class_name OfflineProgress
extends RefCounted

const DEFAULT_SLICE_MS := 60000
const EVENT_SIGNAL := &"event_raised"

var _slice_ms: int
var _simulation: RefCounted
var _summary: OfflineSummary
var _remaining_ms: int = 0
var _initial_amounts: Dictionary = {}


func _init(slice_ms: int = DEFAULT_SLICE_MS) -> void:
	_slice_ms = maxi(slice_ms, 1)


func run(simulation: RefCounted, elapsed_ms: int) -> OfflineSummary:
	begin(simulation, elapsed_ms)
	while step():
		pass
	return finish()


func begin(simulation: RefCounted, elapsed_ms: int) -> void:
	cancel()
	_simulation = simulation
	_summary = OfflineSummary.new()
	_remaining_ms = maxi(elapsed_ms, 0)
	_initial_amounts = _read_amounts()
	_simulation.connect(EVENT_SIGNAL, _on_event_raised)


func step() -> bool:
	if _simulation == null or _remaining_ms == 0:
		return false
	var delta_ms := mini(_slice_ms, _remaining_ms)
	_simulation.call(&"advance", delta_ms)
	_remaining_ms -= delta_ms
	_summary.elapsed_ms += delta_ms
	return _remaining_ms > 0


func finish() -> OfflineSummary:
	if _simulation == null:
		return null
	var summary := _summary
	_record_differences(summary, _read_amounts())
	cancel()
	return summary


func cancel() -> void:
	if _simulation != null and _simulation.is_connected(EVENT_SIGNAL, _on_event_raised):
		_simulation.disconnect(EVENT_SIGNAL, _on_event_raised)
	_simulation = null
	_summary = null
	_remaining_ms = 0


func _read_amounts() -> Dictionary:
	var state: VillageState = _simulation.get(&"state")
	return state.amounts.duplicate()


func _record_differences(summary: OfflineSummary, final_amounts: Dictionary) -> void:
	var resource_ids := _initial_amounts.duplicate()
	resource_ids.merge(final_amounts)
	for resource_id: StringName in resource_ids:
		var difference: int = final_amounts.get(resource_id, 0) - _initial_amounts.get(resource_id, 0)
		if difference != 0:
			summary.resource_differences[resource_id] = difference


func _on_event_raised(event: SimulationEvent) -> void:
	_summary.record(event)
