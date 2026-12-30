class_name ResourceChip
extends Button

var resource_id: StringName
var _badge: IconBadge
var _name: Label
var _amount: Label
var _reserved: Label


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(UiMetrics.RESOURCE_CHIP_WIDTH, UiMetrics.TOUCH_TARGET)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var layout := UiBuild.column(0)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	var header := UiBuild.row(UiMetrics.SMALL_GAP)
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(header)
	_badge = IconBadge.new(UiMetrics.SMALL_BADGE)
	header.add_child(_badge)
	_name = UiBuild.label(EmberTheme.SMALL)
	header.add_child(_name)
	_amount = _centered_label(EmberTheme.VALUE)
	layout.add_child(_amount)
	_reserved = _centered_label(EmberTheme.WARNING)
	layout.add_child(_reserved)


func refresh(simulation: VillageSimulation, index: int) -> void:
	var definition := simulation.catalog.resources[index]
	resource_id = definition.id
	var display_name := UiText.short_resource_name(simulation.catalog, definition.id)
	_badge.show_identity(display_name, definition.icon, UiPalette.badge_color(index))
	_name.text = display_name
	_amount.text = "%d/%d" % [simulation.get_amount(definition.id), simulation.get_capacity(definition.id)]
	var reserved: int = simulation.state.reserved.get(definition.id, 0)
	_reserved.visible = reserved > 0
	_reserved.text = UiText.translate("hud.reserved", {"amount": reserved})


func get_amount_text() -> String:
	return _amount.text


func get_reserved_text() -> String:
	return _reserved.text if _reserved.visible else ""


func get_name_text() -> String:
	return _name.text


func _centered_label(variation: StringName) -> Label:
	var label := UiBuild.label(variation)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
