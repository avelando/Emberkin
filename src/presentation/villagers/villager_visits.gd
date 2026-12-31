class_name VillagerVisits
extends RefCounted

const OUTSIDE_REACH := 2
const OUTSIDE_MARGIN := 0.5
const NO_SPOT := -1
const DELIVERY_SPOTS := 100
const DELIVERY_OFFSETS: Array[float] = [0.0, -0.8, 0.8]

var _world: VillagerWorld
var _places: VillagerPlaces
var _rng: RandomNumberGenerator


func _init(world: VillagerWorld, places: VillagerPlaces, rng: RandomNumberGenerator) -> void:
	_world = world
	_places = places
	_rng = rng


func pick_work(building: BuildingState, villager_id: int) -> VillagerVisit:
	var level := _level_of(building)
	if level == null:
		return null
	var spot := _free_spot(building, level.work_points.size(), 0, villager_id)
	return _create(building, spot, level.work_points[spot]) if spot != NO_SPOT else null


func pick_bed(building: BuildingState, villager_id: int) -> VillagerVisit:
	var level := _level_of(building)
	if level == null:
		return null
	var spot := _free_spot(building, level.rest_points.size(), 0, villager_id)
	if spot == NO_SPOT:
		return null
	var bed := level.rest_points[spot]
	var visit := _create(building, spot, bed["point"])
	if visit != null:
		visit.height = bed["height"]
		visit.feet = Vector2(bed["feet"])
	return visit


func pick_delivery(building: BuildingState, villager_id: int) -> VillagerVisit:
	var level := _level_of(building)
	if level == null or level.door_point == Vector2.ZERO:
		return null
	var spot := _free_spot(building, DELIVERY_OFFSETS.size(), DELIVERY_SPOTS, villager_id)
	if spot == NO_SPOT:
		return null
	var offset := DELIVERY_OFFSETS[spot - DELIVERY_SPOTS]
	return _create(building, spot, level.door_point + Vector2(offset, 0.0))


func find_outside(building: BuildingState, entrance: Vector2) -> Vector2i:
	var rect := _world.rect_of(building)
	var local := entrance - Vector2(rect.position)
	var faces_right := rect.size.x - local.x < rect.size.y - local.y
	var along := Vector2i.DOWN if faces_right else Vector2i.RIGHT
	var beyond := Vector2(rect.size.x + OUTSIDE_MARGIN, local.y) if faces_right else Vector2(local.x, rect.size.y + OUTSIDE_MARGIN)
	var first := rect.position + Vector2i(beyond.floor())
	for distance in OUTSIDE_REACH + 1:
		for cell: Vector2i in [first + along * distance, first - along * distance]:
			if _places.is_usable(cell):
				return cell
	return VillagerPlaces.NOWHERE


func _level_of(building: BuildingState) -> BuildingLevelDefinition:
	if building == null or building.level == 0:
		return null
	return _world.catalog.get_building(building.definition_id).get_level(building.level)


func _free_spot(building: BuildingState, count: int, first: int, villager_id: int) -> int:
	var free: Array[int] = []
	for spot in range(first, first + count):
		if _places.is_spot_free(building.id, spot, villager_id):
			free.append(spot)
	return free[_rng.randi_range(0, free.size() - 1)] if not free.is_empty() else NO_SPOT


func _create(building: BuildingState, spot: int, local_point: Vector2) -> VillagerVisit:
	var rect := _world.rect_of(building)
	var visit := VillagerVisit.new()
	visit.building_id = building.id
	visit.spot = spot
	visit.point = Vector2(rect.position) + local_point
	visit.entrance = Vector2(rect.position) + _entrance_to(building, local_point)
	visit.outside = find_outside(building, visit.entrance)
	return visit if visit.outside != VillagerPlaces.NOWHERE else null


func _entrance_to(building: BuildingState, local_point: Vector2) -> Vector2:
	var footprint := _world.rect_of(building).size
	var gate := BuildingArt.gate_of(building.definition_id, building.level, footprint)
	if gate != Vector2.ZERO:
		return gate
	var walls := BuildingArt.front_rect_of(building.definition_id, building.level, footprint)
	var level := _level_of(building)
	if building.id != _world.campfire_id and walls.has_point(local_point):
		return level.door_point
	if footprint.x - local_point.x < footprint.y - local_point.y:
		return Vector2(footprint.x, local_point.y)
	return Vector2(local_point.x, footprint.y)
