class_name DepthOrder
extends RefCounted


static func sort_position(cell: Vector2i, footprint: Vector2i) -> Vector2:
	return GridProjection.footprint_centre(cell, footprint)


static func art_origin(footprint: Vector2i) -> Vector2:
	return (
		GridProjection.footprint_south_corner(Vector2i.ZERO, footprint)
		- sort_position(Vector2i.ZERO, footprint)
	)


static func local_polygon(footprint: Vector2i) -> PackedVector2Array:
	var centre := sort_position(Vector2i.ZERO, footprint)
	var polygon := GridProjection.footprint_polygon(Vector2i.ZERO, footprint)
	for index in polygon.size():
		polygon[index] -= centre
	return polygon
