class_name BarChart
extends HBoxContainer

var columns: Array[IconStat] = []
var _bars: Array[ColorRect] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override(&"separation", UiMetrics.GAP)


func show_bars(entries: Array[Dictionary]) -> void:
	while columns.size() < entries.size():
		_add_column()
	var peak := 1
	for entry in entries:
		peak = maxi(peak, entry["value"])
	for index in columns.size():
		var column := columns[index].get_parent() as Control
		column.visible = index < entries.size()
		if not column.visible:
			continue
		var entry := entries[index]
		var ratio := float(entry["value"]) / float(peak)
		_bars[index].custom_minimum_size.y = maxf(4.0, UiMetrics.BAR_HEIGHT * ratio)
		_bars[index].color = UiPalette.EMBER if entry.get("state") == IconStat.State.CURRENT else UiPalette.WOOD_LIGHT
		columns[index].show_entry(entry)


func get_values() -> Array[String]:
	var values: Array[String] = []
	for column in columns:
		values.append(column.get_value_text())
	return values


func _add_column() -> void:
	var column := UiBuild.column(UiMetrics.SMALL_GAP)
	column.alignment = BoxContainer.ALIGNMENT_END
	column.custom_minimum_size.y = UiMetrics.BAR_HEIGHT + UiMetrics.TOUCH_TARGET
	add_child(column)
	var bar := ColorRect.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bar)
	_bars.append(bar)
	var stat := IconStat.new()
	column.add_child(stat)
	columns.append(stat)
