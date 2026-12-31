extends TestCase

const SIZE := Vector2i(12, 12)

var catalog: GameCatalog
var map: VillageMap


func before_each() -> void:
	catalog = MapFixtures.create_catalog()
	catalog.map.size = SIZE
	map = MapFixtures.create_map(catalog)


func after_each() -> void:
	map.get_parent().remove_child(map)
	map.free()


func _column(x: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in SIZE.y:
		cells.append(Vector2i(x, y))
	return cells


func _layer(layer_name: String) -> RiverLayer:
	return map.get_node("%" + layer_name)


func test_sea_cannot_be_built_on_but_the_beach_can() -> void:
	map.set_coast_cells(_column(0), _column(1))
	assert_true(map.is_cell_blocked(Vector2i(0, 4)), "sea")
	assert_false(map.is_cell_blocked(Vector2i(1, 4)), "beach")


func test_sea_and_sand_reach_past_the_map_edge_and_its_corners() -> void:
	map.set_coast_cells(_column(0), _column(1))
	for layer_name: String in ["Sea", "Beach"]:
		var shape := _layer(layer_name).shape
		var reaches_corner := false
		var corner := Vector2(-3.0, -3.0)
		for body in shape.bodies:
			reaches_corner = reaches_corner or Geometry2D.is_point_in_polygon(corner, body)
		assert_true(reaches_corner, layer_name)


func test_a_map_without_a_coast_draws_none() -> void:
	assert_true(_layer("Sea").shape.bodies.is_empty(), "no sea")
	assert_true(_layer("Beach").shape.bodies.is_empty(), "no sand")


func test_surf_is_not_drawn_along_the_outer_rim_of_the_sea() -> void:
	map.set_coast_cells(_column(0), _column(1))
	var surf := _layer("Surf")
	var rim := -float(map.surround_cells)
	for shore in surf.shape.shores:
		for run in RiverLayer.runs_within(shore, surf.bounds):
			for point in run:
				assert_true(point.x > rim + 0.5, "inside the rim: %s" % point)


func test_the_ground_has_a_backing_in_the_season_colour_under_the_tiles() -> void:
	var underlay: Polygon2D = map.get_node("Underlay")
	var ground: Node2D = map.get_node("Ground")
	assert_true(underlay.get_index() < ground.get_index(), "drawn under the tiles")
	assert_equal(underlay.polygon.size(), 4, "covers the ground")
	assert_equal(underlay.self_modulate, ground.self_modulate, "tinted with the season")
