class_name MountainShape
extends RefCounted

const RES := 3
const UNIT := 71.5
const SLOPE := 118.0
const SHOULDER := 44.0
const PEAK_BASE := 104.0
const PEAK_PER_CELL := 6.0
const PEAK_LIMIT := 190.0
const CONE_CURVE := 1.15
const RADIUS_FACTOR := 1.55
const SPURS := 5
const SPUR_DEPTH := 0.27
const SECOND_PEAK_CELLS := 12
const SECOND_PEAK_GAP := 2.5
const SECOND_PEAK_FACTOR := 0.82
const HEIGHT_JITTER := 14.0
const INNER_JITTER := 0.08
const EDGE_JITTER := 0.13
const CUT_HEIGHT := 58.0
const FRONT_HEIGHT := 26.0
const FRONT_RISE := 36.0
const LIGHT := Vector3(-0.5, 0.5, 0.62)
const FACET_WEIGHT := 0.8
const SIDE_WEIGHT := 0.5
const SIDE_MIDDLE := 0.52
const SIDE_SWING := 0.42
const SCREEN_LEFT := Vector2(-0.7071, 0.7071)
const RIDGE_COSINE := 0.76
const RIDGE_HEIGHT := 56.0
const SILHOUETTE_HEIGHT := 30.0
const TERRACE_HEIGHT := 46.0
const TERRACE_AMOUNT := 0.45
const HEIGHT_SALT := 31
const SHIFT_X_SALT := 32
const SHIFT_Y_SALT := 33
const PHASE_SALT := 34
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const QUADS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]


class Face:
	extends RefCounted
	var vertices: Array[Vector2i] = []
	var points := PackedVector2Array()
	var normal := Vector3.UP
	var light := 0.0
	var lights := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var height := 0.0
	var depth := 0.0
	var is_front := true
	var outlines: Array[PackedVector2Array] = []
	var ridges: Array[PackedVector2Array] = []
	var bases: Array[PackedVector2Array] = []


class Peak:
	extends RefCounted
	var centre := Vector2.ZERO
	var height := 0.0
	var radius := 1.0
	var phase := 0.0


var _cells: Dictionary[Vector2i, bool] = {}
var _cut: Dictionary[Vector2i, bool] = {}
var _heights: Dictionary[Vector2i, float] = {}
var _faces: Dictionary[Vector2i, Array] = {}
var _skirts: Dictionary[Vector2i, Array] = {}
var _peaks: Array[Peak] = []
var _boundary: Array[Vector2] = []


static func cells_of(map: MapDefinition) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var declared: Variant = map.get(&"mountain_cells")
	if declared is Array:
		cells.assign(declared)
	return cells


static func spur_of(rect: Rect2i, rocks: Dictionary[Vector2i, bool]) -> Array[Vector2i]:
	var west := _touches(rect.position + Vector2i.LEFT, Vector2i.DOWN, rect.size.y, rocks)
	var east := _touches(Vector2i(rect.end.x, rect.position.y), Vector2i.DOWN, rect.size.y, rocks)
	var north := _touches(rect.position + Vector2i.UP, Vector2i.RIGHT, rect.size.x, rocks)
	var south := _touches(Vector2i(rect.position.x, rect.end.y), Vector2i.RIGHT, rect.size.x, rocks)
	var spur: Array[Vector2i] = []
	if not (west or east or north or south):
		return spur
	for x in rect.size.x:
		spur.append(rect.position + Vector2i(x, 0))
	if west:
		spur.append(rect.position + Vector2i(0, 1))
	if east:
		spur.append(rect.position + Vector2i(rect.size.x - 1, 1))
	if south:
		for y in range(1, rect.size.y):
			var cell := rect.position + Vector2i(0, y)
			if not spur.has(cell):
				spur.append(cell)
	return spur


static func _touches(
	from: Vector2i, step: Vector2i, length: int, rocks: Dictionary[Vector2i, bool]
) -> bool:
	for index in length:
		if rocks.has(from + step * index):
			return true
	return false


