class_name LayerStrips
extends RefCounted

const STRIP_WIDTH := 32.0
const SORT_BIAS := 0.5


static func corners(rect: Rect2, footprint: Vector2i) -> PackedVector2Array:
	var centre := GridProjection.grid_to_screen(Vector2(footprint) / 2.0)
	var points := PackedVector2Array()
	for corner: Vector2 in [
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y),
	]:
		points.append(GridProjection.grid_to_screen(corner) - centre)
	return points


static func edge_depth(polygon: PackedVector2Array, x: float, is_lower: bool) -> float:
	var left := INF
	var right := -INF
	for point in polygon:
		left = minf(left, point.x)
		right = maxf(right, point.x)
	var at := clampf(x, left, right)
	var found := -INF if is_lower else INF
	for index in polygon.size():
		var from := polygon[index]
		var to := polygon[(index + 1) % polygon.size()]
		if at < minf(from.x, to.x) or at > maxf(from.x, to.x) or is_equal_approx(from.x, to.x):
			continue
		var y := lerpf(from.y, to.y, (at - from.x) / (to.x - from.x))
		found = maxf(found, y) if is_lower else minf(found, y)
	return found


static func build(
	texture: Texture2D, art_rect: Rect2, polygon: PackedVector2Array, is_front: bool,
	strip_width: float = STRIP_WIDTH
) -> Array[Sprite2D]:
	var strips: Array[Sprite2D] = []
	var scale := art_rect.size.x / texture.get_width()
	var count := maxi(ceili(art_rect.size.x / strip_width), 1)
	var step := texture.get_width() / float(count)
	for index in count:
		var region := Rect2(step * index, 0.0, step, texture.get_height())
		var left := art_rect.position.x + region.position.x * scale
		var depth := edge_depth(polygon, left + step * scale / 2.0, is_front)
		depth += -SORT_BIAS if is_front else SORT_BIAS
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		sprite.region_enabled = true
		sprite.region_rect = region
		sprite.scale = Vector2(scale, scale)
		sprite.position = Vector2(0.0, depth)
		sprite.offset = Vector2(left, art_rect.position.y - depth) / scale
		strips.append(sprite)
	return strips
