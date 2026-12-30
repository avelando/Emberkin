class_name BalanceStrategy
extends RefCounted

const MINUTE_MS := 60_000

var actions: VillageActions
var command_gain: int = 0


func setup(village: VillageSimulation) -> void:
	actions = VillageActions.new(village)


func get_id() -> String:
	return "passive"


func act() -> void:
	pass


func get_wait_ms() -> int:
	return 60 * MINUTE_MS