func _init(
	cells: Array[Vector2i],
	spurs: Array[Vector2i] = [],
	footprints: Array[Rect2i] = []
) -> void:
	for cell in cells:
		_cells[cell] = true
	_place_peaks()
	for cell in spurs:
		_cells[cell] = true
	for rect in footprints:
		for x in rect.size.x:
			for y in rect.size.y:
				var cell := rect.position + Vector2i(x, y)
				if not _cells.has(cell):
					_cut[cell] = true
	_raise_vertices(footprints)
	_build_faces()
	_build_skirts()


func get_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	cells.assign(_cells.keys())
	return cells


func has_cell(cell: Vector2i) -> bool:
	return _cells.has(cell)


func faces_of(cell: Vector2i) -> Array:
	return _faces.get(cell, [])


func skirts_of(cell: Vector2i) -> Array:
	return _skirts.get(cell, [])


func height_of(vertex: Vector2i) -> float:
	return _heights.get(vertex, 0.0)


func grid_of(vertex: Vector2i) -> Vector2:
	var grid := Vector2(vertex) / RES
	var noise := Vector2(_noise(vertex, SHIFT_X_SALT), _noise(vertex, SHIFT_Y_SALT))
	var inwards := Vector2.ZERO
	var open_quads := 0
	for quad in QUADS:
		if _is_quad_in(vertex + quad, _cells):
			inwards += Vector2(quad) + Vector2(0.5, 0.5)
		elif not _is_quad_in(vertex + quad, _cut):
			open_quads += 1
	if open_quads == 0:
		return grid + noise * INNER_JITTER * 2.0
	return grid + inwards.normalized() * (noise.x + 0.5) * EDGE_JITTER


func point_of(vertex: Vector2i) -> Vector2:
	return GridProjection.grid_to_screen(grid_of(vertex)) - Vector2(0.0, height_of(vertex))


func _noise(vertex: Vector2i, salt: int) -> float:
	return float(CellNoise.value(vertex, salt)) / CellNoise.RANGE - 0.5


func _is_quad_in(quad: Vector2i, cells: Dictionary[Vector2i, bool]) -> bool:
	return cells.has(Vector2i(floori(float(quad.x) / RES), floori(float(quad.y) / RES)))


func _vertices() -> Array[Vector2i]:
	var found: Dictionary[Vector2i, bool] = {}
	for cell in _cells:
		for x in RES + 1:
			for y in RES + 1:
				found[cell * RES + Vector2i(x, y)] = true
	var vertices: Array[Vector2i] = []
	vertices.assign(found.keys())
	return vertices


func _place_peaks() -> void:
	var visited: Dictionary[Vector2i, bool] = {}
	for start in _cells:
		if visited.has(start):
			continue
		visited[start] = true
		var component: Array[Vector2i] = [start]
		var index := 0
		while index < component.size():
			for side in SIDES:
				var next := component[index] + side
				if _cells.has(next) and not visited.has(next):
					visited[next] = true
					component.append(next)
			index += 1
		_add_peaks(component)


func _add_peaks(component: Array[Vector2i]) -> void:
	var depths: Dictionary[Vector2i, float] = {}
	for cell in component:
		depths[cell] = _depth_of(cell)
	var ordered := component.duplicate()
	ordered.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			if not is_equal_approx(depths[a], depths[b]):
				return depths[a] > depths[b]
			return a.x + a.y < b.x + b.y
	)
	var height := minf(PEAK_BASE + component.size() * PEAK_PER_CELL, PEAK_LIMIT)
	var radius := sqrt(component.size() / PI) * RADIUS_FACTOR + 0.5
	_peaks.append(_peak(ordered[0], height, radius))
	if component.size() < SECOND_PEAK_CELLS:
		return
	for cell: Vector2i in ordered:
		if Vector2(cell - ordered[0]).length() >= SECOND_PEAK_GAP:
			_peaks.append(_peak(cell, height * SECOND_PEAK_FACTOR, radius * SECOND_PEAK_FACTOR))
			return


func _peak(cell: Vector2i, height: float, radius: float) -> Peak:
	var peak := Peak.new()
	peak.centre = Vector2(cell) + Vector2(0.5, 0.5)
	peak.height = height
	peak.radius = radius
	peak.phase = float(CellNoise.value(cell, PHASE_SALT)) / CellNoise.RANGE
	return peak


