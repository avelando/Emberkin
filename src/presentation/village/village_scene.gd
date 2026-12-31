class_name VillageScene
extends Node2D

const SYNC_INTERVAL_SECONDS := 0.5
const FOCUS_HEIGHT_SHARE := 0.6
const BUILDING_WIDTH_SHARE := 0.9

var session: VillageSession
var interface: ManagementInterface
var director: VillagerDirector
var _elapsed_since_sync := 0.0
var _shown_roads: Dictionary[Vector2i, StringName] = {}
var _season_id: StringName = &""
var reach_overlay := ReachOverlay.new()
var _road_tool: StringName = &""
var _reach_key: Array = []
var _home_zoom := 1.0
var _uncovered_building := -1

@onready var map: VillageMap = %VillageMap
@onready var camera: VillageCamera = %VillageCamera
@onready var interaction: VillageInteraction = %VillageInteraction


func _ready() -> void:
	if session == null:
		session = get_node("/root/GameSession") as VillageSession
	map.add_ground_overlay(reach_overlay)
	_home_zoom = camera.zoom.x
	session.village_opened.connect(_on_village_opened)
	session.command_finished.connect(_on_command_finished)
	session.absence_applied.connect(_on_absence_applied)
	if interface == null:
		interface = ManagementInterface.new()
	interface.session = session
	for style in map.road_styles:
		interface.road_swatches[style.id] = style.surface
	_connect_interface()
	add_child(interface)
	if session.simulation != null and map.catalog == null:
		_on_village_opened(session.simulation)


func _process(delta: float) -> void:
	_elapsed_since_sync += delta
	if _elapsed_since_sync >= SYNC_INTERVAL_SECONDS:
		synchronize()


func synchronize() -> void:
	_elapsed_since_sync = 0.0
	if session.simulation == null or map.catalog == null:
		return
	map.sync(session.simulation.state)
	map.show_spots(session.simulation.get_gathering_spots())
	_show_roads()
	interaction.refresh_placement()
	update_reach()
	var season := session.simulation.get_season()
	if season.id != _season_id:
		map.set_season(season, _season_id == &"")
		_season_id = season.id


func show_view(view: StringName) -> void:
	if session.simulation == null or map.catalog == null:
		return
	var is_island := view == Hud.ISLAND
	var wanted := camera.minimum_zoom if is_island else _home_zoom
	camera.zoom_at(camera.get_viewport_rect().size / 2.0, wanted / camera.zoom.x)
	var catalog_map := session.catalog.map
	camera.focus_on(catalog_map.size / 2 if is_island else catalog_map.campfire_cell)


func uncover_building(building_id: int) -> void:
	var building := session.simulation.state.find_building(building_id)
	if building == null:
		return
	var footprint := session.catalog.get_building(building.definition_id).footprint
	var view := camera.get_viewport_rect().size
	var free_width := interface.get_free_width()
	var half_width := float(footprint.x + footprint.y) * GridProjection.HALF_TILE.x / 2.0
	var fitting := free_width * BUILDING_WIDTH_SHARE / (half_width * 2.0)
	if camera.zoom.x > fitting:
		camera.zoom_at(view / 2.0, fitting / camera.zoom.x)
	var centre := camera.world_to_screen(GridProjection.grid_to_screen(Vector2(building.cell) + Vector2(footprint) / 2.0))
	if centre.x + half_width * camera.zoom.x <= free_width and centre.x - half_width * camera.zoom.x >= 0.0:
		return
	camera.velocity = Vector2.ZERO
	camera.pan_by_screen(Vector2(free_width / 2.0, view.y * FOCUS_HEIGHT_SHARE) - centre)


func _on_view_changed() -> void:
	update_reach()
	var shown := interface.building_panel.building_id if interface.get_open_panel() == ManagementInterface.BUILDING else -1
	if shown != _uncovered_building:
		_uncovered_building = shown
		if shown >= 0:
			uncover_building(shown)


func update_reach() -> void:
	if session.simulation == null or map.catalog == null or interface == null or not interface.is_node_ready():
		return
	var subject := _reach_subject()
	var key: Array = subject.duplicate()
	if not key.is_empty():
		var state := session.simulation.state
		key.append_array([_shown_roads.hash(), state.buildings.size(), state.villagers.size()])
	if key == _reach_key:
		return
	_reach_key = key
	var report := {} if subject.is_empty() else session.simulation.get_reach_preview(subject[0], subject[1])
	var houses: Array[Rect2i] = []
	for household_id: int in report.get("household_ids", []):
		var house := session.simulation.state.find_building(household_id)
		houses.append(Rect2i(house.cell, session.catalog.get_building(house.definition_id).footprint))
	var cells: Array[Vector2i] = []
	cells.assign(report.get("cells", []))
	reach_overlay.show_reach(cells, houses)
	interface.show_reach(report.get("people", -1))


