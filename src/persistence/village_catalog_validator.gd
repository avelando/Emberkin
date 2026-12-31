class_name VillageCatalogValidator
extends RefCounted


static func validate(state: VillageState, catalog: GameCatalog) -> PackedStringArray:
	var errors: PackedStringArray = []
	if state.season_index >= catalog.seasons.size():
		errors.append("unknown season index %d" % state.season_index)
	for counts: Dictionary in [
		state.amounts, state.reserved, state.protected_stock, state.overflow_allowance, state.last_meal
	]:
		_check_resources(counts, catalog, errors)
	for villager in state.villagers:
		if villager.profession_id != &"" and catalog.get_profession(villager.profession_id) == null:
			errors.append("unknown profession %s" % villager.profession_id)
	for building in state.buildings:
		_check_building(building, catalog, errors)
	for tree in state.trees:
		_check_cell(tree.cell, catalog, errors)
		if not MapDefinition.TREE_KINDS.has(tree.tree_kind):
			errors.append("unknown tree kind %s" % tree.tree_kind)
	for spot in state.spots:
		_check_cell(spot.cell, catalog, errors)
		if catalog.get_spot(spot.kind) == null:
			errors.append("unknown gathering spot %s" % spot.kind)
	for cargo in state.cargo:
		if catalog.get_resource(cargo.resource_id) == null:
			errors.append("unknown resource %s" % cargo.resource_id)
	for road in state.roads:
		_check_cell(road.cell, catalog, errors)
		if catalog.get_road(road.road_id) == null:
			errors.append("unknown road %s" % road.road_id)
	for road_id: StringName in state.road_credit:
		if catalog.get_road(road_id) == null:
			errors.append("unknown road %s" % road_id)
	return errors


static func _check_resources(
	counts: Dictionary, catalog: GameCatalog, errors: PackedStringArray
) -> void:
	for resource_id: StringName in counts:
		if catalog.get_resource(resource_id) == null:
			errors.append("unknown resource %s" % resource_id)


static func _check_building(
	building: BuildingState, catalog: GameCatalog, errors: PackedStringArray
) -> void:
	_check_cell(building.cell, catalog, errors)
	_check_resources(building.last_meal, catalog, errors)
	for recipe_id: StringName in [building.selected_recipe_id, building.active_recipe_id]:
		if recipe_id != &"" and catalog.get_recipe(recipe_id) == null:
			errors.append("unknown recipe %s" % recipe_id)
	var definition := catalog.get_building(building.definition_id)
	if definition == null:
		errors.append("unknown building %s" % building.definition_id)
		return
	if building.level > definition.get_max_level():
		errors.append("building %d is above its maximum level" % building.id)
	if building.construction == null:
		return
	if building.construction.target_level > definition.get_max_level():
		errors.append("building %d targets a level above its maximum" % building.id)
	_check_resources(building.construction.cost, catalog, errors)
	_check_resources(building.construction.reserved, catalog, errors)


static func _check_cell(cell: Vector2i, catalog: GameCatalog, errors: PackedStringArray) -> void:
	if catalog.map != null and not Rect2i(Vector2i.ZERO, catalog.map.size).has_point(cell):
		errors.append("cell %s is outside the map" % cell)
