extends Node2D

const MAP_SCENE := preload("res://src/presentation/map/village_map.tscn")
const VISUAL_SCENE := preload("res://src/presentation/villagers/villager_visual.tscn")
const ART_SCALE := 0.5
const BUILDING_ART_OFFSET := Vector2(0.0, 8.0)
const TREE_ART_OFFSET := Vector2(0.0, 24.0)
const GROUND_MARGIN := 4
const GROUND_TINTS: Array[Color] = [Color("a8d58a"), Color("93c76a"), Color("d9b36a"), Color("e8f0fa")]
const STEP := 0.1
const SETTLE_FRAMES := 20
const FOCUS := Vector2(15.0, 14.0)
const PHONE_SIZE := Vector2i(1170, 540)
const SHEET_ANIMATIONS: Array[StringName] = [&"idle", &"walk", &"carry", &"work", &"sit", &"warm", &"chat", &"wave"]
const SHEET_TIMES: Array[float] = [0.0, 0.15, 0.45, 0.62, 0.0, 0.2, 0.55, 0.12]
const BUILDINGS: Array[Array] = [
	[&"farm", Vector2i(9, 8)],
	[&"lumber_hut", Vector2i(8, 14)],
	[&"textile_workshop", Vector2i(18, 16)],
	[&"builder_workshop", Vector2i(16, 18)],
	[&"house", Vector2i(16, 8)],
	[&"house", Vector2i(19, 10)],
	[&"house", Vector2i(9, 17)],
]

var _output := ""
var _catalog: GameCatalog
var _simulation: VillageSimulation
var _map: VillageMap
var _director := VillagerDirector.new()
var _camera := Camera2D.new()


func _ready() -> void:
	_output = _read_output()
	DirAccess.make_dir_recursive_absolute(_output)
	_catalog = (load("res://data/catalog.tres") as GameCatalog).duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
	_assign_building_art()
	for index in mini(GROUND_TINTS.size(), _catalog.seasons.size()):
		_catalog.seasons[index].ground_tint = GROUND_TINTS[index]
	_simulation = VillageSimulation.create_new(_catalog, 7)
	_build_village()
	_create_map()
	add_child(_camera)
	add_child(_director)
	_director.setup(_simulation, _map, 3)
	_director.set_process(false)
	_run.call_deferred()


func _run() -> void:
	_live(22.0)
	_look(Vector2(18.0, 14.0), 1.8)
	await _save("village_building.png")
	_live(23.0)
	_look(FOCUS, 1.0)
	await _save("village_lively.png")
	_live(9.0)
	await _save("village_lively_later.png")
	_look(FOCUS, 1.9)
	await _save("village_close.png")
	_look(Vector2(10.5, 11.5), 2.0)
	await _save("village_farm.png")
	_look(FOCUS, 0.75)
	await _save("village_wide.png", PHONE_SIZE)
	_simulation.state.season_index = 3
	_simulation.state.season_elapsed_ms = 0
	_simulation.state.cold_permille = 250
	for villager in _simulation.state.villagers:
		villager.has_winter_clothes = villager.id % 3 != 0
	_map.set_season(_simulation.get_season(), true)
	_live(20.0)
	_look(FOCUS, 1.4)
	await _save("village_winter.png")
	_director.teardown()
	_map.visible = false
	_build_pose_sheet(false)
	await _save("poses_front.png")
	_build_pose_sheet(true)
	await _save("poses_back.png")
	get_tree().quit()


func _read_output() -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			return argument.trim_prefix("--output=")
	return OS.get_temp_dir().path_join("emberkin_villagers")


func _assign_building_art() -> void:
	for definition in _catalog.buildings:
		for index in definition.levels.size():
			var path := "res://assets/buildings/%s/level_%d.svg" % [definition.id, index + 1]
			if not ResourceLoader.exists(path):
				path = "res://assets/buildings/%s/level_1.svg" % definition.id
			definition.levels[index].texture = _scaled(_image(path))


func _image(path: String) -> Image:
	var image := (load(path) as Texture2D).get_image()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _scaled(image: Image) -> ImageTexture:
	image.resize(roundi(image.get_width() * ART_SCALE), roundi(image.get_height() * ART_SCALE), Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)


func _tree(canopy: Color) -> ImageTexture:
	var trunk := _image("res://assets/world/tree_trunk.svg")
	var leaves := _image("res://assets/world/tree_canopy.svg")
	for y in leaves.get_height():
		for x in leaves.get_width():
			leaves.set_pixel(x, y, leaves.get_pixel(x, y) * canopy)
	trunk.blend_rect(leaves, Rect2i(Vector2i.ZERO, leaves.get_size()), Vector2i.ZERO)
	return _scaled(trunk)


