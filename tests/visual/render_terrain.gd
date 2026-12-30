extends SceneTree

const SCENE: PackedScene = preload("res://src/presentation/village/village_scene.tscn")
const VILLAGER_SCENE: PackedScene = preload("res://src/presentation/villagers/villager_visual.tscn")
const CATALOG: GameCatalog = preload("res://data/catalog.tres")
const PATH_TEXTURE: Texture2D = preload("res://assets/world/path.svg")
const PATH_WINTER_TEXTURE: Texture2D = preload("res://assets/world/path_winter.svg")
const BUILDING_ART := "res://assets/buildings/%s/level_1.svg"
const MAP_SIZE := Vector2i(14, 14)
const CAMERA_CELL := Vector2(5.6, 5.6)
const WARM_UP_FRAMES := 6
const PATH_ROW := 7
const BUILDINGS: Array[Array] = [
	[&"house", Vector2i(3, 3), Vector2i(2, 2)],
	[&"farm", Vector2i(2, 8), Vector2i(3, 3)],
	[&"fishing_house", Vector2i(7, 8), Vector2i(2, 2)],
	[&"mine", Vector2i(6, 3), Vector2i(3, 3)],
]
const TREES: Array[Vector2i] = [
	Vector2i(1, 1), Vector2i(2, 2), Vector2i(1, 5), Vector2i(12, 3),
	Vector2i(12, 8), Vector2i(13, 10), Vector2i(1, 12), Vector2i(7, 12),
]
const VILLAGERS: Array[Vector2i] = [Vector2i(5, 7), Vector2i(5, 4), Vector2i(6, 9)]
const MOUNTAIN_ROWS: Array[Array] = [
	[4, 9], [4, 9], [4, 9], [3, 6],
]
const FAR_MOUNTAIN_ROWS: Array[Array] = [[11, 14], [11, 14], [12, 14]]
const RIVER_SPANS: Array[Vector2i] = [
	Vector2i(9, 2), Vector2i(9, 2), Vector2i(9, 2), Vector2i(9, 2), Vector2i(9, 2),
	Vector2i(9, 2), Vector2i(9, 3), Vector2i(10, 2), Vector2i(10, 2), Vector2i(9, 3),
	Vector2i(8, 3), Vector2i(8, 2), Vector2i(8, 2), Vector2i(8, 2),
]
const VIEWS: Array[Array] = [
	["large", Vector2i(1600, 1100), 1.25],
	["phone", Vector2i(1280, 720), 0.75],
	["far", Vector2i(1280, 720), 0.5],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var output := ""
	var season := 0
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
		elif argument.begins_with("--season="):
			season = int(argument.trim_prefix("--season="))
	if output.is_empty():
		push_error("Pass --output=<directory>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	for view in VIEWS:
		var image: Image = await _capture(view[1], view[2], CATALOG.seasons[season])
		image.save_png(output.path_join("terrain_%s_%s.png" % [CATALOG.seasons[season].id, view[0]]))
	quit()


func _water() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in RIVER_SPANS.size():
		for offset in RIVER_SPANS[y].y:
			cells.append(Vector2i(RIVER_SPANS[y].x + offset, y))
	return cells


func _mountain() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for rows: Array[Array] in [MOUNTAIN_ROWS, FAR_MOUNTAIN_ROWS]:
		for y in rows.size():
			for x in range(rows[y][0], rows[y][1]):
				cells.append(Vector2i(x, y))
	return cells


func _path() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(0, 9):
		cells.append(Vector2i(x, PATH_ROW))
	for y in range(5, PATH_ROW):
		cells.append(Vector2i(5, y))
	for y in range(PATH_ROW + 1, 12):
		cells.append(Vector2i(6, y))
	return cells


func _capture(size: Vector2i, zoom: float, season: SeasonDefinition) -> Image:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var map := _detached_map()
	var catalog := GameCatalog.new()
	catalog.balance = CATALOG.balance
	catalog.map = MapDefinition.new()
	catalog.map.size = MAP_SIZE
	catalog.map.water_cells = _water()
	var state := _sample_state(catalog)
	viewport.add_child(map)
	map.configure(catalog)
	map.set_mountain_cells(_mountain())
	map.sync(state)
	map.set_season(season, true)
	_add_path(map, season)
	for index in VILLAGERS.size():
		var villager := VILLAGER_SCENE.instantiate() as VillagerVisual
		villager.position = GridProjection.cell_centre(VILLAGERS[index])
		map.add_villager(index + 1, villager)
	var camera := Camera2D.new()
	camera.position = GridProjection.grid_to_screen(CAMERA_CELL)
	camera.zoom = Vector2(zoom, zoom)
	viewport.add_child(camera)
	camera.make_current()
	for frame in WARM_UP_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	await process_frame
	return image


func _detached_map() -> VillageMap:
	var scene := SCENE.instantiate()
	var map: VillageMap = scene.get_node("VillageMap")
	scene.remove_child(map)
	map.owner = null
	scene.free()
	return map


func _sample_state(catalog: GameCatalog) -> VillageState:
	var state := VillageState.new()
	var id := 1
	for entry in BUILDINGS:
		var definition := BuildingDefinition.new()
		definition.id = entry[0]
		definition.footprint = entry[2]
		var level := BuildingLevelDefinition.new()
		level.texture = load(BUILDING_ART % entry[0])
		definition.levels = [level]
		catalog.buildings.append(definition)
		var building := BuildingState.new()
		building.id = id
		building.definition_id = entry[0]
		building.cell = entry[1]
		building.level = 1
		state.buildings.append(building)
		id += 1
	for cell in TREES:
		var tree := TreeState.new()
		tree.id = id
		tree.cell = cell
		tree.growth_done = 100
		tree.growth_required = 100
		state.trees.append(tree)
		id += 1
	return state


func _add_path(map: VillageMap, season: SeasonDefinition) -> void:
	var cells := _path()
	var shape := RiverShape.new(RiverShape.extended(cells, MAP_SIZE, map.surround_cells))
	var snowy := season.requires_winter_clothes
	var dirt := RiverLayer.new()
	dirt.has_banks = false
	map.add_child(dirt)
	map.move_child(dirt, map.get_node("River").get_index())
	dirt.show_river(shape, PATH_WINTER_TEXTURE if snowy else PATH_TEXTURE)
	var fringe := RiverLayer.new()
	fringe.is_fringe = true
	map.add_child(fringe)
	map.move_child(fringe, dirt.get_index() + 1)
	fringe.show_river(shape, map.shore_fringe_texture)
	fringe.self_modulate = (map.get_node("Ground") as Node2D).self_modulate
