class_name VillagerVisit
extends RefCounted

var building_id := -1
var spot := 0
var point := Vector2.ZERO
var entrance := Vector2.ZERO
var outside := Vector2i.ZERO
var height := 0.0
var feet := Vector2.ZERO


func way_in() -> PackedVector2Array:
	return PackedVector2Array([entrance, _corner(), point])


func way_out(from: Vector2, cell: Vector2i) -> PackedVector2Array:
	var points := PackedVector2Array([entrance, VillagerMotor.cell_point(cell)])
	if from.distance_squared_to(entrance) > _corner().distance_squared_to(entrance):
		points.insert(0, _corner())
	return points


func way_across(next: VillagerVisit) -> PackedVector2Array:
	return PackedVector2Array([_corner(), next._corner(), next.point])


func _corner() -> Vector2:
	return Vector2(entrance.x, point.y)
