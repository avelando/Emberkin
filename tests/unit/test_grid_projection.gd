extends TestCase


func test_documented_conversion() -> void:
	assert_equal(GridProjection.cell_to_screen(Vector2i(0, 0)), Vector2.ZERO, "origin")
	assert_equal(GridProjection.cell_to_screen(Vector2i(1, 0)), Vector2(64, 32), "x goes southeast")
	assert_equal(GridProjection.cell_to_screen(Vector2i(0, 1)), Vector2(-64, 32), "y goes southwest")
	assert_equal(GridProjection.cell_to_screen(Vector2i(5, 3)), Vector2(128, 256), "general cell")


func test_cell_centres_round_trip_including_negative_cells() -> void:
	var mismatches: Array[Vector2i] = []
	for x in range(-30, 31):
		for y in range(-30, 31):
			var cell := Vector2i(x, y)
			if GridProjection.screen_to_cell(GridProjection.cell_centre(cell)) != cell:
				mismatches.append(cell)
	assert_equal(mismatches, [] as Array[Vector2i], "every centre maps back")


func test_tile_owns_its_northern_borders_only() -> void:
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(-3, 7), Vector2i(-5, -5), Vector2i(20, 27)]:
		var north := GridProjection.cell_to_screen(cell)
		assert_equal(GridProjection.screen_to_cell(north), cell, "north corner")
		assert_equal(GridProjection.screen_to_cell(north + Vector2(32, 16)), cell, "north east edge")
		assert_equal(GridProjection.screen_to_cell(north + Vector2(-32, 16)), cell, "north west edge")
		assert_equal(
			GridProjection.screen_to_cell(north + Vector2(32, 48)),
			cell + Vector2i(1, 0),
			"south east edge belongs to the next cell"
		)
		assert_equal(
			GridProjection.screen_to_cell(north + Vector2(-32, 48)),
			cell + Vector2i(0, 1),
			"south west edge belongs to the next cell"
		)
		assert_equal(
			GridProjection.screen_to_cell(north + Vector2(0, -1)),
			cell - Vector2i.ONE,
			"just above the north corner"
		)


func test_footprint_helpers() -> void:
	var cell := Vector2i(2, 4)
	var footprint := Vector2i(3, 3)
	var polygon := GridProjection.footprint_polygon(cell, footprint)
	var south := GridProjection.footprint_south_corner(cell, footprint)
	assert_equal(south, GridProjection.cell_to_screen(Vector2i(5, 7)), "south corner")
	assert_equal(polygon[2], south, "polygon south corner")
	assert_equal(
		GridProjection.footprint_centre(cell, footprint),
		(polygon[0] + polygon[2]) / 2.0,
		"centre"
	)
	assert_equal(polygon[1], GridProjection.cell_to_screen(Vector2i(5, 4)), "east corner")
	assert_equal(polygon[3], GridProjection.cell_to_screen(Vector2i(2, 7)), "west corner")
