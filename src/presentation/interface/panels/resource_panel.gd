class_name ResourcePanel
extends SidePanel

const PROTECTED_STEP := 5
const STAT_ICONS: Dictionary[StringName, StringName] = {
	&"amount": &"cat_storage",
	&"capacity": &"full",
	&"reserved": &"build",
	&"available": &"confirm",
}

var resource_id: StringName = &""
var minus_button: RepeatButton
var plus_button: RepeatButton
var stats: StatStrip
var cargo: CargoLine
var _portrait: TextureRect
var _protected: PanelSection
var _protected_value: Label
var _hint: Label


func _init() -> void:
	super()
	_portrait = UiBuild.picture(UiMetrics.PORTRAIT_SIZE)
	body.add_child(_portrait)
	stats = StatStrip.new()
	stats.alignment = FlowContainer.ALIGNMENT_CENTER
	body.add_child(stats)
	cargo = CargoLine.new()
	body.add_child(cargo)
	_protected = PanelSection.new()
	body.add_child(_protected)
	var stepper := UiBuild.row(UiMetrics.LARGE_GAP)
	stepper.alignment = BoxContainer.ALIGNMENT_CENTER
	_protected.layout.add_child(stepper)
	minus_button = _step_button(&"minus", -PROTECTED_STEP)
	stepper.add_child(minus_button)
	_protected_value = UiBuild.label(EmberTheme.TITLE)
	_protected_value.custom_minimum_size.x = UiMetrics.TOUCH_TARGET
	_protected_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_protected_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stepper.add_child(_protected_value)
	plus_button = _step_button(&"plus", PROTECTED_STEP)
	stepper.add_child(plus_button)
	_hint = UiBuild.label(EmberTheme.SMALL, true)
	_protected.layout.add_child(_hint)


func show_resource(id: StringName) -> void:
	resource_id = id
	scroll_to_top()
	refresh()


func refresh() -> void:
	super()
	if not can_refresh() or resource_id == &"":
		return
	var simulation := session.simulation
	set_title(UiText.resource_name(simulation.catalog, resource_id))
	_portrait.texture = UiIcons.resource(resource_id)
	var values := {
		&"amount": simulation.get_amount(resource_id),
		&"capacity": simulation.get_capacity(resource_id),
		&"reserved": simulation.state.reserved.get(resource_id, 0),
		&"available": simulation.get_available(resource_id),
	}
	var entries: Array[Dictionary] = []
	for stat: StringName in STAT_ICONS:
		entries.append(UiEntries.make(stat, UiIcons.interface(STAT_ICONS[stat]), str(values[stat]), "resource.detail." + String(stat), {"value": values[stat]}))
	stats.show_entries(entries)
	cargo.show_amounts(simulation, [resource_id] as Array[StringName])
	var protected := _get_protected()
	_protected.set_heading(&"lock", UiText.translate("resource.detail.protected.title"))
	_protected_value.text = str(protected)
	_hint.text = UiText.translate("resource.detail.protected.hint")
	minus_button.disabled = protected <= 0
	plus_button.disabled = protected >= simulation.get_capacity(resource_id)


func get_stat_text(stat: StringName) -> String:
	return stats.get_text(stat)


func get_protected_text() -> String:
	return _protected_value.text


func _get_protected() -> int:
	return session.simulation.state.protected_stock.get(resource_id, 0)


func _step_button(icon: StringName, delta: int) -> RepeatButton:
	var button := RepeatButton.new()
	UiBuild.set_icon(button, UiIcons.interface(icon), UiMetrics.ICON_STAT)
	button.stepped.connect(func() -> void: _change_protected(delta))
	return button


func _change_protected(delta: int) -> void:
	var limit := session.simulation.get_capacity(resource_id)
	session.set_protected_stock(resource_id, clampi(_get_protected() + delta, 0, limit))
	refresh()
