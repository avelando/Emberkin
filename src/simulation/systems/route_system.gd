class_name RouteSystem
extends RefCounted

const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const UNREACHED := 1 << 40
const NO_LABEL := -1

var _context: SimulationContext
var _size: Vector2i
var _terrain: PackedByteArray
var _costs: PackedInt32Array
var _signature: int = 0
var _is_built := false
var _storage_fields: Dictionary[StringName, Array] = {}
var _reach_fields: Dictionary[int, PackedInt64Array] = {}
var _trips: Dictionary[String, Vector2i] = {}
var _capacities: Dictionary[StringName, int] = {}


func _init(context: SimulationContext) -> void:
	_context = context
	_size = context.catalog.map.size


func sync() -> void:
	var signature := _compute_signature()
	if _is_built and signature == _signature:
		return
	_signature = signature
	_is_built = false
	_storage_fields.clear()
	_reach_fields.clear()
	_trips.clear()
	_capacities.clear()


func get_capacity(resource_id: StringName) -> int:
	return get_capacities().get(resource_id, 0)


func get_capacities() -> Dictionary[StringName, int]:
	if _capacities.is_empty():
		for definition in _context.catalog.resources:
			_capacities[definition.id] = definition.base_capacity
		for building in _context.state.buildings:
			if building.level > 0:
				var bonus := _context.get_level_definition(building).storage_bonus
				for bonus_id in bonus:
					_capacities[bonus_id] = _capacities.get(bonus_id, 0) + bonus[bonus_id]
	return _capacities


func find_delivery(building: BuildingState, resource_id: StringName) -> Vector2i:
	var storage_id := _context.get_resource(resource_id).storage_id
	var key := "%d:%s" % [building.id, storage_id]
	if not _trips.has(key):
		_trips[key] = _plan_trip(building, storage_id)
	return _trips[key]


func is_within_reach(provider: BuildingState, household: BuildingState) -> bool:
	var area := _get_area(provider)
	var target := _get_area(household)
	if area.grow(1).intersects(target):
		return true
	var reach := _get_reach_ms(_context.get_level_definition(provider))
	if not _reach_fields.has(provider.id):
		_build_grid()
		_reach_fields[provider.id] = _spread(_get_perimeter(area), reach)
	var field := _reach_fields[provider.id]
	for cell in _get_perimeter(target):
		if field[_index(cell)] <= reach:
			return true
	return false


func find_cells_within(area: Rect2i, level: BuildingLevelDefinition) -> Array[Vector2i]:
	_build_grid()
	var reach := _get_reach_ms(level)
	var field := _spread(_get_perimeter(area, area), reach, area)
	var cells: Array[Vector2i] = []
	for y in _size.y:
		for x in _size.x:
			if field[y * _size.x + x] <= reach:
				cells.append(Vector2i(x, y))
	return cells


func get_step_ms(road_id: StringName) -> int:
	var base := _context.catalog.balance.haul_milliseconds_per_cell
	var road := _context.catalog.get_road(road_id)
	return base if road == null else base * SimulationContext.PERMILLE / road.speed_permille


func is_open_terrain(cell: Vector2i) -> bool:
	_build_terrain()
	return Rect2i(Vector2i.ZERO, _size).has_point(cell) and _terrain[_index(cell)] == 0


func _compute_signature() -> int:
	var parts := PackedInt64Array()
	for building in _context.state.buildings:
		parts.append_array([building.id, building.cell.x, building.cell.y, int(building.level > 0), building.level])
	for road in _context.state.roads:
		parts.append_array([road.cell.x, road.cell.y, road.road_id.hash()])
	parts.append(_context.state.trees.size())
	return hash(parts)


func _build_terrain() -> void:
	if not _terrain.is_empty():
		return
	_terrain.resize(_size.x * _size.y)
	for cell in _context.catalog.map.get_impassable_cells():
		_terrain[_index(cell)] = 1


func _build_grid() -> void:
	if _is_built:
		return
	_is_built = true
	_build_terrain()
	var base := _context.catalog.balance.haul_milliseconds_per_cell
	_costs = PackedInt32Array()
	_costs.resize(_size.x * _size.y)
	for index in _costs.size():
		_costs[index] = 0 if _terrain[index] == 1 else base
	for road in _context.state.roads:
		if _costs[_index(road.cell)] > 0:
			_costs[_index(road.cell)] = get_step_ms(road.road_id)
	for tree in _context.state.trees:
		_costs[_index(tree.cell)] = 0
	var indoors := base * _context.catalog.balance.haul_through_building_permille / SimulationContext.PERMILLE
	for building in _context.state.buildings:
		var area := _get_area(building)
		for x in range(area.position.x, area.end.x):
			for y in range(area.position.y, area.end.y):
				_costs[y * _size.x + x] = indoors