func _build_village() -> void:
	for resource_id: StringName in [&"wood", &"grain", &"firewood", &"cloth", &"fiber"]:
		_simulation.state.amounts[resource_id] = _simulation.get_capacity(resource_id) * 3 / 4
	for entry: Array in BUILDINGS:
		var building := BuildingState.new()
		building.id = _simulation.state.next_building_id
		_simulation.state.next_building_id += 1
		building.definition_id = entry[0]
		building.cell = entry[1]
		building.level = 1
		_simulation.state.buildings.append(building)
	var context := SimulationContext.new(_catalog, _simulation.state)
	var population := PopulationSystem.new(context, ResourceLedger.new(context))
	for index in 9:
		population.add_villager()
	_simulation = VillageSimulation.restore(_catalog, _simulation.state)
	for entry: Array in [[&"farmer", 4], [&"lumberjack", 3], [&"tailor", 2], [&"builder", 3]]:
		_simulation.set_profession_count(entry[0], entry[1])
	var placed := _simulation.place_building(&"house", Vector2i(19, 13))
	if not placed.is_ok():
		push_error("Could not place the construction site")


func _create_map() -> void:
	_map = MAP_SCENE.instantiate()
	var ground := _image("res://assets/world/ground.svg")
	_map.ground_texture = _scaled(ground.get_region(Rect2i(Vector2i.ONE * GROUND_MARGIN, ground.get_size() - Vector2i.ONE * GROUND_MARGIN * 2)))
	_map.water_texture = _scaled(_image("res://assets/world/water.svg"))
	var tree := _tree(Color("5fa05a"))
	_map.mature_tree_texture = tree
	_map.young_tree_texture = _scaled(_image("res://assets/world/sapling.svg"))
	_map.sapling_texture = _scaled(_image("res://assets/world/stump.svg"))
	_map.building_art_offset = BUILDING_ART_OFFSET
	_map.tree_art_offset = TREE_ART_OFFSET
	add_child(_map)
	_map.configure(_catalog)
	_map.sync(_simulation.state)
	_map.set_season(_simulation.get_season(), true)


func _live(seconds: float) -> void:
	for index in roundi(seconds / STEP):
		_simulation.advance(roundi(STEP * 1000.0))
		_map.sync(_simulation.state)
		_director.update(STEP)


func _look(cell: Vector2, zoom_level: float) -> void:
	_camera.position = GridProjection.grid_to_screen(cell)
	_camera.zoom = Vector2.ONE * zoom_level


func _build_pose_sheet(is_back: bool) -> void:
	for child in get_children():
		if child is VillagerVisual or child is Polygon2D:
			child.queue_free()
	_camera.position = Vector2(640.0, 360.0)
	_camera.zoom = Vector2.ONE
	var appearance := load(VillagerDirector.DEFAULT_APPEARANCE) as VillagerAppearance
	var background := Polygon2D.new()
	background.polygon = PackedVector2Array([Vector2.ZERO, Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)])
	background.color = Color("a8d58a")
	add_child(background)
	var outfits: Array[StringName] = [&"everyday", &"farmer", &"lumberjack", &"builder"]
	var tools: Array[StringName] = [&"", &"hoe", &"axe", &"hammer"]
	for row in outfits.size():
		for column in SHEET_ANIMATIONS.size():
			var visual: VillagerVisual = VISUAL_SCENE.instantiate()
			add_child(visual)
			visual.position = Vector2(90.0 + column * 155.0, 165.0 + row * 175.0)
			visual.scale = Vector2.ONE * 1.5
			var look: Dictionary[StringName, int] = {&"skin": row, &"hair": row, &"hair_color": row}
			visual.set_appearance(appearance.skin_of(look), appearance.hair_style_of(look), appearance.hair_color_of(look))
			visual.set_outfit(outfits[row])
			visual.set_winter_layer(row == 3 and column % 2 == 0)
			visual.set_facing(VillagerVisual.Facing.BACK if is_back else VillagerVisual.Facing.FRONT, column % 8 == 7)
			if SHEET_ANIMATIONS[column] == &"work":
				visual.set_tool(tools[row])
			if SHEET_ANIMATIONS[column] == &"carry":
				visual.set_carried(load("res://assets/icons/%s.svg" % ["wood", "food", "firewood", "cloth"][row]))
			visual.pose(SHEET_ANIMATIONS[column], SHEET_TIMES[column])


func _save(file_name: String, size: Vector2i = Vector2i.ZERO) -> void:
	for frame in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if size != Vector2i.ZERO:
		image.resize(size.x, size.x * image.get_height() / image.get_width(), Image.INTERPOLATE_LANCZOS)
	var error := image.save_png(_output.path_join(file_name))
	print("saved %s (%s), draw calls %d, fps %d" % [
		_output.path_join(file_name), error_string(error),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		Engine.get_frames_per_second(),
	])
