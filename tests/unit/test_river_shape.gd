extends TestCase

const CELL := Vector2i(5, 5)


func _pieces(water: Array[Vector2i]) -> Array:
	var is_water := func(cell: Vector2i) -> bool: return water.has(cell)
	return Array(RiverShape.pieces(CELL, is_water))


func _around(offsets: Array[Vector2i]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [CELL]
	for offset in offsets:
		cells.append(CELL + offset)
	return cells


func _everywhere_but(land: Array[Vector2i]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(-1, 2):
		for y in range(-1, 2):
			if not land.has(Vector2i(x, y)):
				cells.append(CELL + Vector2i(x, y))
	return cells


func test_open_water_has_no_banks() -> void:
	assert_equal(_pieces(_everywhere_but([])), [], "surrounded by water")


func test_a_lone_cell_has_four_edges_and_four_outer_corners() -> void:
	assert_equal(_pieces(_around([])), [0, 1, 2, 3, 4, 5, 6, 7], "pond of one cell")


func test_a_straight_river_only_banks_its_sides() -> void:
	var water := _everywhere_but([
		Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1),
		Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	])
	assert_equal(_pieces(water), [1, 3], "east and west banks")


func test_land_on_a_diagonal_only_adds_an_inner_corner() -> void:
	var expected := {
		Vector2i(-1, -1): 8, Vector2i(1, -1): 9, Vector2i(1, 1): 10, Vector2i(-1, 1): 11,
	}
	for offset: Vector2i in expected:
		var land: Array[Vector2i] = [offset]
		assert_equal(_pieces(_everywhere_but(land)), [expected[offset]], "diagonal %s" % offset)


func test_a_bend_draws_edges_then_inner_and_outer_corners() -> void:
	var water := _around([Vector2i.RIGHT, Vector2i.DOWN])
	assert_equal(_pieces(water), [0, 3, 10, 4], "banks, the diagonal nub and the rounded corner")


func test_every_piece_fits_the_atlas() -> void:
	assert_true(RiverShape.PIECE_COUNT <= BankLayer.ATLAS_COLUMNS * BankLayer.GRASS_FIRST_ROW, "one row block")
