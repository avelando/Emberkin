extends TestCase

const STEP := 0.25
const REACH := 2.0


func test_square_footprints_sort_points_on_every_side() -> void:
	for size: int in [1, 2, 3]:
		var cell := Vector2i(4, 6)
		var anchor := DepthOrder.sort_position(cell, Vector2i(size, size)).y
		var wrong: Array[Vector2] = []
		var checked := 0
		var offset := STEP
		while offset < size:
			var distance := 0.0
			while distance <= REACH:
				var front: Array[Vector2] = [
					Vector2(cell.x + size + distance, cell.y + offset),
					Vector2(cell.x + offset, cell.y + size + distance),
				]
				var behind: Array[Vector2] = [
					Vector2(cell.x - distance, cell.y + offset),
					Vector2(cell.x + offset, cell.y - distance),
				]
				for point in front:
					checked += 1
					if GridProjection.grid_to_screen(point).y <= anchor:
						wrong.append(point)
				for point in behind:
					checked += 1
					if GridProjection.grid_to_screen(point).y >= anchor:
						wrong.append(point)
				distance += STEP
			offset += STEP
		assert_true(checked > 0, "points were checked")
		assert_equal(wrong, [] as Array[Vector2], "size %d ordering" % size)


func test_neighbouring_footprints_sort_front_to_back() -> void:
	var farm := DepthOrder.sort_position(Vector2i(4, 4), Vector2i(3, 3)).y
	for offset in range(-1, 3):
		var front_house := DepthOrder.sort_position(Vector2i(7, 4 + offset), Vector2i(2, 2)).y
		var back_house := DepthOrder.sort_position(Vector2i(2, 4 + offset), Vector2i(2, 2)).y
		assert_true(front_house > farm, "house southeast of the farm is in front")
		assert_true(back_house < farm, "house northwest of the farm is behind")


func test_art_origin_is_the_south_corner() -> void:
	var cell := Vector2i(3, 1)
	for footprint: Vector2i in [Vector2i.ONE, Vector2i(2, 2), Vector2i(3, 3)]:
		assert_equal(
			DepthOrder.sort_position(cell, footprint) + DepthOrder.art_origin(footprint),
			GridProjection.footprint_south_corner(cell, footprint),
			"art origin"
		)
