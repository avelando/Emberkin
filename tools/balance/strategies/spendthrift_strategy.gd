class_name SpendthriftStrategy
extends BalanceStrategy

const PURCHASES: Array[StringName] = [&"bandstand", &"healer_hut", &"house"]


func get_id() -> String:
	return "spendthrift"


func get_wait_ms() -> int:
	return MINUTE_MS


func act() -> void:
	for definition_id in PURCHASES:
		actions.place(definition_id)
	for building in actions.simulation.state.buildings.duplicate():
		if building.level > 0:
			actions.simulation.upgrade_building(building.id)
	actions.assign({actions.BUILDER: actions.get_builder_demand()})
