class_name StagePlan
extends RefCounted

const PART_PATH := "res://assets/world/stage/%s%s.svg"
const WINTER_ENDING := "_winter"
const ORIGIN := Vector2(-68.0, -180.0)
const INSET := 0.35
const FENCE_SPAN := 1.1
const WALL := 116.0

var texture: Texture2D
var part: String
var at := Vector2.ZERO
var lift := 0.0
var scale := 1.0
var is_mirrored := false
var is_front := false
var sort_offset := Vector2.ZERO


static func cells_along(footprint: Vector2i) -> int:
	return maxi(footprint.x - 1, 1)


static func compose(stage: String, footprint: Vector2i, winter: bool) -> Array[StagePlan]:
	var parts: Array[StagePlan] = []
	match stage:
		"lot":
			_lot(parts, footprint)
		"foundation":
			_foundation(parts, footprint)
		"frame":
			_frame(parts, footprint)
		"scaffold":
			_scaffold(parts, footprint)
	for placed in parts:
		placed.texture = BuildingArt.texture_at(_path_of(placed.part, winter))
	return parts


static func fence(runs: Array[Vector4], winter: bool) -> Array[StagePlan]:
	var parts: Array[StagePlan] = []
	for run in runs:
		var from := Vector2(run.x, run.y)
		var along := Vector2(run.z, run.w) - from
		var count := maxi(roundi(along.length() / FENCE_SPAN), 1)
		var step := along / count
		for index in range(count - 1, -1, -1):
			_add(parts, "fence", from + step * index, true, step.length(), is_zero_approx(step.x))
			parts[-1].sort_offset = step / 2.0
	for placed in parts:
		placed.texture = BuildingArt.texture_at(_path_of(placed.part, winter))
	return parts


static func _path_of(name: String, winter: bool) -> String:
	var seasonal := PART_PATH % [name, WINTER_ENDING if winter else ""]
	return seasonal if ResourceLoader.exists(seasonal) else PART_PATH % [name, ""]


static func _step(footprint: Vector2i) -> float:
	return (footprint.x - INSET * 2.0) / cells_along(footprint)


static func _point(footprint: Vector2i, u: float, v: float) -> Vector2:
	return Vector2(footprint.x - u, footprint.y - v)


static func _add(
	parts: Array[StagePlan], name: String, spot: Vector2, front: bool,
	part_scale: float = 1.0, mirrored: bool = false, lift: float = 0.0
) -> void:
	var placed := StagePlan.new()
	placed.part = name
	placed.at = spot
	placed.is_front = front
	placed.scale = part_scale
	placed.is_mirrored = mirrored
	placed.lift = lift
	parts.append(placed)


static func _ground(parts: Array[StagePlan], name: String, footprint: Vector2i) -> void:
	var step := _step(footprint)
	var count := cells_along(footprint)
	for u in range(count - 1, -1, -1):
		for v in range(count - 1, -1, -1):
			_add(parts, name, _point(footprint, INSET + u * step, INSET + v * step), false, step)


static func _edges(
	parts: Array[StagePlan], name: String, footprint: Vector2i, far: bool, lift: float = 0.0
) -> void:
	var step := _step(footprint)
	var fixed := footprint.x - INSET if far else INSET
	for index in range(cells_along(footprint) - 1, -1, -1):
		var along := INSET + index * step
		_add(parts, name, _point(footprint, along, fixed), not far, step, false, lift)
		_add(parts, name, _point(footprint, fixed, along), not far, step, true, lift)


static func _posts(parts: Array[StagePlan], name: String, footprint: Vector2i, far: bool) -> void:
	var step := _step(footprint)
	var fixed := footprint.x - INSET if far else INSET
	for index in range(cells_along(footprint), -1, -1):
		var along := INSET + index * step
		_add(parts, name, _point(footprint, along, fixed), not far)
		if not is_equal_approx(along, fixed):
			_add(parts, name, _point(footprint, fixed, along), not far)


static func _lot(parts: Array[StagePlan], footprint: Vector2i) -> void:
	var low := INSET
	var high := footprint.x - INSET
	_ground(parts, "lot_cell", footprint)
	_edges(parts, "lot_string", footprint, true)
	_add(parts, "stones", _point(footprint, high - 1.2, high - 1.3), false)
	_edges(parts, "lot_string", footprint, false)
	for corner: Vector2 in [Vector2(high, high), Vector2(low, high), Vector2(high, low), Vector2(low, low)]:
		_add(parts, "stake", _point(footprint, corner.x, corner.y), corner.x == low or corner.y == low)
	_add(parts, "logs", _point(footprint, low + 0.2, low + 0.15), true)


static func _foundation(parts: Array[StagePlan], footprint: Vector2i) -> void:
	_ground(parts, "foundation_cell", footprint)
	_edges(parts, "foundation_edge", footprint, false)
	_add(parts, "logs", _point(footprint, 0.1, 0.0), true)


static func _frame(parts: Array[StagePlan], footprint: Vector2i) -> void:
	_ground(parts, "floor_cell", footprint)
	for far: bool in [true, false]:
		_edges(parts, "frame_brace", footprint, far)
		_posts(parts, "frame_post", footprint, far)
		_edges(parts, "frame_beam", footprint, far, WALL)


static func _scaffold(parts: Array[StagePlan], footprint: Vector2i) -> void:
	_posts(parts, "scaffold_post", footprint, false)
	_edges(parts, "scaffold_bay", footprint, false)
	_add(parts, "ladder", _point(footprint, INSET + 0.1, 0.0), true)
	_add(parts, "logs", _point(footprint, footprint.x - 1.2, 0.0), true)
