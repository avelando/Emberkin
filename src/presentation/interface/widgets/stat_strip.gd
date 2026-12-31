class_name StatStrip
extends HFlowContainer

var stats: Array[IconStat] = []
var _is_stacked: bool
var _icon_width: int


func _init(is_stacked: bool = true, icon_width: int = UiMetrics.ICON_STAT) -> void:
	_is_stacked = is_stacked
	_icon_width = icon_width
	mouse_filter = Control.MOUSE_FILTER_PASS


func show_entries(entries: Array[Dictionary]) -> void:
	while stats.size() < entries.size():
		var stat := IconStat.new(_is_stacked, _icon_width)
		add_child(stat)
		stats.append(stat)
	for index in stats.size():
		stats[index].visible = index < entries.size()
		if stats[index].visible:
			stats[index].show_entry(entries[index])
	visible = not entries.is_empty()


func find_stat(id: StringName) -> IconStat:
	for stat in stats:
		if stat.visible and stat.entry.get("id") == id:
			return stat
	return null


func get_text(id: StringName) -> String:
	var stat := find_stat(id)
	return stat.get_value_text() if stat != null else ""


func get_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for stat in stats:
		if stat.visible:
			ids.append(stat.entry.get("id"))
	return ids