func _depth_of(cell: Vector2i) -> float:
	var reach := 1
	while reach <= _cells.size():
		for x in range(-reach, reach + 1):
			for y in range(-reach, reach + 1):
				if not _cells.has(cell + Vector2i(x, y)):
					return Vector2(x, y).length()
		reach += 1
	return float(reach)


func _raise_vertices(footprints: Array[Rect2i]) -> void:
	var vertices := _vertices()
	var cut: Dictionary[Vector2i, bool] = {}
	_boundary.clear()
	for vertex in vertices:
		var is_open := false
		var is_cut := false
		for quad in QUADS:
			if _is_quad_in(vertex + quad, _cells):
				continue
			if _is_quad_in(vertex + quad, _cut):
				is_cut = true
			else:
				is_open = true
		if is_open:
			_boundary.append(Vector2(vertex) / RES)
		elif is_cut:
			cut[vertex] = true
	for vertex in vertices:
		var grid := Vector2(vertex) / RES
		var foot := INF
		for edge in _boundary:
			foot = minf(foot, grid.distance_to(edge))
		if foot <= 0.0:
			_heights[vertex] = 0.0
			continue
		var height := SHOULDER * (1.0 + _noise(vertex, HEIGHT_SALT) * 0.5)
		for peak in _peaks:
			height = maxf(height, _cone(peak, grid))
		height += _noise(vertex, HEIGHT_SALT) * HEIGHT_JITTER
		height = _terraced(height)
		height = minf(height, foot * SLOPE)
		for rect in footprints:
			height = minf(height, _front_limit(rect, grid))
		if cut.has(vertex):
			height = minf(height, CUT_HEIGHT)
		_heights[vertex] = maxf(height, 0.0)


func _terraced(height: float) -> float:
	var step := height / TERRACE_HEIGHT
	var ledge := (floorf(step) + smoothstep(0.25, 0.75, step - floorf(step))) * TERRACE_HEIGHT
	return lerpf(height, ledge, TERRACE_AMOUNT)


func _front_limit(rect: Rect2i, grid: Vector2) -> float:
	var near := Vector2(rect.position)
	var far := Vector2(rect.end)
	var beyond := (grid - far).max(Vector2.ZERO)
	var is_in_front := (
		(grid.x > far.x or grid.y > far.y) and grid.x > near.x and grid.y > near.y
	)
	return FRONT_HEIGHT + beyond.length() * FRONT_RISE if is_in_front else INF


func _cone(peak: Peak, grid: Vector2) -> float:
	var offset := grid - peak.centre
	var turn := fposmod(offset.angle() / TAU * SPURS + peak.phase, 1.0)
	var spur := absf(turn - 0.5) * 4.0 - 1.0
	var reach := offset.length() * (1.0 + SPUR_DEPTH * spur) / peak.radius
	return peak.height * pow(maxf(1.0 - reach, 0.0), CONE_CURVE)


func _build_faces() -> void:
	var edges: Dictionary[Vector4i, Array] = {}
	var light := LIGHT.normalized()
	var vertex_light: Dictionary[Vector2i, Vector2] = {}
	for cell in _cells:
		var faces: Array = []
		for x in RES:
			for y in RES:
				for corners: Array[Vector2i] in _split(cell * RES + Vector2i(x, y)):
					var face := _face(corners, light)
					faces.append(face)
					for vertex in corners:
						var sum: Vector2 = vertex_light.get(vertex, Vector2.ZERO)
						vertex_light[vertex] = sum + Vector2(face.light, 1.0)
					for index in corners.size():
						var key := _edge_key(corners[index], corners[(index + 1) % 3])
						if not edges.has(key):
							edges[key] = []
						edges[key].append(face)
		faces.sort_custom(func(a: Face, b: Face) -> bool: return a.depth < b.depth)
		_faces[cell] = faces
	for cell in _faces:
		for face: Face in _faces[cell]:
			for vertex in face.vertices:
				var sum := vertex_light[vertex]
				face.lights.append(lerpf(sum.x / sum.y, face.light, FACET_WEIGHT))
	for key in edges:
		if edges[key].size() == 2:
			_mark_edge(key, edges[key][0], edges[key][1])
		else:
			_mark_base(key, edges[key][0])


