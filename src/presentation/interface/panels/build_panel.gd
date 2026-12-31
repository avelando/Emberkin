class_name BuildPanel
extends SidePanel

signal placement_requested(definition_id: StringName)
signal roads_requested

var tabs: TabStrip
var detail: BuildDetail
var cards: Dictionary[StringName, BuildCard] = {}
var category: StringName = UiContent.HOUSING
var selected_id: StringName = &""
var _grid: GridContainer


func _init() -> void:
	super()
	tabs = TabStrip.new()
	tabs.selected.connect(show_category)
	header.add_child(tabs)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_grid.add_theme_constant_override(&"h_separation", UiMetrics.GAP)
	_grid.add_theme_constant_override(&"v_separation", UiMetrics.GAP)
	body.add_child(_grid)
	back_button.pressed.connect(show_category_list)
	detail = BuildDetail.new()
	detail.visible = false
	footer.add_child(detail.footer)
	detail.build_requested.connect(func(id: StringName) -> void: placement_requested.emit(id))
	body.add_child(detail)


func show_category(id: StringName) -> void:
	if id == UiContent.ROADS:
		roads_requested.emit()
		return
	category = id
	selected_id = &""
	scroll_to_top()
	refresh()


func show_category_list() -> void:
	show_category(category)


func show_detail(definition_id: StringName) -> void:
	selected_id = definition_id
	if can_refresh():
		category = UiContent.build_category(session.catalog, session.catalog.get_building(definition_id))
	scroll_to_top()
	refresh()


func refresh() -> void:
	super()
	if not can_refresh():
		return
	set_title(UiText.translate("build.title"))
	var simulation := session.simulation
	_refresh_tabs(simulation.catalog)
	var is_listing := selected_id == &""
	_grid.visible = is_listing
	detail.visible = not is_listing
	header.visible = is_listing
	footer.visible = not is_listing
	back_button.visible = not is_listing
	if not is_listing:
		var chosen := simulation.catalog.get_building(selected_id)
		set_title(UiText.translate(chosen.name_key))
		detail.refresh(simulation, chosen)
		return
	for definition in simulation.catalog.buildings:
		if not definition.is_buildable:
			continue
		var card := _card_for(definition.id)
		var is_listed := UiContent.build_category(simulation.catalog, definition) == category
		if is_listed:
			card.refresh(simulation, definition)
			is_listed = definition.is_demolishable or card.availability != BuildCard.Availability.BUILT
		card.visible = is_listed


func get_listed_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id in cards:
		if cards[id].visible:
			ids.append(id)
	return ids


func _refresh_tabs(catalog: GameCatalog) -> void:
	var used := {}
	for definition in catalog.buildings:
		if definition.is_buildable and (definition.is_demolishable or definition.id == UiContent.CAMPFIRE):
			used[UiContent.build_category(catalog, definition)] = true
	var entries: Array[Dictionary] = []
	for id in UiContent.CATEGORIES:
		var is_offered := used.has(id) or (id == UiContent.ROADS and session.simulation.has_method(UiContent.ROAD_COMMAND))
		entries.append({"id": id, "icon": UiContent.category_icon(id), "title": UiText.translate("category." + String(id)), "is_visible": is_offered})
	tabs.show_tabs(entries)
	if not tabs.is_shown(category):
		category = UiContent.HOUSING
	tabs.select(category)
	set_title(UiText.translate("category." + String(category)))


func _card_for(definition_id: StringName) -> BuildCard:
	if not cards.has(definition_id):
		var card := BuildCard.new()
		card.pressed.connect(func() -> void: show_detail(definition_id))
		_grid.add_child(card)
		cards[definition_id] = card
	return cards[definition_id]
