class_name CargoLine
extends HBoxContainer

var stats: StatStrip
var _icon: TextureRect


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override(&"separation", UiMetrics.GAP)
	visible = false
	_icon = UiBuild.picture(UiMetrics.ICON_STAT)
	_icon.texture = UiIcons.interface(&"cart")
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_icon)
	stats = StatStrip.new()
	add_child(UiBuild.expand(stats))


func show_amounts(simulation: VillageSimulation, resource_ids: Array[StringName]) -> void:
	var entries: Array[Dictionary] = []
	for resource_id in resource_ids:
		var cargo := UiContent.incoming(simulation, resource_id)
		if not cargo.is_empty():
			entries.append(UiEntries.on_the_way(simulation, resource_id, "+%d" % cargo["amount"], cargo))
	_show(entries)


func show_next_arrival(simulation: VillageSimulation, building_id: int) -> void:
	var cargo := UiContent.next_delivery(simulation, building_id)
	var entries: Array[Dictionary] = []
	if not cargo.is_empty():
		var remaining := UiText.duration(cargo["arrival_ms"] - simulation.state.elapsed_ms)
		entries.append(UiEntries.on_the_way(simulation, cargo["resource_id"], remaining, cargo))
	_show(entries)


func _show(entries: Array[Dictionary]) -> void:
	stats.show_entries(entries)
	visible = not entries.is_empty()
