class_name BankLayer
extends Node2D

const ATLAS_COLUMNS := 6
const ATLAS_ROWS := 4
const GRASS_FIRST_ROW := 2
const PIECE_SIZE := Vector2(136.0, 88.0)
const PIECE_CENTRE := Vector2(68.0, 36.0)

var placements: Array[Vector3i] = []

var _atlas: Texture2D
var _first_row := 0


func show_banks(
	cells: Array[Vector2i], is_water: Callable, atlas: Texture2D, is_grass: bool
) -> void:
	_atlas = atlas
	_first_row = GRASS_FIRST_ROW if is_grass else 0
	placements.clear()
	for cell in cells:
		for piece in RiverShape.pieces(cell, is_water):
			placements.append(Vector3i(cell.x, cell.y, piece))
	queue_redraw()


func _draw() -> void:
	if _atlas == null:
		return
	var source := _atlas.get_size() / Vector2(ATLAS_COLUMNS, ATLAS_ROWS)
	for placement in placements:
		var slot := Vector2(
			placement.z % ATLAS_COLUMNS, _first_row + floori(float(placement.z) / ATLAS_COLUMNS)
		)
		var origin := GridProjection.cell_centre(Vector2i(placement.x, placement.y)) - PIECE_CENTRE
		draw_texture_rect_region(_atlas, Rect2(origin, PIECE_SIZE), Rect2(slot * source, source))
