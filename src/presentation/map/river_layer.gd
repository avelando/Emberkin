class_name RiverLayer
extends Node2D

const WALL_HEIGHT := 15.0
const WALL_LENGTH := 128.0
const FRINGE_LENGTH := 170.0
const SHALLOW := Color(0.66, 0.88, 0.9, 0.42)
const SHALLOW_WIDTH := 15.0
const FOAM := Color(0.93, 0.98, 1.0, 0.75)
const FOAM_WIDTH := 2.4
const RIM := Color(0.42, 0.29, 0.22, 0.85)
const RIM_WIDTH := 3.0
const FAR_BANK := -0.12

@export var is_fringe := false
@export var fringe_on_land := 6.0
@export var fringe_on_water := 9.0
@export var has_body := true
@export var has_banks := true

var shape: RiverShape
var bounds := Rect2()
var clip := Rect2()

var _texture: Texture2D
var _wall_texture: Texture2D
var _fallback_color := Color.WHITE


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func show_river(
	river: RiverShape,
	texture: Texture2D,
	wall_texture: Texture2D = null,
	fallback_color: Color = Color.WHITE
) -> void:
	shape = river
	_texture = texture
	_wall_texture = wall_texture
	_fallback_color = fallback_color
	queue_redraw()


func get_texture() -> Texture2D:
	return _texture


static func to_screen(points: PackedVector2Array) -> PackedVector2Array:
	var screen := PackedVector2Array()
	for point in points:
		screen.append(GridProjection.grid_to_screen(point))
	return screen


static func runs_within(points: PackedVector2Array, area: Rect2) -> Array[PackedVector2Array]:
	if not area.has_area():
		return [points]
	var runs: Array[PackedVector2Array] = []
	var run := PackedVector2Array()
	for point in points:
		if area.has_point(point):
			run.append(point)
			continue
		if run.size() > 1:
			runs.append(run)
		run = PackedVector2Array()
	if run.size() > 1:
		runs.append(run)
	return runs


static func clipped(body: PackedVector2Array, area: Rect2) -> Array[PackedVector2Array]:
	if not area.has_area():
		return [body]
	return Geometry2D.intersect_polygons(body, PackedVector2Array([
		area.position, Vector2(area.end.x, area.position.y),
		area.end, Vector2(area.position.x, area.end.y),
	]))


static func water_side(from: Vector2, to: Vector2) -> Vector2:
	return (to - from).orthogonal().normalized() * -1.0


func _draw() -> void:
	if shape == null:
		return
	if is_fringe:
		_draw_fringes()
		return
	if has_body:
		_draw_bodies()
	if not has_banks:
		return
	var walls := TriangleBatch.new()
	var foam := PackedVector2Array()
	var rim := PackedVector2Array()
	for shore in shape.shores:
		var points := to_screen(shore)
		draw_polyline(points, SHALLOW, SHALLOW_WIDTH, true)
		_add_banks(points, walls, foam, rim)
	if _wall_texture != null:
		walls.draw(self, _wall_texture)
	if not foam.is_empty():
		draw_multiline(foam, FOAM, FOAM_WIDTH, true)
		draw_multiline(rim, RIM, RIM_WIDTH, true)


func _draw_bodies() -> void:
	if _texture == null:
		for body in shape.bodies:
			draw_colored_polygon(to_screen(body), _fallback_color)
		return
	var batch := TriangleBatch.new()
	for body in shape.bodies:
		for piece in clipped(body, clip):
			var points := to_screen(piece)
			var uvs := PackedVector2Array()
			for point in points:
				uvs.append(point / _texture.get_size())
			batch.add_polygon(points, uvs)
	batch.draw(self, _texture)


func _add_banks(
	points: PackedVector2Array,
	walls: TriangleBatch,
	foam: PackedVector2Array,
	rim: PackedVector2Array
) -> void:
	var length := 0.0
	for index in points.size() - 1:
		var from := points[index]
		var to := points[index + 1]
		var next_length := length + from.distance_to(to)
		var water := water_side(from, to)
		if water.y > -FAR_BANK and _wall_texture != null:
			var drop := Vector2(0.0, WALL_HEIGHT * smoothstep(0.0, 0.6, water.y))
			walls.add_quad(
				PackedVector2Array([from, to, to + drop, from + drop]),
				_strip_uvs(length / WALL_LENGTH, next_length / WALL_LENGTH)
			)
			foam.append_array(PackedVector2Array([from + drop, to + drop]))
		else:
			foam.append_array(PackedVector2Array([from + water * FOAM_WIDTH, to + water * FOAM_WIDTH]))
		rim.append_array(PackedVector2Array([from, to]))
		length = next_length


func _draw_fringes() -> void:
	if _texture == null:
		return
	var batch := TriangleBatch.new()
	for shore in shape.shores:
		for run in runs_within(shore, bounds):
			_add_fringe(to_screen(run), batch)
	batch.draw(self, _texture)


func _add_fringe(points: PackedVector2Array, batch: TriangleBatch) -> void:
	var sides := PackedVector2Array()
	for index in points.size():
		var from := points[maxi(index - 1, 0)]
		var to := points[mini(index + 1, points.size() - 1)]
		sides.append(water_side(from, to))
	var length := 0.0
	for index in points.size() - 1:
		var next_length := length + points[index].distance_to(points[index + 1])
		batch.add_quad(
			PackedVector2Array([
				points[index] - sides[index] * fringe_on_land,
				points[index + 1] - sides[index + 1] * fringe_on_land,
				points[index + 1] + sides[index + 1] * fringe_on_water,
				points[index] + sides[index] * fringe_on_water,
			]),
			_strip_uvs(length / FRINGE_LENGTH, next_length / FRINGE_LENGTH)
		)
		length = next_length


func _strip_uvs(from: float, to: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(from, 0.0), Vector2(to, 0.0), Vector2(to, 1.0), Vector2(from, 1.0),
	])
