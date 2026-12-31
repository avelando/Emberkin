class_name MountainTile
extends Node2D

const SHADOW_ROCK := Color("7f6f8a")
const MID_ROCK := Color("b4a3a2")
const LIT_ROCK := Color("e3d2bd")
const CREST_ROCK := Color("f1e3cd")
const EARTH := Color("b59c7e")
const SNOW_SHADE := Color("b9cbe6")
const SNOW := Color("f4f8ff")
const OUTLINE := Color("5e4a66")
const RIDGE := Color(0.95, 0.89, 0.82, 0.34)
const BASE := Color(0.36, 0.28, 0.33, 0.55)
const OUTLINE_WIDTH := 2.2
const RIDGE_WIDTH := 1.6
const LIGHT_FLOOR := 0.18
const LIGHT_SPAN := 0.7
const CREST_HEIGHT := 150.0
const CREST_AMOUNT := 0.55
const EARTH_HEIGHT := 18.0
const EARTH_AMOUNT := 0.45
const SNOW_FROM := 12.0
const SNOW_TO := 58.0
const LEDGE_COLUMNS := 2
const LEDGE_ROWS := 2
const LEDGE_SIZE := Vector2(96.0, 32.0)
const LEDGE_DENSITY := 120
const LEDGE_HEIGHT := 24.0
const LEDGE_SALT := 43

var cell: Vector2i
var shape: MountainShape
var rock_texture: Texture2D
var ledge_texture: Texture2D
var is_snowy := false


func setup(mountain: MountainShape, mountain_cell: Vector2i) -> void:
	shape = mountain
	cell = mountain_cell
	position = GridProjection.cell_centre(cell)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func summit_height() -> float:
	var highest := 0.0
	for x in MountainShape.RES + 1:
		for y in MountainShape.RES + 1:
			highest = maxf(highest, shape.height_of(cell * MountainShape.RES + Vector2i(x, y)))
	return highest


func face_color(light: float, height: float, normal: Vector3) -> Color:
	var shade := clampf((light - LIGHT_FLOOR) / LIGHT_SPAN, 0.0, 1.0)
	var color := (
		SHADOW_ROCK.lerp(MID_ROCK, shade * 2.0) if shade < 0.5
		else MID_ROCK.lerp(LIT_ROCK, shade * 2.0 - 1.0)
	)
	color = color.lerp(CREST_ROCK, clampf(height / CREST_HEIGHT, 0.0, 1.0) * shade * CREST_AMOUNT)
	color = color.lerp(EARTH, clampf(1.0 - height / EARTH_HEIGHT, 0.0, 1.0) * EARTH_AMOUNT)
	if not is_snowy:
		return color
	var cover := smoothstep(SNOW_FROM, SNOW_TO, height) * smoothstep(0.3, 0.75, normal.z)
	return color.lerp(SNOW_SHADE.lerp(SNOW, shade), maxf(cover, 0.25))


func _draw() -> void:
	if shape == null:
		return
	draw_set_transform(-position)
	for face: MountainShape.Face in shape.faces_of(cell):
		if face.is_front:
			_draw_face(face)
	for skirt: PackedVector2Array in shape.skirts_of(cell):
		_draw_skirt(skirt)
	_draw_ledge()
	draw_set_transform(Vector2.ZERO)


func _draw_face(face: MountainShape.Face) -> void:
	var colors := PackedColorArray()
	for index in face.lights.size():
		colors.append(face_color(face.lights[index], face.heights[index], face.normal))
	draw_primitive(face.points, colors, _uvs(face.points), rock_texture)
	for base in face.bases:
		draw_line(base[0], base[1], BASE, OUTLINE_WIDTH, true)
	for ridge in face.ridges:
		draw_line(ridge[0], ridge[1], RIDGE, RIDGE_WIDTH, true)
	for outline in face.outlines:
		draw_line(outline[0], outline[1], OUTLINE, OUTLINE_WIDTH, true)


func _draw_skirt(skirt: PackedVector2Array) -> void:
	var color := face_color(LIGHT_FLOOR + LIGHT_SPAN * 0.2, EARTH_HEIGHT, Vector3.RIGHT)
	var uvs := _uvs(skirt)
	for corners: PackedInt32Array in [PackedInt32Array([0, 1, 2]), PackedInt32Array([0, 2, 3])]:
		var points := PackedVector2Array()
		var part := PackedVector2Array()
		for index in corners:
			points.append(skirt[index])
			if not uvs.is_empty():
				part.append(uvs[index])
		draw_primitive(points, PackedColorArray([color, color, color]), part, rock_texture)
	draw_line(skirt[0], skirt[1], OUTLINE, OUTLINE_WIDTH, true)


func _uvs(points: PackedVector2Array) -> PackedVector2Array:
	var uvs := PackedVector2Array()
	if rock_texture != null:
		for point in points:
			uvs.append(point / rock_texture.get_size())
	return uvs


func _draw_ledge() -> void:
	var choice := CellNoise.value(cell, LEDGE_SALT)
	if ledge_texture == null or choice >= LEDGE_DENSITY:
		return
	var vertex := cell * MountainShape.RES + Vector2i(MountainShape.RES, MountainShape.RES) / 2
	if shape.height_of(vertex) < LEDGE_HEIGHT:
		return
	var source := ledge_texture.get_size() / Vector2(LEDGE_COLUMNS, LEDGE_ROWS)
	draw_texture_rect_region(
		ledge_texture,
		Rect2(shape.point_of(vertex) - LEDGE_SIZE / 2.0, LEDGE_SIZE),
		Rect2(source * Vector2(choice % LEDGE_COLUMNS, int(is_snowy)), source)
	)
