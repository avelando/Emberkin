extends TestCase

const RECT := Rect2i(4, 4, 2, 2)


func _water(cells: Array[Vector2i]) -> Dictionary[Vector2i, bool]:
	var water: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		water[cell] = true
	return water


func test_no_water_means_no_jetty() -> void:
	assert_equal(Waterfront.side_of(RECT, _water([Vector2i(9, 9)])), Waterfront.NONE, "dry")


func test_each_side_is_recognised() -> void:
	var expected := {
		Vector2i(4, 6): Waterfront.Side.SOUTH,
		Vector2i(6, 4): Waterfront.Side.EAST,
		Vector2i(4, 3): Waterfront.Side.NORTH,
		Vector2i(3, 4): Waterfront.Side.WEST,
	}
	for cell: Vector2i in expected:
		assert_equal(Waterfront.side_of(RECT, _water([cell])), expected[cell], "water at %s" % cell)


func test_the_side_with_most_water_wins() -> void:
	var water := _water([Vector2i(4, 6), Vector2i(6, 4), Vector2i(6, 5)])
	assert_equal(Waterfront.side_of(RECT, water), Waterfront.Side.EAST, "two cells beat one")


func test_mirrored_sides_swap_left_and_right() -> void:
	var front := Waterfront.rect_of(Waterfront.Side.SOUTH)
	var mirrored := Waterfront.rect_of(Waterfront.Side.EAST)
	assert_equal(mirrored.position.x, -front.end.x, "reflected")
	assert_true(Waterfront.is_behind(Waterfront.Side.NORTH), "back jetty under the house")
	assert_false(Waterfront.is_behind(Waterfront.Side.EAST), "front jetty over the house")


func test_every_shipped_building_has_winter_art() -> void:
	for id: String in ["house", "farm", "fishing_house", "mine"]:
		assert_true(ResourceLoader.exists("res://assets/buildings/%s/level_1_winter.svg" % id), id)