func _reach_subject() -> Array:
	var definition_id: StringName = &""
	var cell := Vector2i.ZERO
	if interaction.is_placing():
		definition_id = interface.get_placement_definition()
		cell = interaction.get_placement_cell()
	elif interface.get_open_panel() == ManagementInterface.BUILDING:
		var building := session.simulation.state.find_building(interface.building_panel.building_id)
		if building != null:
			definition_id = building.definition_id
			cell = building.cell
	var definition := session.catalog.get_building(definition_id) if definition_id != &"" else null
	if definition == null or definition.service_id == &"":
		return []
	return [definition_id, cell]


func _connect_interface() -> void:
	interface.view_changed.connect(_on_view_changed)
	interface.view_requested.connect(show_view)
	interface.placement_requested.connect(_on_placement_requested)
	interface.placement_accepted.connect(_on_placement_accepted)
	interface.placement_cancelled.connect(interaction.cancel_placement)
	interface.building_focus_requested.connect(_on_building_focus_requested)
	interface.road_tool_changed.connect(_on_road_tool_changed)
	interaction.road_previewed.connect(interface.show_road_plan)
	interaction.road_released.connect(interface.apply_road)
	interaction.placement_changed.connect(_on_placement_changed)
	interaction.placement_confirmed.connect(_on_placement_confirmed)
	interaction.placement_cancelled.connect(interface.cancel_placement)
	interaction.building_selected.connect(interface.open_building)
	interaction.villager_selected.connect(_on_villager_selected)
	interaction.ground_tapped.connect(_on_ground_tapped)


func _on_village_opened(simulation: VillageSimulation) -> void:
	var is_first := map.catalog == null
	_season_id = &""
	map.configure(simulation.catalog)
	_shown_roads = {}
	map.set_roads({})
	if is_first:
		interaction.setup(map, camera)
	synchronize()
	if director == null:
		director = VillagerDirector.new()
		add_child(director)
	director.setup(simulation, map)
	camera.focus_on(simulation.catalog.map.campfire_cell)


func _show_roads() -> void:
	var cells: Dictionary[Vector2i, StringName] = {}
	for road in session.simulation.state.roads:
		cells[road.cell] = road.road_id
	if cells != _shown_roads:
		_shown_roads = cells
		map.set_roads(cells)


func _on_command_finished(_command: StringName, _result: CommandResult) -> void:
	synchronize()


func _on_absence_applied(_summary: OfflineSummary, _window: OfflineWindow) -> void:
	synchronize()


func _on_placement_requested(definition_id: StringName) -> void:
	if not interaction.begin_placement(definition_id, session.simulation.check_placement):
		interface.cancel_placement()


func _on_placement_accepted() -> void:
	interaction.confirm_placement()


func _on_placement_changed(_cell: Vector2i, result: CommandResult) -> void:
	interface.show_placement_result(result)
	update_reach()


func _on_placement_confirmed(_definition_id: StringName, cell: Vector2i) -> void:
	if not interface.confirm_placement(cell).is_ok():
		interface.cancel_placement()


func _on_road_tool_changed(tool_id: StringName, is_moving: bool) -> void:
	if tool_id == &"":
		_road_tool = &""
		interaction.end_road()
		return
	var planner := func(stroke: Array[Vector2i]) -> RoadPlan:
		return RoadPlan.make(session.simulation, tool_id, stroke)
	if not interaction.is_drawing_road() or _road_tool != tool_id:
		_road_tool = tool_id
		interaction.begin_road(planner)
	interaction.set_road_moving(is_moving)


func _on_building_focus_requested(building_id: int) -> void:
	var building := session.simulation.state.find_building(building_id)
	if building != null:
		camera.focus_on(building.cell)
		uncover_building(building_id)


func _on_villager_selected(villager_id: int) -> void:
	director.greet(villager_id)
	interface.open_panel(Hud.VILLAGERS)


func _on_ground_tapped(cell: Vector2i) -> void:
	interface.close_panels()
	for spot in session.simulation.get_gathering_spots():
		if spot["cell"] == cell:
			interface.show_collection(session.collect_spot(spot["id"]))
			return
