class_name ResourcePanel
extends SidePanel

const PROTECTED_STEP := 5
const STATS: Array[StringName] = [&"amount", &"capacity", &"reserved", &"available"]

var resource_id: StringName = &""
var minus_button: RepeatButton
var plus_button: RepeatButton
var _stat_names: Dictionary[StringName, Label] = {}
var _stat_values: Dictionary[StringName, Label] = {}
var _protected_title: Label
var _protected_value: Label
var _hint: Label


func _init() -> void:
	super()
	var card := UiBuild.card()
	body.add_child(card)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(grid)
	for stat in STATS:
		var stat_name := UiBuild.label(EmberTheme.SMALL)
		var value := UiBuild.label(EmberTheme.VALUE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(UiBuild.expand(stat_name))
		grid.add_child(value)
		_stat_names[stat] = stat_name
		_stat_values[stat] = value
	var protected_card := UiBuild.card()
	body.add_child(protected_card)
	var layout := UiBuild.column()
	protected_card.add_child(layout)
	_protected_title = UiBuild.label(EmberTheme.HEADING)
	layout.add_child(_protected_title)
	var stepper := UiBuild.row(UiMetrics.LARGE_GAP)
	stepper.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(stepper)
	minus_button = _step_button("−", -PROTECTED_STEP)
	stepper.add_child(minus_button)
	_protected_value = UiBuild.label(EmberTheme.TITLE)
	_protected_value.custom_minimum_size.x = UiMetrics.TOUCH_TARGET
	_protected_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stepper.add_child(_protected_value)
	plus_button = _step_button("+", PROTECTED_STEP)
	stepper.add_child(plus_button)
	_hint = UiBuild.label(EmberTheme.SMALL, true)
	layout.add_child(_hint)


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
	var values := {
		&"amount": simulation.get_amount(resource_id),
		&"capacity": simulation.get_capacity(resource_id),
		&"reserved": simulation.state.reserved.get(resource_id, 0),
		&"available": simulation.get_available(resource_id),
	}
	for stat in STATS:
		_stat_names[stat].text = UiText.translate("resource.detail." + String(stat))
		_stat_values[stat].text = str(values[stat])
	var protected := _get_protected()
	_protected_title.text = UiText.translate("resource.detail.protected")
	_protected_value.text = str(protected)
	_hint.text = UiText.translate("resource.detail.protected_hint")
	minus_button.disabled = protected <= 0
	plus_button.disabled = protected >= simulation.get_capacity(resource_id)


func get_stat_text(stat: StringName) -> String:
	return _stat_values[stat].text


func get_protected_text() -> String:
	return _protected_value.text


func _get_protected() -> int:
	return session.simulation.state.protected_stock.get(resource_id, 0)


func _step_button(symbol: String, delta: int) -> RepeatButton:
	var button := RepeatButton.new()
	button.text = symbol
	button.stepped.connect(func() -> void: _change_protected(delta))
	return button


func _change_protected(delta: int) -> void:
	var limit := session.simulation.get_capacity(resource_id)
	session.set_protected_stock(resource_id, clampi(_get_protected() + delta, 0, limit))
	refresh()
