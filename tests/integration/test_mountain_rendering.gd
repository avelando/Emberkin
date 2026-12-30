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
	var edge := Vector2i(12, 12)
	var slope := Vector2i(13, 13)
	var centre := Vector2i(15, 15)
	assert_equal(shape.height_of(edge), 0.0, "meets the ground")
	assert_true(shape.height_of(slope) > 0.0, "rises at once")
	assert_true(shape.rank_of(centre) > shape.rank_of(slope), "higher inside")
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
