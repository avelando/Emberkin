extends Node2D

const TILE := Vector2(128, 64)
const GROUND := Color("a8d58a")
const LINE := Color("8cc56b")
const TREE := Color("3f7a55")
const ROOF := Color("d9654f")
const WALL := Color("c98b5b")
const EXTENT := 14

var view_size := Vector2(1280, 720)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, view_size), GROUND)
	var origin := view_size / 2.0
	for x in range(-EXTENT, EXTENT + 1):
		draw_line(origin + _project(x, -EXTENT), origin + _project(x, EXTENT), LINE, 2.0)
		draw_line(origin + _project(-EXTENT, x), origin + _project(EXTENT, x), LINE, 2.0)
	for cell: Vector2i in [Vector2i(-5, 1), Vector2i(-4, -2), Vector2i(3, -5), Vector2i(5, 1), Vector2i(1, 5)]:
		var base := origin + _project(cell.x, cell.y)
		draw_circle(base + Vector2(0, -34), 34.0, TREE)
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(-2, 2), Vector2i(2, -2)]:
		var base := origin + _project(cell.x, cell.y)
		draw_rect(Rect2(base + Vector2(-48, -50), Vector2(96, 60)), WALL)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-64, -46), base + Vector2(0, -100), base + Vector2(64, -46)]), ROOF)


func _project(x: int, y: int) -> Vector2:
	return Vector2((x - y) * TILE.x, (x + y) * TILE.y) / 2.0
