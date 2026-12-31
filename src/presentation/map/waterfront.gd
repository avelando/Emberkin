class_name Waterfront
extends RefCounted

const NONE := -1

enum Side {
	SOUTH,
	EAST,
	NORTH,
	WEST,
}

const FRONT_RECT := Rect2(32.0, -84.0, 120.0, 100.0)
const BACK_RECT := Rect2(-148.0, -172.0, 120.0, 100.0)


static func side_of(rect: Rect2i, water: Dictionary[Vector2i, bool]) -> int:
	var starts: Array[Vector2i] = [
		Vector2i(rect.position.x, rect.end.y),
		Vector2i(rect.end.x, rect.position.y),
		rect.position + Vector2i.UP,
		rect.position + Vector2i.LEFT,
	]
	var best := NONE
	var best_count := 0
	for side in starts.size():
		var is_horizontal := side == Side.SOUTH or side == Side.NORTH
		var step := Vector2i.RIGHT if is_horizontal else Vector2i.DOWN
		var count := 0
		for index in rect.size.x if is_horizontal else rect.size.y:
			if water.has(starts[side] + step * index):
				count += 1
		if count > best_count:
			best = side
			best_count = count
	return best


static func is_behind(side: int) -> bool:
	return side == Side.NORTH or side == Side.WEST


static func is_mirrored(side: int) -> bool:
	return side == Side.EAST or side == Side.WEST


static func rect_of(side: int) -> Rect2:
	var rect := BACK_RECT if is_behind(side) else FRONT_RECT
	if is_mirrored(side):
		rect.position.x = -rect.end.x
	return rect
