class_name VillageRelocation
extends RefCounted

const STOCKYARD := "stockyard"
const NOWHERE := Vector2i(-1, -1)

var _catalog: GameCatalog
var _terrain: Dictionary[Vector2i, bool] = {}
var _occupied: Dictionary[Vector2i, bool] = {}
var _trees: Dictionary[Vector2i, bool] = {}


func _init(catalog: GameCatalog) -> void:
	_catalog = catalog


func apply(village: Dictionary) -> bool:
	if not _is_well_formed(village):
		return false
	_terrain.clear()
	_occupied.clear()
	_trees.clear()
	var map := _catalog.map
	for cell in map.get_impassable_cells():
		_terrain[cell] = true
	for cell in map.spot_cells:
		_terrain[cell] = true
	for cell in map.camp_cells:
		_terrain[cell] = true
	for tree: Dictionary in village["trees"]:
		_trees[_read_cell(tree)] = true
	_move_buildings(village["buildings"])
	_add_stockyard(village)
	_move_trees(village["trees"])
	_add_spots(village)
	_keep_surplus(village)
	return true


func _is_well_formed(village: Dictionary) -> bool:
	for field: String in ["buildings", "trees"]:
		if not village.get(field) is Array:
			return false
		for entry: Variant in village[field]:
			if not entry is Dictionary or not _is_pair(entry.get("cell")):
				return false
	for building: Dictionary in village["buildings"]:
		if not building.get("definition_id") is String or not _is_number(building.get("level")):
			return false
	for field: String in ["next_building_id", "elapsed_ms"]:
		if not _is_number(village.get(field)):
			return false
	return true


func _is_number(value: Variant) -> bool:
	return value is int or value is float


func _is_pair(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _is_number(value[0]) and _is_number(value[1])


func _read_cell(entry: Dictionary) -> Vector2i:
	return Vector2i(int(entry["cell"][0]), int(entry["cell"][1]))


func _get_footprint(definition_id: String) -> Vector2i:
	var definition := _catalog.get_building(StringName(definition_id))
	return definition.footprint if definition != null else Vector2i.ONE


func _move_buildings(buildings: Array) -> void:
	var displaced: Array[Dictionary] = []
	var yard := Rect2i(_catalog.map.stockyard_cell, _get_footprint(STOCKYARD))
	for building: Dictionary in buildings:
		var area := Rect2i(_read_cell(building), _get_footprint(building["definition_id"]))
		if area.intersects(yard) or _covers(area, _terrain):
			displaced.append(building)
		else:
			_occupy(area)
	for building in displaced:
		var size := _get_footprint(building["definition_id"])
		var target := _find_nearest(_read_cell(building), size, yard)
		if target == NOWHERE:
			target = _find_nearest(_read_cell(building), size, Rect2i())
		if target != NOWHERE:
			building["cell"] = [target.x, target.y]
		_occupy(Rect2i(_read_cell(building), size))


func _add_stockyard(village: Dictionary) -> void:
	var definition := _catalog.get_building(&"stockyard")
	if definition == null:
		return
	var cell := _find_nearest(_catalog.map.stockyard_cell, definition.footprint, Rect2i())
	if cell == NOWHERE:
		return
	var id := int(village["next_building_id"])
	village["next_building_id"] = id + 1
	village["buildings"].append({
		"id": id,
		"definition_id": STOCKYARD,
		"cell": [cell.x, cell.y],
		"level": 1,
		"is_enabled": true,
		"selected_recipe_id": "",
		"active_recipe_id": "",
		"work_done": 0,
		"target_tree_id": -1,
		"block_reason": BuildingState.BlockReason.NONE,
		"construction": null,
		"last_meal": {},
		"evolution_ms": 0,
	})
	_occupy(Rect2i(cell, definition.footprint))


func _move_trees(trees: Array) -> void:
	for tree: Dictionary in trees:
		var cell := _read_cell(tree)
		if not _terrain.has(cell) and not _occupied.has(cell):
			continue
		_trees.erase(cell)
		var target := _find_nearest(cell, Vector2i.ONE, Rect2i())
		if target != NOWHERE:
			tree["cell"] = [target.x, target.y]
		_trees[_read_cell(tree)] = true


func _add_spots(village: Dictionary) -> void:
	var spots: Array = []
	for cell in _catalog.map.spot_cells:
		if _occupied.has(cell) or _trees.has(cell):
			continue
		var kind := _catalog.map.spot_cells[cell]
		spots.append({
			"id": spots.size() + 1,
			"kind": String(kind),
			"cell": [cell.x, cell.y],
			"amount": _catalog.get_spot(kind).maximum,
			"updated_ms": int(village["elapsed_ms"]),
		})
	village["spots"] = spots


func _keep_surplus(village: Dictionary) -> void:
	for definition in _catalog.resources:
		var capacity := definition.base_capacity
		for building: Dictionary in village["buildings"]:
			var type := _catalog.get_building(StringName(building["definition_id"]))
			var level := int(building["level"])
			if type != null and level > 0 and level <= type.get_max_level():
				capacity += int(type.get_level(level).storage_bonus.get(definition.id, 0))
		var key := String(definition.id)
		var amount: Variant = village["amounts"].get(key, 0)
		if _is_number(amount) and int(amount) > capacity:
			village["overflow_allowance"][key] = int(amount)


func _occupy(area: Rect2i) -> void:
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			_occupied[Vector2i(x, y)] = true


func _covers(area: Rect2i, cells: Dictionary[Vector2i, bool]) -> bool:
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			if cells.has(Vector2i(x, y)):
				return true
	return false


func _find_nearest(origin: Vector2i, size: Vector2i, avoided: Rect2i) -> Vector2i:
	var bounds := Rect2i(Vector2i.ZERO, _catalog.map.size)
	var best := NOWHERE
	var best_distance := 0
	for y in _catalog.map.size.y:
		for x in _catalog.map.size.x:
			var cell := Vector2i(x, y)
			var area := Rect2i(cell, size)
			var distance := origin.distance_squared_to(cell)
			if best != NOWHERE and distance >= best_distance:
				continue
			if not bounds.encloses(area) or area.intersects(avoided):
				continue
			if _covers(area, _terrain) or _covers(area, _occupied) or _covers(area, _trees):
				continue
			best = cell
			best_distance = distance
	return best
