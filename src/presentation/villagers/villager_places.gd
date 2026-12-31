class_name VillagerPlaces
extends RefCounted

const NOWHERE := Vector2i(-1, -1)
const SHARED_SPOT := -1
const RANDOM_ATTEMPTS := 24
const HIDDEN_SIDE_PENALTY := 1000
const SIDE_PENALTY := 400
const CROWD_PENALTY := 20

var navigation: VillageNavigation

var _size: Vector2i
var _rng: RandomNumberGenerator
var _arrivals: Array[Vector2i] = []
var _claims: Dictionary[Vector2i, int] = {}
var _claimed_by: Dictionary[int, Vector2i] = {}
var _spots: Dictionary[int, Vector2i] = {}


func _init(village_navigation: VillageNavigation, map_size: Vector2i, rng: RandomNumberGenerator) -> void:
	navigation = village_navigation
	_size = map_size
	_rng = rng


func set_arrival_cells(cells: Array[Vector2i]) -> void:
	_arrivals = cells


func clear() -> void:
	_claims.clear()
	_claimed_by.clear()
	_spots.clear()


func claim_task(villager_id: int, task: VillagerTask) -> void:
	if task.visit == null:
		claim(villager_id, task.goal)
		return
	release(villager_id)
	if task.visit.spot != SHARED_SPOT:
		_spots[villager_id] = Vector2i(task.visit.building_id, task.visit.spot)


func is_spot_free(building_id: int, spot: int, villager_id: int) -> bool:
	var holder: Variant = _spots.find_key(Vector2i(building_id, spot))
	return holder == null or holder == villager_id


func claim(villager_id: int, cell: Vector2i) -> void:
	release(villager_id)
	_claims[cell] = villager_id
	_claimed_by[villager_id] = cell


func release(villager_id: int) -> void:
	_spots.erase(villager_id)
	if not _claimed_by.has(villager_id):
		return
	var cell := _claimed_by[villager_id]
	if _claims.get(cell, villager_id) == villager_id:
		_claims.erase(cell)
	_claimed_by.erase(villager_id)


func is_usable(cell: Vector2i) -> bool:
	return navigation.is_open_ground(cell)


func is_free(cell: Vector2i, villager_id: int) -> bool:
	return is_usable(cell) and _claims.get(cell, villager_id) == villager_id


func around(rect: Rect2i, distance: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var outer := rect.grow(distance)
	for x in range(outer.position.x, outer.end.x):
		cells.append(Vector2i(x, outer.position.y))
		cells.append(Vector2i(x, outer.end.y - 1))
	for y in range(outer.position.y + 1, outer.end.y - 1):
		cells.append(Vector2i(outer.position.x, y))
		cells.append(Vector2i(outer.end.x - 1, y))
	return cells


func pick_beside(rect: Rect2i, villager_id: int, from: Vector2i, first_ring: int, last_ring: int, jitter: int) -> Vector2i:
	for distance in range(first_ring, last_ring + 1):
		var best := NOWHERE
		var best_score := 0
		for cell in around(rect, distance):
			if not is_free(cell, villager_id):
				continue
			var score := (cell - from).length_squared() + _side_penalty(rect, cell) + _crowding(cell, villager_id) * CROWD_PENALTY + _rng.randi_range(0, jitter)
			if best == NOWHERE or score < best_score:
				best = cell
				best_score = score
		if best != NOWHERE:
			return best
	return NOWHERE


func random_near(centre: Vector2i, radius: int, villager_id: int) -> Vector2i:
	var fallback := NOWHERE
	for attempt in RANDOM_ATTEMPTS:
		var cell := centre + Vector2i(_rng.randi_range(-radius, radius), _rng.randi_range(-radius, radius))
		if is_free(cell, villager_id):
			if _crowding(cell, villager_id) == 0:
				return cell
			fallback = cell
	return fallback if fallback != NOWHERE else nearest_free(centre, villager_id)


func nearest_free(centre: Vector2i, villager_id: int) -> Vector2i:
	if is_free(centre, villager_id):
		return centre
	for distance in range(1, maxi(_size.x, _size.y)):
		var best := NOWHERE
		for cell in around(Rect2i(centre, Vector2i.ONE), distance):
			if is_free(cell, villager_id) and (best == NOWHERE or (cell - centre).length_squared() < (best - centre).length_squared()):
				best = cell
		if best != NOWHERE:
			return best
	return navigation.nearest_walkable(centre)


func arrival_cell(villager_id: int) -> Vector2i:
	var candidates: Array[Vector2i] = []
	var edge := around(Rect2i(Vector2i.ONE, _size - Vector2i.ONE * 2), 1)
	for cell in edge if _arrivals.is_empty() else _arrivals:
		if is_free(cell, villager_id):
			candidates.append(cell)
	if candidates.is_empty():
		return nearest_free(Vector2i.ZERO, villager_id)
	return candidates[_rng.randi_range(0, candidates.size() - 1)]


func _crowding(cell: Vector2i, villager_id: int) -> int:
	var neighbours := 0
	for x in range(cell.x - 1, cell.x + 2):
		for y in range(cell.y - 1, cell.y + 2):
			if _claims.get(Vector2i(x, y), villager_id) != villager_id:
				neighbours += 1
	return neighbours


func count_claims(rect: Rect2i) -> int:
	var total := 0
	for cell in _claims:
		total += int(rect.has_point(cell))
	return total


func _side_penalty(rect: Rect2i, cell: Vector2i) -> int:
	if cell.x < rect.position.x or cell.y < rect.position.y:
		return HIDDEN_SIDE_PENALTY if cell.x < rect.end.x and cell.y < rect.end.y else SIDE_PENALTY
	return 0
