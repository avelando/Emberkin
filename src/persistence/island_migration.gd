class_name IslandMigration
extends VillageRelocation

const FIRST_PLACED: Array[String] = ["campfire", "warehouse", "stockyard"]


func apply(village: Dictionary) -> bool:
	if not _is_complete(village):
		return false
	var trees := _catalog.map.tree_cells
	_block_terrain()
	_occupied.clear()
	if not _settle_buildings(village["buildings"]):
		return false
	_replace_trees(village, trees)
	_replace_spots(village)
	_keep_surplus(village)
	return true


func migrate(village: Dictionary) -> Variant:
	return village if apply(village) else null


func _is_complete(village: Dictionary) -> bool:
	if not _is_well_formed(village) or not village.get("spots") is Array:
		return false
	for field: String in ["amounts", "overflow_allowance"]:
		if not village.get(field) is Dictionary:
			return false
	for building: Dictionary in village["buildings"]:
		if not _is_number(building.get("id")):
			return false
	for tree: Dictionary in village["trees"]:
		for field: String in ["growth_required", "reserved_by"]:
			if not _is_number(tree.get(field)):
				return false
	for spot: Variant in village["spots"]:
		if not spot is Dictionary or not spot.get("kind") is String:
			return false
		if not _is_number(spot.get("amount")) or not _is_number(spot.get("updated_ms")):
			return false
	return true


func _block_terrain() -> void:
	var map := _catalog.map
	_terrain.clear()
	for cells: Array in [map.get_impassable_cells(), map.spot_cells.keys(), map.camp_cells, map.tree_cells]:
		for cell: Vector2i in cells:
			_terrain[cell] = true


func _settle_buildings(buildings: Array) -> bool:
	var ordered: Array[Dictionary] = []
	for definition_id in FIRST_PLACED:
		for building: Dictionary in buildings:
			if building["definition_id"] == definition_id:
				ordered.append(building)
	for building: Dictionary in buildings:
		if not FIRST_PLACED.has(building["definition_id"]):
			ordered.append(building)
	var displaced: Array[Dictionary] = []
	for building in ordered:
		var cell := _read_cell(building) + _catalog.map.legacy_offset
		building["cell"] = [cell.x, cell.y]
		if _is_site(building["definition_id"], cell):
			_occupy(Rect2i(cell, _get_footprint(building["definition_id"])))
		else:
			displaced.append(building)
	for building in displaced:
		var target := _find_site(building["definition_id"], _read_cell(building))
		if target == NOWHERE:
			return false
		building["cell"] = [target.x, target.y]
		_occupy(Rect2i(target, _get_footprint(building["definition_id"])))
	return true


func _is_site(definition_id: String, cell: Vector2i) -> bool:
	var area := Rect2i(cell, _get_footprint(definition_id))
	if not Rect2i(Vector2i.ZERO, _catalog.map.size).encloses(area):
		return false
	if _covers(area, _terrain) or _covers(area, _occupied):
		return false
	var definition := _catalog.get_building(StringName(definition_id))
	return definition == null or definition.required_terrain == &"" or _borders(area, definition.required_terrain)


func _borders(area: Rect2i, terrain: StringName) -> bool:
	for cell in _catalog.map.get_bordering_cells(terrain):
		if area.grow_individual(1, 0, 1, 0).has_point(cell) or area.grow_individual(0, 1, 0, 1).has_point(cell):
			return true
	return false


func _find_site(definition_id: String, origin: Vector2i) -> Vector2i:
	var best := NOWHERE
	var best_distance := 0
	for y in _catalog.map.size.y:
		for x in _catalog.map.size.x:
			var cell := Vector2i(x, y)
			var distance := origin.distance_squared_to(cell)
			if (best == NOWHERE or distance < best_distance) and _is_site(definition_id, cell):
				best = cell
				best_distance = distance
	return best


func _replace_trees(village: Dictionary, cells: Array[Vector2i]) -> void:
	var growth := _catalog.balance.tree_growth_seconds * SimulationContext.WORK_SCALE
	var trees: Array = []
	for index in cells.size():
		trees.append({
			"id": index + 1,
			"cell": [cells[index].x, cells[index].y],
			"tree_kind": String(_catalog.map.get_tree_kind(index)),
			"growth_done": growth,
			"growth_required": growth,
			"reserved_by": -1,
		})
	var buildings: Dictionary[int, Dictionary] = {}
	for building: Dictionary in village["buildings"]:
		building["target_tree_id"] = -1
		buildings[int(building["id"])] = building
	for old: Dictionary in village["trees"]:
		var reserver := int(old["reserved_by"])
		if not buildings.has(reserver):
			continue
		var tree := _find_free_tree(trees, _read_cell(buildings[reserver]))
		if not tree.is_empty():
			tree["reserved_by"] = reserver
			buildings[reserver]["target_tree_id"] = tree["id"]
	village["trees"] = trees


func _find_free_tree(trees: Array, origin: Vector2i) -> Dictionary:
	var best := {}
	var best_distance := 0
	for tree: Dictionary in trees:
		var offset := (_read_cell(tree) - origin).abs()
		var distance := offset.x + offset.y
		if int(tree["reserved_by"]) == -1 and (best.is_empty() or distance < best_distance):
			best = tree
			best_distance = distance
	return best


func _replace_spots(village: Dictionary) -> void:
	var remaining: Array = village["spots"].duplicate()
	_add_spots(village)
	for spot: Dictionary in village["spots"]:
		for index in remaining.size():
			if remaining[index]["kind"] == spot["kind"]:
				spot["amount"] = int(remaining[index]["amount"])
				spot["updated_ms"] = int(remaining[index]["updated_ms"])
				remaining.remove_at(index)
				break


func _add_spots(village: Dictionary) -> void:
	var spots: Array = []
	for cell in _catalog.map.spot_cells:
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
	var allowance: Dictionary = village["overflow_allowance"]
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
			allowance[key] = int(amount)
		else:
			allowance.erase(key)
