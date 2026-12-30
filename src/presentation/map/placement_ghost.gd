class_name PlacementGhost
extends Node2D

const GHOST_OPACITY := 0.65
const OUTLINE_WIDTH := 4.0
const CELL_OUTLINE_WIDTH := 1.0
const ART_TINT_WEIGHT := 0.35

@export var valid_color := Color(0.2, 0.95, 0.25, 0.45)
@export var invalid_color := Color(0.95, 0.15, 0.12, 0.55)

var cell: Vector2i
var footprint := Vector2i.ONE
var texture: Texture2D
var art_offset := Vector2.ZERO
var art_scale := 1.0
var invalid_cells: Dictionary[Vector2i, bool] = {}
var is_valid := false


func contains_point(world_position: Vector2) -> bool:
	var polygon := GridProjection.footprint_polygon(cell, footprint)
	return (
		Geometry2D.is_point_in_polygon(world_position, polygon)
		or get_art_rect().has_point(world_position)
	)


func get_art_rect() -> Rect2:
	if texture == null:
		return Rect2()
	var size := texture.get_size() * art_scale
	var bottom_centre := GridProjection.footprint_south_corner(cell, footprint) + art_offset
	return Rect2(bottom_centre - Vector2(size.x / 2.0, size.y), size)


func _draw() -> void:
	var state_color := valid_color if is_valid else invalid_color
	if texture != null:
		var art_tint := Color.WHITE.lerp(Color(state_color, 1.0), ART_TINT_WEIGHT)
		draw_texture_rect(texture, get_art_rect(), false, Color(art_tint, GHOST_OPACITY))
	for x in footprint.x:
		for y in footprint.y:
			_draw_cell(cell + Vector2i(x, y))
	_draw_outline(
		GridProjection.footprint_polygon(cell, footprint), Color(state_color, 1.0), OUTLINE_WIDTH
	)


func _draw_cell(covered: Vector2i) -> void:
	var color := invalid_color if invalid_cells.has(covered) else valid_color
	var polygon := GridProjection.footprint_polygon(covered, Vector2i.ONE)
	draw_colored_polygon(polygon, color)
	_draw_outline(polygon, Color(color, 1.0), CELL_OUTLINE_WIDTH)


func _draw_outline(polygon: PackedVector2Array, color: Color, width: float) -> void:
	var closed := polygon.duplicate()
	closed.append(polygon[0])
	draw_polyline(closed, color, width)
