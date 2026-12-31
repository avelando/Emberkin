class_name UiBuild
extends RefCounted


static func label(variation: StringName = &"", wraps: bool = false) -> Label:
	var node := Label.new()
	node.theme_type_variation = variation
	if wraps:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


static func button(variation: StringName = &"") -> Button:
	var node := Button.new()
	node.theme_type_variation = variation
	node.custom_minimum_size = Vector2(UiMetrics.TOUCH_TARGET, UiMetrics.TOUCH_TARGET)
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	node.focus_mode = Control.FOCUS_NONE
	Motion.add_press_feedback(node)
	return node


static func set_icon(node: Button, icon: Texture2D, width: int = UiMetrics.ICON_ACTION, is_stacked: bool = true) -> void:
	node.icon = icon
	node.add_theme_constant_override(&"icon_max_width", width)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if is_stacked else HORIZONTAL_ALIGNMENT_LEFT
	node.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	if is_stacked:
		caption(node, node.text)


static func caption(node: Button, text: String) -> void:
	node.text = text
	node.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER if text.is_empty() else VERTICAL_ALIGNMENT_TOP


static func icon_button(icon: Texture2D, variation: StringName = &"", is_stacked: bool = true) -> Button:
	var node := button(variation)
	set_icon(node, icon, UiMetrics.ICON_ACTION, is_stacked)
	return node


static func picture(height: int) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.custom_minimum_size = Vector2(height, height)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return node


static func column(separation: int = UiMetrics.GAP) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override(&"separation", separation)
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	return node


static func row(separation: int = UiMetrics.GAP) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override(&"separation", separation)
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	return node


static func flow() -> HFlowContainer:
	var node := HFlowContainer.new()
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	return node


static func card() -> PanelContainer:
	var node := PanelContainer.new()
	node.theme_type_variation = EmberTheme.CARD
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	return node


static func progress() -> ProgressBar:
	var node := ProgressBar.new()
	node.show_percentage = false
	node.max_value = 1.0
	node.step = 0.001
	node.custom_minimum_size.y = UiMetrics.PROGRESS_HEIGHT
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	return node


static func expand(node: Control) -> Control:
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


static func fill_pairs(line: HBoxContainer, parts: Array[Dictionary]) -> void:
	while line.get_child_count() < parts.size() * 2:
		var picture_node := picture(UiMetrics.ICON_SMALL)
		line.add_child(picture_node)
		var text_node := label()
		text_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(text_node)
	for index in line.get_child_count() / 2:
		var is_used := index < parts.size()
		var picture_node := line.get_child(index * 2) as TextureRect
		var text_node := line.get_child(index * 2 + 1) as Label
		picture_node.visible = is_used and parts[index]["icon"] != null
		text_node.visible = is_used and not String(parts[index]["text"]).is_empty()
		if is_used:
			picture_node.texture = parts[index]["icon"]
			text_node.text = parts[index]["text"]


static func set_lines(container: VBoxContainer, lines: PackedStringArray, variation: StringName) -> void:
	while container.get_child_count() < lines.size():
		container.add_child(label(variation, true))
	for index in container.get_child_count():
		var line := container.get_child(index) as Label
		line.visible = index < lines.size()
		if line.visible:
			line.text = lines[index]
