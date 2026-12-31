class_name SurroundLayer
extends Node2D

const SPACING := 3
const FIRST_RING := 1
const FULL_RING := 6.0
const MAXIMUM_CHANCE := 880
const PICK_SALT := 71
const SHIFT_X_SALT := 72
const SHIFT_Y_SALT := 73
const SHIFT := Vector2(26.0, 12.0)
const BUSH_CHANCE := 0.55
const TREE_OFFSET := Vector2(0.0, 8.0)
const SIZE_VARIATIONS: Array[float] = [0.86, 1.0, 0.92, 1.06, 0.96]

@export var is_front := false

var positions: Array[Vector2i] = []

var _foliage: Array[Sprite2D] = []
var _tints: Array[Dictionary] = []
var _snow: Array[Sprite2D] = []


static func ring_of(cell: Vector2i, size: Vector2i) -> int:
	var outside := (-cell).max(cell - size + Vector2i.ONE).max(Vector2i.ZERO)
	return maxi(outside.x, outside.y)


static func is_front_side(cell: Vector2i, size: Vector2i) -> bool:
	return cell.x >= size.x or cell.y >= size.y


func clear() -> void:
	positions.clear()
	_foliage.clear()
	_tints.clear()
	_snow.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()


func cells_for(size: Vector2i, margin: int, is_taken: Callable) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(-margin, size.y + margin):
		for x in range(-margin, size.x + margin):
			var cell := Vector2i(x, y)
			var ring := ring_of(cell, size)
			if ring <= FIRST_RING or is_front_side(cell, size) != is_front:
				continue
			if posmod(x + 2 * y, SPACING) != 0 or is_taken.call(cell):
				continue
			var chance := clampf((ring - FIRST_RING) / FULL_RING, 0.0, 1.0) * MAXIMUM_CHANCE
			if is_front:
				chance *= BUSH_CHANCE
			if CellNoise.value(cell, PICK_SALT) < chance:
				cells.append(cell)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x + a.y < b.x + b.y)
	return cells


func add_bush(cell: Vector2i, texture: Texture2D, scale_factor: float) -> void:
	var sprite := _sprite(texture, scale_factor, cell)
	sprite.position = _spot(cell)
	add_child(sprite)
	_foliage.append(sprite)
	_tints.append({})
	positions.append(cell)


func add_tree(
	cell: Vector2i, trunk: Texture2D, canopy: Texture2D, snow: Texture2D, scale_factor: float,
	season_tints: Dictionary[String, Color] = {}
) -> void:
	var sprite := _sprite(trunk, scale_factor, cell)
	sprite.position = _spot(cell) + TREE_OFFSET
	var leaves := _layer(canopy)
	sprite.add_child(leaves)
	_foliage.append(leaves)
	_tints.append(season_tints)
	if snow != null:
		var cover := _layer(snow)
		cover.visible = false
		sprite.add_child(cover)
		_snow.append(cover)
	add_child(sprite)
	positions.append(cell)


func set_foliage(tint: SeasonTint) -> void:
	for index in _foliage.size():
		var overrides: Dictionary[String, Color] = {}
		overrides.assign(_tints[index])
		_foliage[index].self_modulate = tint.mix(overrides)


func get_foliage() -> Array[Sprite2D]:
	return _foliage


func set_snowy(is_snowy: bool) -> void:
	for sprite in _snow:
		sprite.visible = is_snowy


func _sprite(texture: Texture2D, scale_factor: float, cell: Vector2i) -> Sprite2D:
	var sprite := _layer(texture)
	var size := scale_factor * SIZE_VARIATIONS[CellNoise.value(cell) % SIZE_VARIATIONS.size()]
	sprite.scale = Vector2(size, size)
	return sprite


func _layer(texture: Texture2D) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
	return sprite


func _spot(cell: Vector2i) -> Vector2:
	var shift := Vector2(
		CellNoise.value(cell, SHIFT_X_SALT), CellNoise.value(cell, SHIFT_Y_SALT)
	) / CellNoise.RANGE * 2.0 - Vector2.ONE
	return GridProjection.cell_centre(cell) + shift * SHIFT
