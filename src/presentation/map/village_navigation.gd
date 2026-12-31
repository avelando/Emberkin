class_name VillageNavigation
extends RefCounted

signal changed

const PERMILLE := 1000.0
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var _catalog: GameCatalog
var _region: Rect2i
var _grid := AStarGrid2D.new()
var _blockers: Dictionary[Vector2i, int] = {}
var _buildings: Dictionary[int, Rect2i] = {}
var _trees: Dictionary[Vector2i, bool] = {}
var _roads: Dictionary[Vector2i, float] = {}
var _areas: Dictionary[Vector2i, int] = {}
var _largest_area := 0
var _fastest := PERMILLE
var _are_areas_stale := true


func _init(map: MapDefinition, catalog: GameCatalog) -> void:
	_catalog = catalog
	_region = Rect2i(Vector2i.ZERO, map.size)
	_grid.region = _region
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for road in catalog.roads:
		_fastest = maxf(_fastest, road.speed_permille)
	_grid.fill_weight_scale_region(_region, _fastest / PERMILLE)
	for cell in map.get_impassable_cells():
		_change_blockers(cell, 1)
	for cell in map.tree_cells:
		_trees[cell] = true
		_change_blockers(cell, 1)


func sync(state: VillageState) -> bool:
	var buildings_changed := _apply_buildings(state.buildings)
	var trees_changed := _apply_trees(state.trees)
	var roads_changed := _apply_roads(state.roads)
	return _announce(buildings_changed or trees_changed or roads_changed)


func sync_buildings(buildings: Array[BuildingState]) -> bool:
	return _announce(_apply_buildings(buildings))


func is_walkable(cell: Vector2i) -> bool:
	return _region.has_point(cell) and not _grid.is_point_solid(cell)


func are_connected(from: Vector2i, to: Vector2i) -> bool:
	_update_areas()
	return _areas.has(from) and _areas.get(from) == _areas.get(to)


func is_open_ground(cell: Vector2i) -> bool:
	_update_areas()
	return _areas.get(cell, -1) == _largest_area


func direct_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if not is_walkable(from) or not is_walkable(to):
		return []
	return _grid.get_id_path(from, to)


