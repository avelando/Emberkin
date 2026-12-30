class_name GridProjection
extends RefCounted

const TILE_SIZE := Vector2(128.0, 64.0)
const HALF_TILE := Vector2(64.0, 32.0)
const CELL_CENTRE := Vector2(0.5, 0.5)


static func grid_to_screen(grid_position: Vector2) -> Vector2:
	return Vector2(
		(grid_position.x - grid_position.y) * HALF_TILE.x,
		(grid_position.x + grid_position.y) * HALF_TILE.y
	)


static func screen_to_grid(screen_position: Vector2) -> Vector2:
	var difference := screen_position.x / HALF_TILE.x
	var total := screen_position.y / HALF_TILE.y
	return Vector2(total + difference, total - difference) / 2.0


static func cell_to_screen(cell: Vector2i) -> Vector2:
	return grid_to_screen(Vector2(cell))


static func screen_to_cell(screen_position: Vector2) -> Vector2i:
	return Vector2i(screen_to_grid(screen_position).floor())


static func cell_centre(cell: Vector2i) -> Vector2:
	return grid_to_screen(Vector2(cell) + CELL_CENTRE)


static func footprint_centre(cell: Vector2i, footprint: Vector2i) -> Vector2:
	return grid_to_screen(Vector2(cell) + Vector2(footprint) / 2.0)


static func footprint_south_corner(cell: Vector2i, footprint: Vector2i) -> Vector2:
	return cell_to_screen(cell + footprint)


static func footprint_polygon(cell: Vector2i, footprint: Vector2i) -> PackedVector2Array:
	return PackedVector2Array([
		cell_to_screen(cell),
		cell_to_screen(cell + Vector2i(footprint.x, 0)),
		cell_to_screen(cell + footprint),
		cell_to_screen(cell + Vector2i(0, footprint.y)),
	])
