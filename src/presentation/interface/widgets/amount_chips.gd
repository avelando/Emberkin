class_name AmountChips
extends HFlowContainer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override(&"h_separation", UiMetrics.LARGE_GAP)


func show_amounts(catalog: GameCatalog, counts: Dictionary, missing: Dictionary = {}, prefix: String = "") -> void:
	var used := 0
	for index in catalog.resources.size():
		var definition := catalog.resources[index]
		if not counts.has(definition.id):
			continue
		var chip := _chip_at(used)
		used += 1
		var badge := chip.get_child(0) as IconBadge
		var label := chip.get_child(1) as Label
		var display_name := UiText.translate(definition.name_key)
		badge.show_identity(display_name, definition.icon, UiPalette.badge_color(index))
		var is_missing := missing.has(definition.id)
		label.theme_type_variation = EmberTheme.WARNING if is_missing else EmberTheme.SMALL
		var text := "%s %s%d" % [display_name, prefix, counts[definition.id]]
		if is_missing:
			text += " (−%d)" % missing[definition.id]
		label.text = text
		chip.visible = true
	for index in range(used, get_child_count()):
		(get_child(index) as Control).visible = false


func chip_texts() -> PackedStringArray:
	var texts: PackedStringArray = []
	for chip in get_children():
		if (chip as Control).visible:
			texts.append((chip.get_child(1) as Label).text)
	return texts


func _chip_at(index: int) -> HBoxContainer:
	if index < get_child_count():
		return get_child(index) as HBoxContainer
	var chip := UiBuild.row(UiMetrics.SMALL_GAP)
	chip.add_child(IconBadge.new(UiMetrics.SMALL_BADGE))
	chip.add_child(UiBuild.label(EmberTheme.SMALL))
	add_child(chip)
	return chip
