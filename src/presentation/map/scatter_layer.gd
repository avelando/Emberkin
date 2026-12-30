class_name ScatterLayer
extends Node2D

const PICK_SALT := 1
const SHIFT_X_SALT := 2
const SHIFT_Y_SALT := 3

@export var columns := 1
@export var piece_size := Vector2(64.0, 40.0)
@export_range(0, 1000) var density := 120
@export var jitter := Vector2(24.0, 10.0)
@export var salt := 0

var placements: Array[Vector3] = []

var _atlas: Texture2D


func show_scatter(cells: Array[Vector2i], atlas: Texture2D) -> void:
	_atlas = atlas
	placements.clear()
	for cell in cells:
		if CellNoise.value(cell, salt) >= density:
			continue
		var shift := Vector2(
			CellNoise.value(cell, salt + SHIFT_X_SALT), CellNoise.value(cell, salt + SHIFT_Y_SALT)
		) / CellNoise.RANGE * 2.0 - Vector2.ONE
		var centre := GridProjection.cell_centre(cell) + shift * jitter
		var column := CellNoise.value(cell, salt + PICK_SALT) % columns
		placements.append(Vector3(centre.x, centre.y, column))
	queue_redraw()


func _draw() -> void:
	if _atlas == null:
		return
	var source := Vector2(_atlas.get_width() / float(columns), _atlas.get_height())
	for placement in placements:
		var origin := Vector2(placement.x, placement.y) - piece_size / 2.0
		draw_texture_rect_region(
			_atlas,
			Rect2(origin, piece_size),
			Rect2(Vector2(source.x * placement.z, 0.0), source)
		)
