extends TestCase


func _shape(cells: Array[Vector2i]) -> RiverShape:
	var water: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		water[cell] = true
	return RiverShape.new(water)


func _covers(shape: RiverShape, grid: Vector2) -> bool:
	return shape.bodies.any(
		func(body: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(grid, body)
	)


func _column(length: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in length:
		cells.append(Vector2i(3, y))
	return cells


func test_no_water_has_no_bodies_or_shores() -> void:
	var shape := _shape([])
	assert_equal(shape.bodies.size(), 0, "bodies")
	assert_equal(shape.shores.size(), 0, "shores")


func test_a_lone_cell_is_one_closed_shore_around_its_centre() -> void:
	var shape := _shape([Vector2i(5, 5)])
	assert_equal(shape.shores.size(), 1, "one loop")
	var shore := shape.shores[0]
	assert_true(shore[0].is_equal_approx(shore[shore.size() - 1]), "closed")
	assert_true(_covers(shape, Vector2(5.6, 5.6)), "water in the cell")
	assert_false(_covers(shape, Vector2(6.6, 5.6)), "dry neighbour")


func test_a_straight_river_has_two_open_banks() -> void:
	var shape := _shape(_column(6))
	assert_equal(shape.shores.size(), 1, "one outline wraps both sides")
	for y in 6:
		assert_true(_covers(shape, Vector2(3.55, y + 0.55)), "row %d is water" % y)
		assert_false(_covers(shape, Vector2(2.3, y + 0.55)), "west bank is land")
		assert_false(_covers(shape, Vector2(4.7, y + 0.55)), "east bank is land")


func test_a_diagonal_course_stays_connected() -> void:
	var shape := _shape([Vector2i(2, 2), Vector2i(3, 3)])
	assert_equal(shape.shores.size(), 1, "one body of water")
	assert_true(_covers(shape, Vector2(3.02, 2.98)), "the cells meet")


func test_shores_keep_water_on_one_side() -> void:
	var shape := _shape([Vector2i(5, 5)])
	var shore := shape.shores[0]
	var from := GridProjection.grid_to_screen(shore[0])
	var to := GridProjection.grid_to_screen(shore[1])
	var middle := (from + to) / 2.0
	var centre := GridProjection.cell_centre(Vector2i(5, 5))
	assert_true(RiverLayer.water_side(from, to).dot(centre - middle) > 0.0, "normal points into the water")


func test_the_same_water_always_gives_the_same_course() -> void:
	assert_equal(_shape(_column(4)).shores, _shape(_column(4)).shores, "stable")


func test_water_on_the_border_runs_past_the_map() -> void:
	var water := RiverShape.extended([Vector2i(0, 4), Vector2i(5, 5), Vector2i(40, 1)], Vector2i(12, 12), 3)
	assert_true(water.has(Vector2i(-3, 4)), "continues outwards")
	assert_false(water.has(Vector2i(2, 5)), "inner water does not spread")
	assert_false(water.has(Vector2i(40, 1)), "outside cells are ignored")
