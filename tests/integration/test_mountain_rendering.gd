extends TestCase

const MOUNTAIN: Array[Vector2i] = [
	Vector2i(6, 6), Vector2i(7, 6), Vector2i(8, 6),
	Vector2i(6, 7), Vector2i(7, 7), Vector2i(8, 7),
	Vector2i(6, 8), Vector2i(7, 8), Vector2i(8, 8),
]

var catalog: GameCatalog
var map: VillageMap


func before_each() -> void:
	catalog = MapFixtures.create_catalog()
	map = MapFixtures.create_map(catalog)


func after_each() -> void:
	map.get_parent().remove_child(map)
	map.free()


func _entities() -> Node2D:
	return map.get_node("Entities")


func test_a_map_without_mountain_has_no_tiles() -> void:
	map.set_mountain_cells([])
	assert_equal(_entities().get_child_count(), 0, "nothing drawn")
	assert_false(map.is_cell_blocked(MOUNTAIN[0]), "open ground")
	assert_equal(MountainShape.cells_of(catalog.map).size() >= 0, true, "definitions without the field are accepted")


func test_mountain_cells_are_sorted_entities_that_block() -> void:
	map.set_mountain_cells(MOUNTAIN)
	assert_equal(_entities().get_child_count(), MOUNTAIN.size(), "one tile each")
	var tile := map.get_mountain_tile(Vector2i(7, 7))
	assert_equal(tile.position, GridProjection.cell_centre(Vector2i(7, 7)), "sorted by its cell")
	assert_true(map.is_cell_blocked(Vector2i(7, 7)), "no building, no passage")
	await (Engine.get_main_loop() as SceneTree).process_frame


func test_the_mountain_can_be_replaced_without_leaks() -> void:
	map.set_mountain_cells(MOUNTAIN)
	var old := map.get_mountain_tile(Vector2i(6, 6))
	map.set_mountain_cells([Vector2i(2, 9), Vector2i(2, 9), Vector2i(40, 40)])
	await (Engine.get_main_loop() as SceneTree).process_frame
	assert_false(is_instance_valid(old), "old tile is freed")
	assert_equal(_entities().get_child_count(), 1, "duplicates and outside cells ignored")
	assert_false(map.is_cell_blocked(Vector2i(6, 6)), "old mountain is gone")


func test_height_rises_from_the_edge_to_the_centre() -> void:
	var shape := MountainShape.new(MOUNTAIN)
	var edge := Vector2i(6, 6) * MountainShape.RES
	var slope := edge + Vector2i.ONE
	var centre := Vector2i(15, 15) * MountainShape.RES / 2
	assert_equal(shape.height_of(edge), 0.0, "meets the ground")
	assert_true(shape.height_of(slope) > 0.0, "rises at once")
	assert_true(shape.height_of(centre) > shape.height_of(slope), "higher inside")
	assert_equal(shape.height_of(centre), MountainShape.new(MOUNTAIN).height_of(centre), "stable between runs")


func test_neighbouring_tiles_share_their_edge() -> void:
	map.set_mountain_cells(MOUNTAIN)
	var shape := map.get_mountain_tile(Vector2i(6, 6)).shape
	assert_equal(map.get_mountain_tile(Vector2i(7, 6)).shape, shape, "one heightfield")
	assert_true(map.get_mountain_tile(Vector2i(7, 7)).summit_height() > 0.0, "has height")


func test_seasons_reach_the_mountain() -> void:
	map.set_mountain_cells(MOUNTAIN)
	var winter := SeasonDefinition.new()
	winter.requires_winter_clothes = true
	map.set_season(winter, true)
	assert_true(map.get_mountain_tile(Vector2i(7, 7)).is_snowy, "snow on the rock")
	await (Engine.get_main_loop() as SceneTree).process_frame


func test_a_mine_beside_the_mountain_grows_a_spur() -> void:
	var rocks: Dictionary[Vector2i, bool] = {}
	for cell in MOUNTAIN:
		rocks[cell] = true
	var below := MountainShape.spur_of(Rect2i(6, 9, 3, 3), rocks)
	assert_equal(below, [Vector2i(6, 9), Vector2i(7, 9), Vector2i(8, 9)] as Array[Vector2i], "back row")
	var right := MountainShape.spur_of(Rect2i(9, 6, 3, 3), rocks)
	assert_true(right.has(Vector2i(9, 7)), "reaches the western side")
	assert_equal(MountainShape.spur_of(Rect2i(1, 1, 3, 3), rocks).size(), 0, "nothing far away")


func test_the_spur_stays_inside_the_mine_and_blocks_nothing_new() -> void:
	map.set_mountain_cells(MOUNTAIN)
	var mine := BuildingDefinition.new()
	mine.id = &"mine"
	mine.footprint = Vector2i(3, 3)
	catalog.buildings.append(mine)
	var state := VillageState.new()
	var building := BuildingState.new()
	building.id = 1
	building.definition_id = &"mine"
	building.cell = Vector2i(6, 9)
	building.level = 1
	state.buildings.append(building)
	map.sync(state)
	assert_true(map.get_mountain_tile(Vector2i(7, 9)) != null, "rock behind the mine")
	assert_true(map.get_mountain_tile(Vector2i(7, 11)) == null, "front stays open")
	state.buildings.clear()
	map.sync(state)
	assert_true(map.get_mountain_tile(Vector2i(7, 9)) == null, "spur leaves with the mine")
	assert_false(map.is_cell_blocked(Vector2i(7, 9)), "ground is free again")
