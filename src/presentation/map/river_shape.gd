class_name RiverShape
extends RefCounted

const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const CORNER_SIDES: Array[Vector2i] = [
	Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3),
]
const FIRST_OUTER_PIECE := 4
const FIRST_INNER_PIECE := 8
const PIECE_COUNT := 12


static func pieces(cell: Vector2i, is_water: Callable) -> PackedInt32Array:
	var is_open: Array[bool] = []
	var found := PackedInt32Array()
	for index in SIDES.size():
		is_open.append(is_water.call(cell + SIDES[index]))
		if not is_open[index]:
			found.append(index)
	var outer := PackedInt32Array()
	for index in CORNER_SIDES.size():
		var sides := CORNER_SIDES[index]
		if not is_open[sides.x] and not is_open[sides.y]:
			outer.append(FIRST_OUTER_PIECE + index)
		elif is_open[sides.x] and is_open[sides.y]:
			if not is_water.call(cell + SIDES[sides.x] + SIDES[sides.y]):
				found.append(FIRST_INNER_PIECE + index)
	found.append_array(outer)
	return found
