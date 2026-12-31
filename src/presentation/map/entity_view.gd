class_name EntityView
extends Node2D

const OUTLINE_WIDTH := 2.0
const OUTLINE_DARKENING := 0.3

var footprint := Vector2i.ONE
var texture: Texture2D
var art_offset := Vector2.ZERO
var art_scale := 1.0
var fallback_color := Color.GRAY

var _opacity_masks: Dictionary[Texture2D, BitMap] = {}


func place(cell: Vector2i, size: Vector2i) -> void:
	footprint = size
	position = DepthOrder.sort_position(cell, size)


func get_art_rect() -> Rect2:
	if texture == null:
		return Rect2()
	var size := texture.get_size() * art_scale
	var bottom_centre := DepthOrder.art_origin(footprint) + art_offset
	return Rect2(bottom_centre - Vector2(size.x / 2.0, size.y), size)


func contains_point(world_position: Vector2) -> bool:
	var local := world_position - position
	if Geometry2D.is_point_in_polygon(local, DepthOrder.local_polygon(footprint)):
		return true
	var rect := get_art_rect()
	return rect.has_point(local) and _is_opaque(Vector2i((local - rect.position) / art_scale))


func _draw() -> void:
	if texture != null:
		draw_texture_rect(texture, get_art_rect(), false)
	else:
		_draw_diamond(1.0, fallback_color)


func _draw_diamond(scale_factor: float, color: Color) -> void:
	var polygon := DepthOrder.local_polygon(footprint)
	for index in polygon.size():
		polygon[index] *= scale_factor
	draw_colored_polygon(polygon, color)
	polygon.append(polygon[0])
	draw_polyline(polygon, color.darkened(OUTLINE_DARKENING), OUTLINE_WIDTH)


func _is_opaque(pixel: Vector2i) -> bool:
	return _is_opaque_in(texture, pixel)


func _is_opaque_in(source: Texture2D, pixel: Vector2i) -> bool:
	var cropped := source as AtlasTexture
	if cropped != null:
		return _is_opaque_in(cropped.atlas, pixel - Vector2i(cropped.margin.position))
	if not _opacity_masks.has(source):
		var image := source.get_image()
		if image == null:
			return true
		if image.is_compressed():
			image.decompress()
		var mask := BitMap.new()
		mask.create_from_image_alpha(image)
		_opacity_masks[source] = mask
	var bits := _opacity_masks[source]
	return Rect2i(Vector2i.ZERO, bits.get_size()).has_point(pixel) and bits.get_bitv(pixel)
