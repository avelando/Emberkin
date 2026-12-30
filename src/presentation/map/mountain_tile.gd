class_name MountainTile
extends Node2D

const CELL_LENGTH := 71.5
const LIGHT := Vector3(-0.45, 0.6, 0.66)
const DARK_ROCK := Color("6d5f76")
const MID_ROCK := Color("ab9a98")
const LIT_ROCK := Color("e4d3bf")
const MOSS := Color("9fc47c")
const SNOW := Color("eef4ff")
const CREASE := Color(0.24, 0.17, 0.25, 0.14)
const CREASE_WIDTH := 1.2
const CRAG_COLUMNS := 4
const CRAG_ROWS := 2
const CRAG_SIZE := Vector2(96.0, 112.0)
const CRAG_FOOT := Vector2(48.0, 94.0)
const CRAG_SINK := 10.0
const CRAG_SCALES: Array[float] = [0.62, 0.95, 1.18, 1.26, 1.34]
const CRAG_SCALE_NOISE := 0.3
const CRAG_SALT := 43
const FACE_VARIATION := 0.09
const MOSS_SLOPE := 0.66
const MOSS_HEIGHT := 78.0
const MOSS_AMOUNT := 0.3
const SNOW_HEIGHT := 40.0
const PROP_COLUMNS := 5
const BOULDER_VARIANTS := 3
const TUFT_VARIANTS := 2
const PROP_SIZE := Vector2(64.0, 48.0)
const PROP_FOOT := Vector2(32.0, 40.0)
const PROP_STOPS: Array[float] = [0.2, 0.7]
const FRONT_SIDES: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT]
const BACK_SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT]
const PROP_SALT := 41
const FACE_SALT := 42

var cell: Vector2i
var shape: MountainShape
var rock_texture: Texture2D
var crags_texture: Texture2D
var props_texture: Texture2D
var ground_tint := Color.WHITE
var is_snowy := false


func setup(mountain: MountainShape, mountain_cell: Vector2i) -> void:
	shape = mountain
	cell = mountain_cell
	position = GridProjection.cell_centre(cell)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func summit_height() -> float:
	var highest := 0.0
	for x in MountainShape.STEPS + 1:
		for y in MountainShape.STEPS + 1:
			highest = maxf(highest, shape.height_of(cell * MountainShape.STEPS + Vector2i(x, y)))
	return highest


func _draw() -> void:
	if shape == null:
		return
	_draw_props(false)
	for step in MountainShape.STEPS * 2 - 1:
		for x in MountainShape.STEPS:
			var y := step - x
			if y >= 0 and y < MountainShape.STEPS:
				_draw_quad(cell * MountainShape.STEPS + Vector2i(x, y))
	_draw_crags()
	_draw_props(true)


func _draw_quad(corner: Vector2i) -> void:
	var vertices: Array[Vector2i] = [
		corner, corner + Vector2i(1, 0), corner + Vector2i(1, 1), corner + Vector2i(0, 1),
	]
	var heights: Array[float] = []
	for vertex in vertices:
		heights.append(shape.height_of(vertex))
	if absf(heights[0] - heights[2]) <= absf(heights[1] - heights[3]):
		_draw_face([vertices[0], vertices[1], vertices[2]])
		_draw_face([vertices[0], vertices[2], vertices[3]])
	else:
		_draw_face([vertices[0], vertices[1], vertices[3]])
		_draw_face([vertices[1], vertices[2], vertices[3]])


func _draw_face(vertices: Array[Vector2i]) -> void:
	var solid: Array[Vector3] = []
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var height := 0.0
	for vertex in vertices:
		var grid := shape.grid_of(vertex)
		var raised := shape.height_of(vertex)
		var screen := GridProjection.grid_to_screen(grid) - Vector2(0.0, raised)
		solid.append(Vector3(grid.x * CELL_LENGTH, grid.y * CELL_LENGTH, raised))
		points.append(screen - position)
		if rock_texture != null:
			uvs.append(screen / rock_texture.get_size())
		height += raised / vertices.size()
	var normal := (solid[1] - solid[0]).cross(solid[2] - solid[0]).normalized()
	if normal.z < 0.0:
		normal = -normal
	var color := _face_color(vertices[0] + vertices[1] + vertices[2], normal, height)
	draw_primitive(points, PackedColorArray([color, color, color]), uvs, rock_texture)
	for index in vertices.size():
		var next := (index + 1) % vertices.size()
		var is_base := shape.rank_of(vertices[index]) == 0 and shape.rank_of(vertices[next]) == 0
		if not is_base:
			draw_line(points[index], points[next], CREASE, CREASE_WIDTH, true)


