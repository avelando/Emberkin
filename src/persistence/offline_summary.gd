class_name OfflineSummary
extends RefCounted

var elapsed_ms: int
var resource_differences: Dictionary[StringName, int] = {}
var constructions_completed: Array[Dictionary] = []
var arrivals: Array[Dictionary] = []
var seasons_passed: int
var shortages: Array[Dictionary] = []
var storage_full_notices: Array[Dictionary] = []


func record(event: SimulationEvent) -> void:
	match event.kind:
		SimulationEvent.Kind.CONSTRUCTION_COMPLETED, SimulationEvent.Kind.HOUSE_EVOLVED:
			constructions_completed.append(_entry(event))
		SimulationEvent.Kind.VILLAGER_ARRIVED:
			arrivals.append(_entry(event))
		SimulationEvent.Kind.SEASON_CHANGED:
			seasons_passed += 1
		SimulationEvent.Kind.RESOURCE_SHORTAGE:
			_group(shortages, event)
		SimulationEvent.Kind.STORAGE_FULL:
			_group(storage_full_notices, event)


func _entry(event: SimulationEvent) -> Dictionary:
	return {"at_ms": event.at_ms, "details": event.details.duplicate(true)}


func _group(notices: Array[Dictionary], event: SimulationEvent) -> void:
	for notice in notices:
		if notice["details"] == event.details:
			notice["count"] += 1
			notice["last_at_ms"] = event.at_ms
			return
	notices.append({
		"details": event.details.duplicate(true),
		"count": 1,
		"first_at_ms": event.at_ms,
		"last_at_ms": event.at_ms,
	})
