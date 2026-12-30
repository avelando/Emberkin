extends Node2D

const SETTLE_FRAMES := 8
const VILLAGER_SIZE := Vector2(36.0, 72.0)
const FOCUS := Vector2i(9, 9)
const VALID_GHOST_POINT := Vector2(12.5, 11.5)
const INVALID_GHOST_POINT := Vector2(7.0, 10.0)

var _catalog := MapFixtures.create_catalog()
var _map: VillageMap
var _camera := VillageCamera.new()
var _interaction := VillageInteraction.new()
var _tree_art: Texture2D


func _ready() -> void:
	_catalog.map.water_cells = _block(Vector2i(1, 8), Vector2i(3, 5))
	_assign_art()
	var scene: PackedScene = load("res://src/presentation/map/village_map.tscn")
	_map = scene.instantiate()
	_map.mature_tree_texture = _tree_art
	add_child(_map)
	_map.configure(_catalog)
	_map.sync(_create_state())
	_map.set_season(_create_season())
	_add_villagers()
	add_child(_camera)
	add_child(_interaction)
	_interaction.setup(_map, _camera)
	_camera.focus_on(FOCUS)
	_interaction.begin_placement(&"house", _validate)
	_capture.call_deferred()


func _capture() -> void:
	var base_path := _output_path().get_basename()
	_tap_grid(VALID_GHOST_POINT)
	var first := await _save(base_path + "_valid.png")
	_tap_grid(INVALID_GHOST_POINT)
	var second := await _save(base_path + "_invalid.png")
	get_tree().quit(0 if first == OK and second == OK else 1)


func _tap_grid(grid_position: Vector2) -> void:
	_camera.tapped.emit(GridProjection.grid_to_screen(grid_position))


func _save(path: String) -> Error:
	for frame in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var error := get_viewport().get_texture().get_image().save_png(path)
	print("saved %s (%s)" % [path, error_string(error)])
	return error


func _output_path() -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			return argument.trim_prefix("--output=")
	return OS.get_temp_dir().path_join("emberkin_map_check.png")


func _block(from: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in size.x:
		for y in size.y:
			cells.append(from + Vector2i(x, y))
	return cells


func _assign_art() -> void:
	var farm := _catalog.get_building(&"farm")
	farm.levels[0].texture = _box_texture(Vector2i(3, 3), 90, Color("d9654f"))
	var house := _catalog.get_building(&"house")
	house.levels[0].texture = _box_texture(Vector2i(2, 2), 80, Color("c98b5b"))
	_tree_art = _tree_texture()


func _box_texture(footprint: Vector2i, wall: int, roof: Color) -> ImageTexture:
	var width := footprint.x * 128
	var height := footprint.y * 64 + wall
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var half := width / 2.0
	for x in width:
		var edge := half / 2.0 - absf(x - half) / 2.0
		var bottom := height - half / 2.0 + edge
		var eave := bottom - wall
		var top := half / 2.0 - edge
		for y in range(int(top), int(bottom)):
			var color := roof
			if y >= eave:
				color = Color("e9d5b5") if x < half else Color("b9afa8")
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


func _tree_texture() -> ImageTexture:
	var image := Image.create_empty(80, 112, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		var half_width := y * image.get_width() / (2.0 * image.get_height())
		for x in image.get_width():
			if absf(x - image.get_width() / 2.0) <= half_width:
				image.set_pixel(x, y, Color("5fa05a") if y < 92 else Color("7a4a33"))
	return ImageTexture.create_from_image(image)


func _create_state() -> VillageState:
	var state := VillageState.new()
	var site := MapFixtures.building(3, &"farm", Vector2i(10, 4), 0)
	site.construction = MapFixtures.construction(2, 1)
	var upgrade := MapFixtures.building(4, &"house", Vector2i(4, 11))
	upgrade.construction = MapFixtures.construction(3, 2)
	state.buildings = [
		MapFixtures.building(1, &"farm", Vector2i(6, 6)),
		MapFixtures.building(2, &"house", Vector2i(9, 7)),
		site,
		upgrade,
	]
	var cells: Array[Vector2i] = [
		Vector2i(5, 6), Vector2i(5, 7), Vector2i(9, 6), Vector2i(6, 5), Vector2i(7, 9),
		Vector2i(8, 9), Vector2i(12, 8), Vector2i(3, 4), Vector2i(4, 4),
	]
	for index in cells.size():
		state.trees.append(MapFixtures.tree(index + 1, cells[index], [100, 100, 20, 70][index % 4]))
	return state


func _create_season() -> SeasonDefinition:
	var season := SeasonDefinition.new()
	season.ground_tint = Color("a8d58a")
	return season


func _add_villagers() -> void:
	var cells: Array[Vector2i] = [
		Vector2i(5, 8), Vector2i(8, 5), Vector2i(9, 9), Vector2i(7, 10), Vector2i(10, 6),
	]
	for index in cells.size():
		var villager := Polygon2D.new()
		villager.polygon = PackedVector2Array([
			Vector2(-VILLAGER_SIZE.x / 2.0, -VILLAGER_SIZE.y),
			Vector2(VILLAGER_SIZE.x / 2.0, -VILLAGER_SIZE.y),
			Vector2(VILLAGER_SIZE.x / 2.0, 0.0),
			Vector2(-VILLAGER_SIZE.x / 2.0, 0.0),
		])
		villager.color = Color("3d3a5c")
		villager.position = GridProjection.cell_centre(cells[index])
		_map.add_villager(index + 1, villager)


func _validate(definition_id: StringName, cell: Vector2i) -> CommandResult:
	var footprint := _catalog.get_building(definition_id).footprint
	for x in footprint.x:
		for y in footprint.y:
			if _map.is_cell_blocked(cell + Vector2i(x, y)):
				return CommandResult.failure(CommandResult.Code.BLOCKED_TERRAIN)
	return CommandResult.success()
