class_name StorageSection
extends PanelSection

var stats: StatStrip
var cargo: CargoLine


func _init() -> void:
	super()
	stats = StatStrip.new()
	layout.add_child(stats)
	cargo = CargoLine.new()
	layout.add_child(cargo)


func refresh(simulation: VillageSimulation, storage_id: StringName) -> void:
	set_heading(&"cat_storage", UiText.translate("storage." + String(storage_id)))
	var entries: Array[Dictionary] = []
	var stored: Array[StringName] = []
	for definition in UiContent.stored_in(simulation.catalog, storage_id):
		var amount := simulation.get_amount(definition.id)
		var limit := simulation.get_capacity(definition.id)
		var state := IconStat.State.FULL if amount >= limit else IconStat.State.NONE
		var entry := UiEntries.resource(simulation.catalog, definition.id, "%d/%d" % [amount, limit], state)
		entry["route"] = {"kind": UiContent.ROUTE_RESOURCE, "target": definition.id}
		entry["action_text"] = UiText.translate("action.manage")
		entries.append(entry)
		stored.append(definition.id)
	stats.show_entries(entries)
	cargo.show_amounts(simulation, stored)
