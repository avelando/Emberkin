class_name ReachOverlay
extends Node2D

const EDGE_WIDTH := 5.0
const HOUSE_WIDTH := 7.0
const MARK_SIDE := 56.0
const MARK_LIFT := 150.0
const MARK := preload("res://assets/icons/ui/villagers.svg")
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

@export var fill_color := Color(0.33, 0.66, 0.95, 0.28)
@export var edge_color := Color(0.16, 0.39, 0.7, 0.9)
@export var house_color := Color(1.0, 0.78, 0.2, 0.95)

var cells: Array[Vector2i] = []
var houses: Array[Rect2i] = []
var _points := PackedVector2Array()
var _indices := PackedInt32Array()
var _edges := PackedVector2Array()
var _marks := Node2D.new()


func _init() -> void:
	_marks.z_index = 1
	_marks.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


func show_reach(reached: Array[Vector2i], served: Array[Rect2i]) -> void:
	if reached != cells:
		cells = reached.duplicate()
		_build_shape()
		queue_redraw()
	if served != houses:
		houses = served.duplicate()
		_marks.queue_redraw()


func clear() -> void:
	show_reach([] as Array[Vector2i], [] as Array[Rect2i])


func _build_shape() -> void:
	_points.clear()
	_indices.clear()
	_edges.clear()
	var inside: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		inside[cell] = true
	for cell in cells:
		var corners := GridProjection.footprint_polygon(cell, Vector2i.ONE)
		var first := _points.size()
		_points.append_array(corners)
		_indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
		for side in SIDES.size():
			if not inside.has(cell + SIDES[side]):
				_edges.append_array([corners[side], corners[(side + 1) % corners.size()]])


func _draw() -> void:
	if cells.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _points, PackedColorArray([fill_color]))
	if not _edges.is_empty():
		draw_multiline(_edges, edge_color, EDGE_WIDTH)


func _draw_marks() -> void:
	for house in houses:
		var outline := GridProjection.footprint_polygon(house.position, house.size)
		outline.append(outline[0])
		_marks.draw_polyline(outline, house_color, HOUSE_WIDTH)
		var centre := GridProjection.grid_to_screen(Vector2(house.position) + Vector2(house.size) / 2.0)
		var mark := Rect2(centre - Vector2(MARK_SIDE / 2.0, MARK_LIFT), Vector2(MARK_SIDE, MARK_SIDE))
		_marks.draw_circle(mark.get_center(), MARK_SIDE * 0.62, Color(UiPalette.CREAM, 0.95))
		_marks.draw_texture_rect(MARK, mark, false)
