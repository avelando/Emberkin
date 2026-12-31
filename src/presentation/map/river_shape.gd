class_name RiverShape
extends RefCounted

const CORNERS: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1),
]
const JITTER := 0.12
const SUBDIVISIONS := 5
const JITTER_SALT := 51

var bodies: Array[PackedVector2Array] = []
var shores: Array[PackedVector2Array] = []

var _water: Dictionary[Vector2i, bool] = {}
var _outlines: Array[Array] = []
var _next: Dictionary[Vector2i, Vector2i] = {}
var _previous: Dictionary[Vector2i, Vector2i] = {}
var _curves: Dictionary[Vector2i, PackedVector2Array] = {}


func _init(water: Dictionary[Vector2i, bool]) -> void:
	_water = water
	var squares: Dictionary[Vector2i, bool] = {}
	for cell in water:
		for corner in CORNERS:
			squares[cell - corner] = true
	var ordered: Array[Vector2i] = []
	ordered.assign(squares.keys())
	ordered.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x + a.y < b.x + b.y)
	for square in ordered:
		_outline_square(square)
	_trace_shores()
	for outline in _outlines:
		bodies.append(_body_of(outline))


static func extended(
	cells: Array[Vector2i], size: Vector2i, margin: int
) -> Dictionary[Vector2i, bool]:
	var water: Dictionary[Vector2i, bool] = {}
	var area := Rect2i(Vector2i.ZERO, size)
	for cell in cells:
		if not area.has_point(cell):
			continue
		water[cell] = true
		for step in range(1, margin + 1):
			if cell.x == 0:
				water[cell + Vector2i.LEFT * step] = true
			if cell.x == size.x - 1:
				water[cell + Vector2i.RIGHT * step] = true
			if cell.y == 0:
				water[cell + Vector2i.UP * step] = true
			if cell.y == size.y - 1:
				water[cell + Vector2i.DOWN * step] = true
	return water


func _outline_square(square: Vector2i) -> void:
	var wet: Array[bool] = []
	for corner in CORNERS:
		wet.append(_water.has(square + corner))
	var outline: Array = []
	for index in CORNERS.size():
		var after := (index + 1) % CORNERS.size()
		var centre := square + CORNERS[index]
		if wet[index]:
			outline.append([centre * 2, false])
		if wet[index] != wet[after]:
			outline.append([centre + square + CORNERS[after], true])
	for index in outline.size():
		var from: Array = outline[index]
		var to: Array = outline[(index + 1) % outline.size()]
		if from[1] and to[1]:
			_next[from[0]] = to[0]
			_previous[to[0]] = from[0]
	_outlines.append(outline)


func _point(key: Vector2i) -> Vector2:
	var point := Vector2(key) / 2.0 + Vector2(0.5, 0.5)
	var along := Vector2(posmod(key.x, 2), posmod(key.y, 2))
	var shift := float(CellNoise.value(key, JITTER_SALT)) / CellNoise.RANGE - 0.5
	return point + along * shift * JITTER * 2.0


func _trace_shores() -> void:
	var visited: Dictionary[Vector2i, bool] = {}
	var starts: Array[Vector2i] = []
	for key in _next:
		if not _previous.has(key):
			starts.append(key)
	starts.append_array(_next.keys())
	for start in starts:
		if visited.has(start) or not _next.has(start):
			continue
		var shore := PackedVector2Array([_point(start)])
		var key := start
		while _next.has(key) and not visited.has(key):
			visited[key] = true
			var curve := _curve(key, _next[key])
			_curves[key] = curve
			shore.append_array(curve)
			key = _next[key]
			shore.append(_point(key))
		shores.append(shore)


func _curve(from: Vector2i, to: Vector2i) -> PackedVector2Array:
	var start := _point(from)
	var end := _point(to)
	var before := _point(_previous[from]) if _previous.has(from) else start * 2.0 - end
	var after := _point(_next[to]) if _next.has(to) else end * 2.0 - start
	var curve := PackedVector2Array()
	for step in range(1, SUBDIVISIONS):
		curve.append(
			start.cubic_interpolate(end, before, after, float(step) / SUBDIVISIONS)
		)
	return curve


func _body_of(outline: Array) -> PackedVector2Array:
	var straight := PackedVector2Array()
	var curved := PackedVector2Array()
	for index in outline.size():
		var from: Array = outline[index]
		var to: Array = outline[(index + 1) % outline.size()]
		var point := _point(from[0]) if from[1] else Vector2(from[0]) / 2.0 + Vector2(0.5, 0.5)
		straight.append(point)
		curved.append(point)
		if from[1] and to[1] and _curves.has(from[0]):
			curved.append_array(_curves[from[0]])
	return straight if Geometry2D.triangulate_polygon(curved).is_empty() else curved
