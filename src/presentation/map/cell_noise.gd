class_name CellNoise
extends RefCounted

const RANGE := 1000


static func value(cell: Vector2i, salt: int = 0) -> int:
	return posmod(hash(Vector3i(cell.x, cell.y, salt)), RANGE)
