class_name TileLayer
extends Node2D

var _cells: Array[Vector2i] = []
var _texture: Texture2D
var _overlap := 0.0
var _fallback_color := Color.WHITE
var _variants: Array[Texture2D] = []


func show_tiles(
	cells: Array[Vector2i],
	texture: Texture2D,
	fallback_color: Color,
	overlap: float = 0.0,
	variants: Array[Texture2D] = []
) -> void:
	_overlap = overlap
	_cells = cells
	_texture = texture
	_fallback_color = fallback_color
	_variants = variants
	queue_redraw()


func texture_for(cell: Vector2i) -> Texture2D:
	if _texture == null or _variants.is_empty():
		return _texture
	var choice := CellNoise.value(cell) % (_variants.size() * 2 + 1)
	return _variants[choice] if choice < _variants.size() else _texture


func _draw() -> void:
	if _texture == null:
		for cell in _cells:
			draw_colored_polygon(
				GridProjection.footprint_polygon(cell, Vector2i.ONE), _fallback_color
			)
		return
	var batches: Dictionary[Texture2D, Array] = {}
	for cell in _cells:
		var texture := texture_for(cell)
		if not batches.has(texture):
			batches[texture] = []
		batches[texture].append(cell)
	for texture in batches:
		for cell: Vector2i in batches[texture]:
			var corner := GridProjection.cell_to_screen(cell)
			var origin := corner - Vector2(GridProjection.HALF_TILE.x, 0.0)
			draw_texture_rect(
				texture, Rect2(origin, GridProjection.TILE_SIZE).grow(_overlap), false
			)
