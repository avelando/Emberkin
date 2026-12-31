class_name VillagerMotor
extends RefCounted

enum Step { IDLE, MOVING, ARRIVED, BLOCKED }

const CURVE_SAMPLES := 4
const SEGMENT_SAMPLE := 0.1
const EPSILON := 0.0001

var position := Vector2.ZERO
var heading := Vector2(1.0, 0.0)

var _route := PackedVector2Array()
var _next := 0
var _is_guided := false


static func cell_point(cell: Vector2i) -> Vector2:
	return Vector2(cell) + GridProjection.CELL_CENTRE


func cell() -> Vector2i:
	return Vector2i(position.floor())


func place(at: Vector2i) -> void:
	position = cell_point(at)
	stop()


func stop() -> void:
	_route.clear()
	_next = 0
	_is_guided = false


func is_moving() -> bool:
	return _next < _route.size()


func follow(path: Array[Vector2i], navigation: VillageNavigation, corner_radius: float, clearance: float) -> void:
	stop()
	if path.is_empty():
		return
	var points := PackedVector2Array([position])
	var first := 0
	if path.size() > 1 and _is_clear(position, cell_point(path[1]), navigation, clearance):
		first = 1
	for index in range(first, path.size()):
		points.append(cell_point(path[index]))
	_route = _rounded(points, corner_radius)
	_next = 1


func follow_points(points: PackedVector2Array) -> void:
	stop()
	_route = PackedVector2Array([position])
	_route.append_array(points)
	_next = 1
	_is_guided = true


func route_is_open(navigation: VillageNavigation) -> bool:
	if _is_guided:
		return true
	for index in range(_next, _route.size()):
		if not navigation.is_walkable(Vector2i(_route[index].floor())):
			return false
	return true


func advance(distance: float, navigation: VillageNavigation) -> Step:
	if not is_moving():
		return Step.IDLE
	var remaining := distance
	while remaining > 0.0 and _next < _route.size():
		var target := _route[_next]
		var offset := target - position
		var length := offset.length()
		var candidate := target if length <= remaining else position + offset * (remaining / length)
		var candidate_cell := Vector2i(candidate.floor())
		if not _is_guided and candidate_cell != cell() and not navigation.is_walkable(candidate_cell):
			stop()
			return Step.BLOCKED
		if length > EPSILON:
			heading = offset / length
		position = candidate
		if length <= remaining:
			_next += 1
		remaining -= length
	if _next >= _route.size():
		stop()
		return Step.ARRIVED
	return Step.MOVING


func _is_clear(from: Vector2, to: Vector2, navigation: VillageNavigation, clearance: float) -> bool:
	var offset := to - from
	var side := offset.orthogonal().normalized() * clearance
	var samples := maxi(1, ceili(offset.length() / SEGMENT_SAMPLE))
	for index in samples + 1:
		var point := from + offset * (float(index) / float(samples))
		for probe: Vector2 in [point, point + side, point - side]:
			if not navigation.is_walkable(Vector2i(probe.floor())):
				return false
	return true


func _rounded(points: PackedVector2Array, radius: float) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var result := PackedVector2Array([points[0]])
	for index in range(1, points.size() - 1):
		var corner := points[index]
		var incoming := points[index - 1] - corner
		var outgoing := points[index + 1] - corner
		if index == 1 or absf(incoming.normalized().cross(outgoing.normalized())) < EPSILON:
			result.append(corner)
			continue
		var start := corner + incoming.limit_length(radius)
		var end := corner + outgoing.limit_length(radius)
		for sample in CURVE_SAMPLES + 1:
			var weight := float(sample) / float(CURVE_SAMPLES)
			result.append(start.lerp(corner, weight).lerp(corner.lerp(end, weight), weight))
	result.append(points[points.size() - 1])
	return result
