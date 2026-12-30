class_name NeedsList
extends PanelContainer

const MAXIMUM_ENTRIES := 3
const MARKER_SIZE := Vector2(8, 0)

var _markers: Array[ColorRect] = []
var _labels: Array[Label] = []


func _init() -> void:
	theme_type_variation = EmberTheme.HUD_CARD
	custom_minimum_size.x = UiMetrics.SIDE_COLUMN_WIDTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layout := UiBuild.column()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	for index in MAXIMUM_ENTRIES:
		var row := UiBuild.row()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layout.add_child(row)
		var marker := ColorRect.new()
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.custom_minimum_size = MARKER_SIZE
		row.add_child(marker)
		var label := UiBuild.label(EmberTheme.SMALL, true)
		row.add_child(label)
		_markers.append(marker)
		_labels.append(label)


func refresh(simulation: VillageSimulation) -> void:
	var needs := _most_urgent(simulation.get_needs())
	for index in MAXIMUM_ENTRIES:
		var row := _labels[index].get_parent() as Control
		row.visible = index < maxi(needs.size(), 1)
		if index < needs.size():
			_labels[index].text = UiText.need(simulation.catalog, needs[index])
			_markers[index].color = _severity_color(needs[index]["severity"])
		elif index == 0:
			_labels[index].text = UiText.translate("need.none")
			_markers[index].color = UiPalette.STONE


func get_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for label in _labels:
		if (label.get_parent() as Control).visible:
			lines.append(label.text)
	return lines


func _most_urgent(needs: Array[Dictionary]) -> Array[Dictionary]:
	var ordered: Array[Dictionary] = []
	for severity: int in [NeedsSystem.Severity.CRITICAL, NeedsSystem.Severity.WARNING, NeedsSystem.Severity.INFO]:
		for need in needs:
			if need["severity"] == severity:
				ordered.append(need)
	return ordered.slice(0, MAXIMUM_ENTRIES)


func _severity_color(severity: int) -> Color:
	match severity:
		NeedsSystem.Severity.CRITICAL:
			return UiPalette.ROOF
		NeedsSystem.Severity.WARNING:
			return UiPalette.EMBER
	return UiPalette.STONE_DARK
