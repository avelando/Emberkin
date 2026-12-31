class_name FootLayer
extends Node2D

const COLUMNS := 4
const PIECE_SIZE := Vector2(96.0, 48.0)
const OUTSET := 0.56
const STOPS: Array[float] = [0.28, 0.74]
const DENSITY := 620
const PICK_SALT := 61
const SHIFT_SALT := 62
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

@export var first_column := 0
@export var column_count := 3
@export var salt := 0

var placements: Array[Vector3] = []

var _atlas: Texture2D


func show_foot(rocks: Array[Vector2i], is_taken: Callable, atlas: Texture2D) -> void:
	_atlas = atlas
	placements.clear()
	for cell in rocks:
		for side in SIDES:
			if not is_taken.call(cell + side):
				_scatter_side(cell, side)
	placements.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	queue_redraw()


func set_atlas(atlas: Texture2D) -> void:
	_atlas = atlas
	queue_redraw()


func _scatter_side(cell: Vector2i, side: Vector2i) -> void:
	var middle := Vector2(cell) + Vector2(0.5, 0.5) + Vector2(side) * OUTSET
	var along := Vector2(side.y, side.x).abs()
	for index in STOPS.size():
		var key := cell * 4 + side * (index + 1)
		if CellNoise.value(key, salt) >= DENSITY:
			continue
		var shift := float(CellNoise.value(key, salt + SHIFT_SALT)) / CellNoise.RANGE - 0.5
		var spot := middle + along * (STOPS[index] - 0.5 + shift * 0.3)
		var screen := GridProjection.grid_to_screen(spot)
		var column := first_column + CellNoise.value(key, salt + PICK_SALT) % column_count
		placements.append(Vector3(screen.x, screen.y, column))


func _draw() -> void:
	if _atlas == null:
		return
	var source := Vector2(_atlas.get_width() / float(COLUMNS), _atlas.get_height())
	for placement in placements:
		var origin := Vector2(placement.x, placement.y) - PIECE_SIZE / 2.0
		draw_texture_rect_region(
			_atlas,
			Rect2(origin, PIECE_SIZE),
			Rect2(Vector2(source.x * placement.z, 0.0), source)
		)
