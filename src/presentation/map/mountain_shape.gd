class_name MountainShape
extends RefCounted

const STEPS := 2
const HEIGHTS: Array[float] = [0.0, 46.0, 80.0, 106.0, 124.0]
const HEIGHT_NOISE := 0.5
const INNER_JITTER := 0.22
const EDGE_JITTER := 0.16
const HEIGHT_SALT := 31
const SHIFT_X_SALT := 32
const SHIFT_Y_SALT := 33
const QUADS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]
const AROUND: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0),
	Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

var _cells: Dictionary[Vector2i, bool] = {}
var _ranks: Dictionary[Vector2i, int] = {}


static func cells_of(map: MapDefinition) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var declared: Variant = map.get(&"mountain_cells")
	if declared is Array:
		cells.assign(declared)
	return cells


func _init(cells: Array[Vector2i]) -> void:
	for cell in cells:
		_cells[cell] = true
	_rank_vertices()


func has_cell(cell: Vector2i) -> bool:
	return _cells.has(cell)


func rank_of(vertex: Vector2i) -> int:
	return _ranks.get(vertex, 0)


func height_of(vertex: Vector2i) -> float:
	var base := HEIGHTS[mini(rank_of(vertex), HEIGHTS.size() - 1)]
	return base * (1.0 + _noise(vertex, HEIGHT_SALT) * HEIGHT_NOISE)


func grid_of(vertex: Vector2i) -> Vector2:
	var grid := Vector2(vertex) / STEPS
	if rank_of(vertex) > 0:
		return grid + Vector2(_noise(vertex, SHIFT_X_SALT), _noise(vertex, SHIFT_Y_SALT)) * INNER_JITTER
	var inwards := Vector2.ZERO
	for quad in QUADS:
		if _is_quad_solid(vertex + quad):
			inwards += Vector2(quad) + Vector2(0.5, 0.5)
	return grid + inwards.normalized() * (_noise(vertex, SHIFT_X_SALT) + 0.5) * EDGE_JITTER


func _noise(vertex: Vector2i, salt: int) -> float:
	return float(CellNoise.value(vertex, salt)) / CellNoise.RANGE - 0.5


func _is_quad_solid(quad: Vector2i) -> bool:
	return _cells.has(Vector2i(floori(float(quad.x) / STEPS), floori(float(quad.y) / STEPS)))


func _rank_vertices() -> void:
	var inner: Dictionary[Vector2i, bool] = {}
	for cell in _cells:
		for x in STEPS + 1:
			for y in STEPS + 1:
				var vertex := cell * STEPS + Vector2i(x, y)
				if QUADS.all(func(quad: Vector2i) -> bool: return _is_quad_solid(vertex + quad)):
					inner[vertex] = true
	var rank := 1
	while not inner.is_empty():
		var ring: Array[Vector2i] = []
		for vertex in inner:
			for side in AROUND:
				var next := vertex + side
				if not inner.has(next) and _ranks.get(next, 0) == rank - 1:
					ring.append(vertex)
					break
		for vertex in ring:
			_ranks[vertex] = rank
			inner.erase(vertex)
		rank += 1
