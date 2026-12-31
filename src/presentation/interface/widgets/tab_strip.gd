class_name TabStrip
extends HFlowContainer

signal selected(id: StringName)

var buttons: Dictionary[StringName, Button] = {}
var current: StringName = &""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override(&"h_separation", UiMetrics.SMALL_GAP)
	add_theme_constant_override(&"v_separation", UiMetrics.SMALL_GAP)


func show_tabs(tabs: Array[Dictionary]) -> void:
	for tab in tabs:
		var id: StringName = tab["id"]
		if not buttons.has(id):
			var button := UiBuild.button(EmberTheme.TAB)
			UiBuild.set_icon(button, tab["icon"], UiMetrics.ICON_STAT)
			button.pressed.connect(func() -> void: selected.emit(id))
			add_child(button)
			buttons[id] = button
		var button := buttons[id]
		button.visible = tab.get("is_visible", true)
		button.tooltip_text = tab["title"]
		UiBuild.caption(button, tab.get("text", ""))


func select(id: StringName) -> void:
	current = id
	for other: StringName in buttons:
		buttons[other].theme_type_variation = EmberTheme.TAB_SELECTED if other == id else EmberTheme.TAB


func is_shown(id: StringName) -> bool:
	return buttons.has(id) and buttons[id].visible