func _plan_trip(building: BuildingState, storage_id: StringName) -> Vector2i:
	_build_grid()
	var origin := _get_perimeter(_get_area(building))
	for target_id: StringName in [storage_id, &"campfire"]:
		var field: Array = _get_storage_field(target_id)
		var distances: PackedInt64Array = field[0]
		var labels: PackedInt64Array = field[1]
		var best := UNREACHED
		var label := NO_LABEL
		for cell in origin:
			var index := _index(cell)
			if distances[index] < best or (distances[index] == best and labels[index] < label):
				best = distances[index]
				label = labels[index]
		for target in _context.state.buildings:
			if target.definition_id == target_id and target.level > 0 and _get_area(building).grow(1).intersects(_get_area(target)):
				return Vector2i(target.id, _context.catalog.balance.haul_milliseconds_per_cell)
		if label != NO_LABEL:
			return Vector2i(label, int(best) + _context.catalog.balance.haul_milliseconds_per_cell)
	return _plan_cross_country(building, storage_id)


func _plan_cross_country(building: BuildingState, storage_id: StringName) -> Vector2i:
	var best := Vector2i(NO_LABEL, 0)
	var shortest := UNREACHED
	for target in _context.state.buildings:
		if target.level == 0 or (target.definition_id != storage_id and target.definition_id != &"campfire"):
			continue
		var offset := (target.cell - building.cell).abs()
		if offset.x + offset.y < shortest:
			shortest = offset.x + offset.y
			best = Vector2i(target.id, maxi(1, shortest) * _context.catalog.balance.haul_milliseconds_per_cell)
	return best


func _get_storage_field(definition_id: StringName) -> Array:
	if not _storage_fields.has(definition_id):
		var sources: Array[Vector2i] = []
		var owners: Array[int] = []
		for building in _context.state.buildings:
			if building.definition_id == definition_id and building.level > 0:
				for cell in _get_perimeter(_get_area(building)):
					sources.append(cell)
					owners.append(building.id)
		var labels := PackedInt64Array()
		labels.resize(_size.x * _size.y)
		labels.fill(NO_LABEL)
		for position in sources.size():
			var index := _index(sources[position])
			if labels[index] == NO_LABEL:
				labels[index] = owners[position]
		_storage_fields[definition_id] = [_spread(sources, UNREACHED, Rect2i(), labels), labels]
	return _storage_fields[definition_id]


func _spread(sources: Array[Vector2i], limit: int, blocked: Rect2i = Rect2i(), labels: PackedInt64Array = PackedInt64Array()) -> PackedInt64Array:
	var width := _size.x
	var count := width * _size.y
	var distances := PackedInt64Array()
	distances.resize(count)
	distances.fill(UNREACHED)
	var heap: Array[int] = []
	for cell in sources:
		var index := _index(cell)
		if distances[index] != 0:
			distances[index] = 0
			_push(heap, index)
	var has_labels := not labels.is_empty()
	while not heap.is_empty():
		var entry := _pop(heap)
		var index := entry % count
		var distance := entry / count
		if distance > distances[index]:
			continue
		var x := index % width
		var y := index / width
		for side in SIDES:
			var next_x := x + side.x
			var next_y := y + side.y
			if next_x < 0 or next_y < 0 or next_x >= width or next_y >= _size.y:
				continue
			var next := next_y * width + next_x
			var cost := _costs[next]
			if cost == 0 or blocked.has_point(Vector2i(next_x, next_y)):
				continue
			var total := distance + cost
			if total > limit or total > distances[next]:
				continue
			if total < distances[next]:
				distances[next] = total
				_push(heap, total * count + next)
				if has_labels:
					labels[next] = labels[index]
			elif has_labels and labels[index] < labels[next]:
				labels[next] = labels[index]
	return distances


func _push(heap: Array[int], value: int) -> void:
	heap.append(value)
	var child := heap.size() - 1
	while child > 0:
		var parent := (child - 1) / 2
		if heap[parent] <= value:
			break
		heap[child] = heap[parent]
		child = parent
	heap[child] = value


func _pop(heap: Array[int]) -> int:
	var top: int = heap[0]
	var last: int = heap.pop_back()
	var size := heap.size()
	if size == 0:
		return top
	var parent := 0
	while true:
		var child := parent * 2 + 1
		if child >= size:
			break
		if child + 1 < size and heap[child + 1] < heap[child]:
			child += 1
		if heap[child] >= last:
			break
		heap[parent] = heap[child]
		parent = child
	heap[parent] = last
	return top


func _get_perimeter(area: Rect2i, blocked: Rect2i = Rect2i()) -> Array[Vector2i]:
	_build_grid()
	var cells: Array[Vector2i] = []
	for x in range(area.position.x, area.end.x):
		cells.append(Vector2i(x, area.position.y - 1))
		cells.append(Vector2i(x, area.end.y))
	for y in range(area.position.y, area.end.y):
		cells.append(Vector2i(area.position.x - 1, y))
		cells.append(Vector2i(area.end.x, y))
	var bounds := Rect2i(Vector2i.ZERO, _size)
	return cells.filter(func(cell: Vector2i) -> bool:
		return bounds.has_point(cell) and _costs[_index(cell)] > 0 and not blocked.has_point(cell))


func _get_area(building: BuildingState) -> Rect2i:
	return Rect2i(building.cell, _context.get_building_definition(building.definition_id).footprint)


func _get_reach_ms(level: BuildingLevelDefinition) -> int:
	return level.service_reach_cells * _context.catalog.balance.haul_milliseconds_per_cell


func _index(cell: Vector2i) -> int:
	return cell.y * _size.x + cell.x
