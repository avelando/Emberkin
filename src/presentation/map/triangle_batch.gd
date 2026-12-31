class_name TriangleBatch
extends RefCounted

var _points := PackedVector2Array()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()


func add_quad(corners: PackedVector2Array, uvs: PackedVector2Array) -> void:
	var first := _points.size()
	_points.append_array(corners)
	_uvs.append_array(uvs)
	for index: int in [0, 1, 2, 0, 2, 3]:
		_indices.append(first + index)


func add_polygon(polygon: PackedVector2Array, uvs: PackedVector2Array) -> void:
	var first := _points.size()
	_points.append_array(polygon)
	_uvs.append_array(uvs)
	for index in Geometry2D.triangulate_polygon(polygon):
		_indices.append(first + index)


func draw(item: CanvasItem, texture: Texture2D) -> void:
	if _indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(
		item.get_canvas_item(),
		_indices,
		_points,
		PackedColorArray([Color.WHITE]),
		_uvs,
		PackedInt32Array(),
		PackedFloat32Array(),
		texture.get_rid()
	)
