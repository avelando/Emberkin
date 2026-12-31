class_name PlacementBar
extends PanelContainer

signal cancel_pressed
signal confirm_pressed

var cancel_button: Button
var confirm_button: Button
var reach_stat: IconStat
var definition_id: StringName = &""
var _picture: TextureRect
var _prompt: Label


func _init() -> void:
	theme_type_variation = EmberTheme.HUD_CARD
	visible = false
	var layout := UiBuild.row(UiMetrics.LARGE_GAP)
	add_child(layout)
	_picture = UiBuild.picture(UiMetrics.TOUCH_TARGET)
	layout.add_child(_picture)
	_prompt = UiBuild.label(EmberTheme.HEADING, true)
	_prompt.custom_minimum_size.x = UiMetrics.BUBBLE_WIDTH
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layout.add_child(_prompt)
	reach_stat = IconStat.new()
	reach_stat.visible = false
	layout.add_child(reach_stat)
	cancel_button = UiBuild.icon_button(UiIcons.interface(&"cancel"))
	cancel_button.pressed.connect(func() -> void: cancel_pressed.emit())
	layout.add_child(cancel_button)
	confirm_button = UiBuild.icon_button(UiIcons.interface(&"confirm"), EmberTheme.PRIMARY)
	confirm_button.pressed.connect(func() -> void: confirm_pressed.emit())
	layout.add_child(confirm_button)


func refresh(catalog: GameCatalog) -> void:
	if definition_id == &"":
		return
	_picture.texture = UiContent.building_picture(catalog, catalog.get_building(definition_id), 1)
	_picture.visible = _picture.texture != null
	_prompt.text = UiText.translate("placement.prompt", {"name": UiText.building_name(catalog, definition_id)})
	UiBuild.caption(cancel_button, UiText.translate("placement.cancel"))
	UiBuild.caption(confirm_button, UiText.translate("placement.confirm"))


func show_reach(people: int) -> void:
	reach_stat.visible = people >= 0
	if reach_stat.visible:
		reach_stat.show_entry(UiEntries.make(&"reach", UiIcons.interface(&"reach"), str(people), "info.reach", {"value": people}))


func show_validity(is_valid: bool, reason: String) -> void:
	confirm_button.disabled = not is_valid
	if not is_valid:
		_prompt.text = reason


func get_prompt() -> String:
	return _prompt.text