func _face_color(key: Vector2i, normal: Vector3, height: float) -> Color:
	var light := clampf((normal.dot(LIGHT.normalized()) - 0.1) / 0.8, 0.0, 1.0)
	var color := (
		DARK_ROCK.lerp(MID_ROCK, light * 2.0) if light < 0.5
		else MID_ROCK.lerp(LIT_ROCK, light * 2.0 - 1.0)
	)
	var variation := float(CellNoise.value(key, FACE_SALT)) / CellNoise.RANGE - 0.5
	color = color.lightened(variation * FACE_VARIATION) if variation > 0.0 else color.darkened(-variation * FACE_VARIATION)
	if is_snowy:
		var cover := clampf(height / SNOW_HEIGHT, 0.0, 1.0) * smoothstep(0.35, 0.8, normal.z)
		return color.lerp(SNOW, cover)
	if normal.z > MOSS_SLOPE and height < MOSS_HEIGHT:
		return color.lerp(MOSS * ground_tint.lightened(0.5), MOSS_AMOUNT)
	return color


func crag_vertices() -> Array[Vector2i]:
	var vertices: Array[Vector2i] = []
	for x in MountainShape.STEPS:
		for y in MountainShape.STEPS:
			var vertex := cell * MountainShape.STEPS + Vector2i(x + 1, y + 1)
			if posmod(vertex.x + vertex.y, 2) != 0:
				continue
			if shape.rank_of(vertex) > 0:
				vertices.append(vertex)
			elif not shape.has_cell(cell + Vector2i.DOWN) and y == MountainShape.STEPS - 1:
				vertices.append(vertex)
			elif not shape.has_cell(cell + Vector2i.RIGHT) and x == MountainShape.STEPS - 1:
				vertices.append(vertex)
	vertices.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x + a.y < b.x + b.y)
	return vertices


func _draw_crags() -> void:
	if crags_texture == null:
		return
	var source := crags_texture.get_size() / Vector2(CRAG_COLUMNS, CRAG_ROWS)
	for vertex in crag_vertices():
		var choice := CellNoise.value(vertex, CRAG_SALT)
		var rank := mini(shape.rank_of(vertex), CRAG_SCALES.size() - 1)
		var size := CRAG_SCALES[rank] * (1.0 + (float(choice) / CellNoise.RANGE - 0.5) * CRAG_SCALE_NOISE)
		var foot := (
			GridProjection.grid_to_screen(shape.grid_of(vertex))
			- Vector2(0.0, shape.height_of(vertex) - CRAG_SINK) - position
		)
		draw_texture_rect_region(
			crags_texture,
			Rect2(foot - CRAG_FOOT * size, CRAG_SIZE * size),
			Rect2(source * Vector2(choice % CRAG_COLUMNS, int(is_snowy)), source)
		)


func _draw_props(in_front: bool) -> void:
	if props_texture == null:
		return
	for side in FRONT_SIDES if in_front else BACK_SIDES:
		if shape.has_cell(cell + side):
			continue
		var middle := Vector2(cell) + Vector2(0.5, 0.5) + Vector2(side) * 0.45
		var along := Vector2(side.y, side.x).abs()
		for index in PROP_STOPS.size():
			var key := cell * 4 + side * (index + 1)
			var choice := CellNoise.value(key, PROP_SALT)
			var spot := middle + along * (PROP_STOPS[index] - 0.5)
			var foot := GridProjection.grid_to_screen(spot) - position
			if choice % 3 != 0:
				_draw_prop(choice % BOULDER_VARIANTS, foot, Color.WHITE)
			if choice % 2 == 0:
				_draw_prop(BOULDER_VARIANTS + choice % TUFT_VARIANTS, foot + Vector2(0.0, 4.0), ground_tint)


func _draw_prop(column: int, foot: Vector2, tint: Color) -> void:
	var source := Vector2(props_texture.get_width() / float(PROP_COLUMNS), props_texture.get_height())
	draw_texture_rect_region(
		props_texture,
		Rect2(foot - PROP_FOOT, PROP_SIZE),
		Rect2(Vector2(source.x * column, 0.0), source),
		tint
	)