func _split(corner: Vector2i) -> Array:
	var a := corner
	var b := corner + Vector2i(1, 0)
	var c := corner + Vector2i(1, 1)
	var d := corner + Vector2i(0, 1)
	var first: Array[Vector2i] = []
	var second: Array[Vector2i] = []
	if absf(height_of(a) - height_of(c)) <= absf(height_of(b) - height_of(d)):
		first.assign([a, b, c])
		second.assign([a, c, d])
	else:
		first.assign([a, b, d])
		second.assign([b, c, d])
	return [first, second]


func _face(vertices: Array[Vector2i], light: Vector3) -> Face:
	var face := Face.new()
	face.vertices = vertices
	var solid: Array[Vector3] = []
	for vertex in vertices:
		var grid := grid_of(vertex)
		var height := height_of(vertex)
		solid.append(Vector3(grid.x * UNIT, grid.y * UNIT, height))
		face.points.append(GridProjection.grid_to_screen(grid) - Vector2(0.0, height))
		face.heights.append(height)
		face.height += height / 3.0
		face.depth += grid.x + grid.y
	var normal := (solid[1] - solid[0]).cross(solid[2] - solid[0]).normalized()
	face.normal = -normal if normal.z < 0.0 else normal
	face.light = lerpf(face.normal.dot(light), _side_light(vertices), SIDE_WEIGHT)
	face.is_front = (face.points[1] - face.points[0]).cross(face.points[2] - face.points[0]) > 0.0
	return face


func _side_light(vertices: Array[Vector2i]) -> float:
	var centre := Vector2(vertices[0] + vertices[1] + vertices[2]) / (3.0 * RES)
	var nearest := Vector2.ZERO
	var distance := INF
	for peak in _peaks:
		var reach := centre.distance_to(peak.centre) / peak.radius
		if reach < distance:
			distance = reach
			nearest = centre - peak.centre
	return SIDE_MIDDLE + nearest.normalized().dot(SCREEN_LEFT) * SIDE_SWING


func _edge_key(from: Vector2i, to: Vector2i) -> Vector4i:
	var is_ordered := from.x < to.x or (from.x == to.x and from.y < to.y)
	var low := from if is_ordered else to
	var high := to if is_ordered else from
	return Vector4i(low.x, low.y, high.x, high.y)


func _mark_edge(key: Vector4i, first: Face, second: Face) -> void:
	var from := Vector2i(key.x, key.y)
	var to := Vector2i(key.z, key.w)
	var segment := PackedVector2Array([point_of(from), point_of(to)])
	var later := first if first.depth > second.depth else second
	if first.is_front != second.is_front:
		if minf(height_of(from), height_of(to)) > SILHOUETTE_HEIGHT:
			(first if first.is_front else second).outlines.append(segment)
	elif (
		first.is_front
		and first.normal.dot(second.normal) < RIDGE_COSINE
		and minf(height_of(from), height_of(to)) > RIDGE_HEIGHT
	):
		later.ridges.append(segment)


func _mark_base(key: Vector4i, face: Face) -> void:
	var from := Vector2i(key.x, key.y)
	var to := Vector2i(key.z, key.w)
	if not face.is_front or height_of(from) > 0.0 or height_of(to) > 0.0:
		return
	var segment := PackedVector2Array([point_of(from), point_of(to)])
	var centre := (face.points[0] + face.points[1] + face.points[2]) / 3.0
	if centre.y < (segment[0].y + segment[1].y) / 2.0:
		face.bases.append(segment)


func _build_skirts() -> void:
	for cell in _cells:
		for side: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT]:
			if not _cut.has(cell + side):
				continue
			var along := Vector2i(1, 0) if side == Vector2i.DOWN else Vector2i(0, 1)
			var start := cell * RES + side * RES
			for index in RES:
				var from := start + along * index
				var to := from + along
				if height_of(from) <= 0.0 and height_of(to) <= 0.0:
					continue
				if not _skirts.has(cell):
					_skirts[cell] = []
				_skirts[cell].append(PackedVector2Array([
					point_of(from),
					point_of(to),
					point_of(to) + Vector2(0.0, height_of(to)),
					point_of(from) + Vector2(0.0, height_of(from)),
				]))
