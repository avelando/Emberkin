class_name RippleLayer
extends Node2D

const VARIANTS := 2
const PIECE_SIZE := Vector2(96.0, 40.0)
const SCATTER := Vector2(8.0, 3.0)
const SHIFT_X_SALT := 5
const SHIFT_Y_SALT := 6

@export var phase := 0.0
@export var parity := 0
@export var period_seconds := 5.0
@export var drift := Vector2(7.0, 2.0)
@export_range(0.0, 1.0) var minimum_opacity := 0.15
@export_range(0.0, 1.0) var maximum_opacity := 0.7

var cells: Array[Vector2i] = []

var _texture: Texture2D
var _elapsed := 0.0


func _ready() -> void:
	set_process(not cells.is_empty())


func _process(delta: float) -> void:
	advance(delta)


func show_ripples(water_cells: Array[Vector2i], texture: Texture2D) -> void:
	_texture = texture
	cells.clear()
	if texture != null:
		for cell in water_cells:
			if posmod(cell.x + cell.y, VARIANTS) == parity:
				cells.append(cell)
	set_process(not cells.is_empty())
	advance(0.0)
	queue_redraw()


func advance(delta: float) -> void:
	_elapsed = fmod(_elapsed + delta, period_seconds)
	var angle := (_elapsed / period_seconds + phase) * TAU
	position = Vector2(sin(angle), sin(angle * 2.0)) * drift
	self_modulate.a = lerpf(minimum_opacity, maximum_opacity, (cos(angle) + 1.0) / 2.0)


func _draw() -> void:
	if _texture == null:
		return
	var source := Vector2(_texture.get_width() / float(VARIANTS), _texture.get_height())
	for cell in cells:
		var variant := CellNoise.value(cell) % VARIANTS
		var shift := Vector2(
			CellNoise.value(cell, SHIFT_X_SALT), CellNoise.value(cell, SHIFT_Y_SALT)
		) / CellNoise.RANGE * 2.0 - Vector2.ONE
		draw_texture_rect_region(
			_texture,
			Rect2(GridProjection.cell_centre(cell) + shift * SCATTER - PIECE_SIZE / 2.0, PIECE_SIZE),
			Rect2(Vector2(source.x * variant, 0.0), source)
		)