func access_cells(building_id: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not _buildings.has(building_id):
		return cells
	var rect := _buildings[building_id]
	for x in range(rect.position.x, rect.end.x):
		_append_walkable(cells, Vector2i(x, rect.position.y - 1))
		_append_walkable(cells, Vector2i(x, rect.end.y))
	for y in range(rect.position.y, rect.end.y):
		_append_walkable(cells, Vector2i(rect.position.x - 1, y))
		_append_walkable(cells, Vector2i(rect.end.x, y))
	return cells


func nearest_walkable(cell: Vector2i) -> Vector2i:
	if is_walkable(cell):
		return cell
	var walkable: Array[Vector2i] = []
	for x in range(_region.position.x, _region.end.x):
		for y in range(_region.position.y, _region.end.y):
			_append_walkable(walkable, Vector2i(x, y))
	return _closest(walkable, cell, cell)


func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var start := nearest_walkable(from)
	if not is_walkable(start):
		return []
	var reachable := _reachable_from(start)
	var target := to if reachable.has(to) else _closest(reachable.keys(), to, start)
	return _grid.get_id_path(start, target)


func find_path_to_building(from: Vector2i, building_id: int) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	var start := nearest_walkable(from)
	if not _buildings.has(building_id) or not is_walkable(start):
		return best
	var reachable := _reachable_from(start)
	var best_length := INF
	for cell in access_cells(building_id):
		if not reachable.has(cell):
			continue
		var path: Array[Vector2i] = _grid.get_id_path(start, cell)
		var length := _length_of(path)
		if length < best_length:
			best = path
			best_length = length
	if best.is_empty():
		return find_path(start, _buildings[building_id].get_center())
	return best


func _apply_buildings(buildings: Array[BuildingState]) -> bool:
	var next: Dictionary[int, Rect2i] = {}
	for building in buildings:
		var definition := _catalog.get_building(building.definition_id)
		var footprint := definition.footprint if definition != null else Vector2i.ONE
		next[building.id] = Rect2i(building.cell, footprint)
	var has_changed := false
	for id: int in _buildings.keys():
		if next.get(id, Rect2i()) != _buildings[id]:
			_change_rect_blockers(_buildings[id], -1)
			_buildings.erase(id)
			has_changed = true
	for id in next:
		if not _buildings.has(id):
			_buildings[id] = next[id]
			_change_rect_blockers(next[id], 1)
			has_changed = true
	return has_changed


func _apply_trees(trees: Array[TreeState]) -> bool:
	var next: Dictionary[Vector2i, bool] = {}
	for tree in trees:
		next[tree.cell] = true
	var has_changed := false
	for cell: Vector2i in _trees.keys():
		if not next.has(cell):
			_trees.erase(cell)
			_change_blockers(cell, -1)
			has_changed = true
	for cell in next:
		if not _trees.has(cell):
			_trees[cell] = true
			_change_blockers(cell, 1)
			has_changed = true
	return has_changed


func _apply_roads(roads: Array[RoadState]) -> bool:
	var next: Dictionary[Vector2i, float] = {}
	for road in roads:
		next[road.cell] = _fastest / _catalog.get_road(road.road_id).speed_permille
	if next == _roads:
		return false
	for cell in _roads:
		_grid.set_point_weight_scale(cell, _fastest / PERMILLE)
	for cell in next:
		_grid.set_point_weight_scale(cell, next[cell])
	_roads = next
	return true


func _announce(has_changed: bool) -> bool:
	if has_changed:
		changed.emit()
	return has_changed


func _change_rect_blockers(rect: Rect2i, amount: int) -> void:
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			_change_blockers(Vector2i(x, y), amount)


func _change_blockers(cell: Vector2i, amount: int) -> void:
	if not _region.has_point(cell):
		return
	_are_areas_stale = true
	var count: int = _blockers.get(cell, 0) + amount
	_blockers[cell] = count
	_grid.set_point_solid(cell, count > 0)


func _append_walkable(cells: Array[Vector2i], cell: Vector2i) -> void:
	if is_walkable(cell):
		cells.append(cell)


func _update_areas() -> void:
	if not _are_areas_stale:
		return
	_are_areas_stale = false
	_areas.clear()
	var area := 0
	var largest_size := 0
	for y in range(_region.position.y, _region.end.y):
		for x in range(_region.position.x, _region.end.x):
			var cell := Vector2i(x, y)
			if _areas.has(cell) or not is_walkable(cell):
				continue
			var members := _reachable_from(cell)
			for member in members:
				_areas[member] = area
			if members.size() > largest_size:
				largest_size = members.size()
				_largest_area = area
			area += 1


func _reachable_from(start: Vector2i) -> Dictionary[Vector2i, bool]:
	var visited: Dictionary[Vector2i, bool] = {start: true}
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for side in SIDES:
			var neighbour := cell + side
			if not visited.has(neighbour) and is_walkable(neighbour):
				visited[neighbour] = true
				frontier.append(neighbour)
	return visited


func _closest(cells: Array, target: Vector2i, origin: Vector2i) -> Vector2i:
	var best := origin
	var best_score := Vector3i.MAX
	for cell: Vector2i in cells:
		var score := Vector3i(
			(cell - target).length_squared(),
			(cell - origin).length_squared(),
			cell.y * _region.size.x + cell.x
		)
		if score < best_score:
			best = cell
			best_score = score
	return best


func _length_of(path: Array[Vector2i]) -> float:
	var length := 0.0
	for index in range(1, path.size()):
		length += Vector2(path[index] - path[index - 1]).length()
	return length
