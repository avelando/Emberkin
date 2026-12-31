class_name SimulationEvent
extends RefCounted

enum Kind {
	RESOURCE_PRODUCED,
	RESOURCE_CONSUMED,
	RESOURCE_SHORTAGE,
	STORAGE_FULL,
	CONSTRUCTION_STARTED,
	CONSTRUCTION_COMPLETED,
	CONSTRUCTION_CANCELLED,
	BUILDING_DEMOLISHED,
	VILLAGER_ARRIVED,
	SEASON_CHANGED,
	SEASON_WARNING,
	CLOTHES_WORN_OUT,
	HOUSE_EVOLVED,
	CARGO_DELIVERED,
}

var kind: Kind
var at_ms: int
var details: Dictionary


static func create(event_kind: Kind, event_ms: int, event_details: Dictionary = {}) -> SimulationEvent:
	var event := SimulationEvent.new()
	event.kind = event_kind
	event.at_ms = event_ms
	event.details = event_details
	return event
