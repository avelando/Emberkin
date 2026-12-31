class_name RoadBar
extends PanelContainer

signal tool_chosen(tool_id: StringName)
signal moving_toggled(is_moving: bool)
signal details_requested(anchor: Control, entry: Dictionary)
signal close_pressed

var swatches: Dictionary[StringName, Texture2D] = {}
var tool_id: StringName = &""
var is_moving := false
var road_buttons: Dictionary[StringName, RoadButton] = {}
var eraser_button: RoadButton
var move_button: RoadButton
var close_button: Button
var _roads: HBoxContainer
var _details: Dictionary[StringName, Dictionary] = {}


func _init() -> void:
	theme_type_variation = EmberTheme.HUD_CARD
	visible = false
	var layout := UiBuild.row(UiMetrics.GAP)
	add_child(layout)
	_roads = UiBuild.row(UiMetrics.GAP)
	layout.add_child(_roads)
	eraser_button = _tool_button(&"eraser")
	eraser_button.pressed.connect(func() -> void: tool_chosen.emit(RoadPlan.ERASER))
	layout.add_child(eraser_button)
	move_button = _tool_button(&"move")
	move_button.pressed.connect(func() -> void: moving_toggled.emit(not is_moving))
	layout.add_child(move_button)
	close_button = UiBuild.icon_button(UiIcons.interface(&"close"))
	close_button.custom_minimum_size.x = UiMetrics.ACTION_WIDTH
	close_button.size_flags_vertical = Control.SIZE_SHRINK_END
	close_button.pressed.connect(func() -> void: close_pressed.emit())
	layout.add_child(close_button)


func refresh(simulation: VillageSimulation) -> void:
	for type in simulation.get_road_types():
		_refresh_road(simulation, type)
	eraser_button.set_selected(tool_id == RoadPlan.ERASER and not is_moving)
	move_button.set_selected(is_moving)
	UiBuild.caption(eraser_button, UiText.translate("road.bar.eraser"))
	UiBuild.caption(move_button, UiText.translate("road.bar.move"))
	UiBuild.caption(close_button, UiText.translate("road.bar.close"))


func _price_key(price: Dictionary, per_cost: int) -> String:
	if price.is_empty():
		return "road.details.free"
	return "road.details.price" if per_cost > 1 else "road.details.each"


func _tool_button(icon: StringName) -> RoadButton:
	var button := RoadButton.new(false)
	UiBuild.set_icon(button, UiIcons.interface(icon))
	button.set_selected(false)
	return button


func _button_for(road_id: StringName) -> RoadButton:
	if not road_buttons.has(road_id):
		var button := RoadButton.new(true)
		button.pressed.connect(func() -> void: _press_road(road_id))
		_roads.add_child(button)
		road_buttons[road_id] = button
	return road_buttons[road_id]


func _press_road(road_id: StringName) -> void:
	var button := road_buttons[road_id]
	if button.is_locked or button.is_selected:
		details_requested.emit(button, _details[road_id])
		return
	tool_chosen.emit(road_id)


func _refresh_road(simulation: VillageSimulation, type: Dictionary) -> void:
	var catalog := simulation.catalog
	var road_id: StringName = type["id"]
	var button := _button_for(road_id)
	var name := UiText.translate(type["name_key"])
	var speed := UiText.multiplier(type["speed_permille"])
	var required: Dictionary = type["required_building_levels"]
	button.is_locked = not type["is_unlocked"]
	var cost: Array[Dictionary] = []
	var cost_words: PackedStringArray = []
	var price: Dictionary = type["cost"]
	for resource_id: StringName in price:
		cost.append({"icon": UiIcons.resource(resource_id), "text": str(price[resource_id])})
		cost_words.append("%d %s" % [price[resource_id], UiText.resource_name(catalog, resource_id)])
	var per_cost: int = type["cells_per_cost"]
	if per_cost > 1:
		cost.append({"icon": null, "text": "/%d" % per_cost})
	if price.is_empty():
		cost.append({"icon": null, "text": UiText.translate("road.bar.free")})
	var entry := {
		"id": road_id,
		"icon": swatches.get(road_id, UiIcons.interface(&"roads")),
		"title": name,
		"hint": UiText.translate(_price_key(price, per_cost), {"speed": speed, "list": ", ".join(cost_words), "cells": per_cost}),
	}
	if button.is_locked:
		var needed: StringName = required.keys()[0]
		cost = [
			{"icon": UiIcons.interface(&"lock"), "text": ""},
			{"icon": UiContent.building_picture(catalog, catalog.get_building(needed), required[needed]), "text": str(required[needed])},
		]
		entry["hint"] = "%s\n%s" % [entry["hint"], UiText.translate("command.required", {"list": UiText.requirements(catalog, required)})]
		entry["route"] = UiContent.building_route(needed)
	_details[road_id] = entry
	button.show_road(swatches.get(road_id, UiIcons.interface(&"roads")), speed, cost)
	button.set_selected(road_id == tool_id and not is_moving)
