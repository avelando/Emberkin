class_name TileLayer
extends Node2D

var _cells: Array[Vector2i] = []
var _texture: Texture2D
var _fallback_color := Color.WHITE


func show_tiles(cells: Array[Vector2i], texture: Texture2D, fallback_color: Color) -> void:
	_cells = cells
	_texture = texture
	_fallback_color = fallback_color
	queue_redraw()


func _draw() -> void:
	for cell in _cells:
		if _texture != null:
			var corner := GridProjection.cell_to_screen(cell)
			var origin := corner - Vector2(GridProjection.HALF_TILE.x, 0.0)
			draw_texture_rect(_texture, Rect2(origin, GridProjection.TILE_SIZE), false)
		else:
			draw_colored_polygon(
				GridProjection.footprint_polygon(cell, Vector2i.ONE), _fallback_color
			)
