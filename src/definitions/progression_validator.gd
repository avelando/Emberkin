class_name ProgressionValidator
extends RefCounted

var _catalog: GameCatalog
var _obtainable: Dictionary[StringName, bool] = {}
var _reached: Dictionary[StringName, int] = {}


func _init(catalog: GameCatalog) -> void:
	_catalog = catalog


func find_violations() -> PackedStringArray:
	_obtainable.clear()
	_reached.clear()
	for definition_id in GameCatalog.STARTING_BUILDINGS:
		if _catalog.get_building(definition_id) != null:
			_reach(definition_id, 1)
	var advanced := true
	while advanced:
		advanced = _learn_recipes()
		for building in _catalog.buildings:
			var next: int = _reached.get(building.id, 0) + 1
			if next <= building.get_max_level() and _is_affordable(building.get_level(next)):
				_reach(building.id, next)
				advanced = true
	var violations := _find_misplaced_storage()
	for building in _catalog.buildings:
		var next: int = _reached.get(building.id, 0) + 1
		if next <= building.get_max_level():
			violations.append("%s level %d can never be paid for" % [building.id, next])
	return violations


func _find_misplaced_storage() -> PackedStringArray:
	var violations: PackedStringArray = []
	for resource in _catalog.resources:
		if _catalog.get_building(resource.storage_id) == null:
			violations.append("%s has no storage" % resource.id)
	for building in _catalog.buildings:
		for level in range(1, building.get_max_level() + 1):
			for resource_id in building.get_level(level).storage_bonus:
				if _catalog.get_resource(resource_id).storage_id != building.id:
					violations.append("%s level %d holds %s, which belongs elsewhere" % [building.id, level, resource_id])
	return violations


func _reach(definition_id: StringName, level: int) -> void:
	_reached[definition_id] = level


func _learn_recipes() -> bool:
	var learned := false
	for building in _catalog.buildings:
		for level in range(1, _reached.get(building.id, 0) + 1):
			for recipe_id in building.get_level(level).recipe_ids:
				var recipe := _catalog.get_recipe(recipe_id)
				if not recipe.inputs.keys().all(func(id: StringName) -> bool: return _obtainable.has(id)):
					continue
				for resource_id in recipe.outputs:
					learned = learned or not _obtainable.has(resource_id)
					_obtainable[resource_id] = true
	return learned


func _is_affordable(level: BuildingLevelDefinition) -> bool:
	for definition_id in level.required_building_levels:
		if _reached.get(definition_id, 0) < level.required_building_levels[definition_id]:
			return false
	for resource_id in level.cost:
		if not _obtainable.has(resource_id) or level.cost[resource_id] > _get_capacity(resource_id):
			return false
	return true


func _get_capacity(resource_id: StringName) -> int:
	var capacity := _catalog.get_resource(resource_id).base_capacity
	for building in _catalog.buildings:
		var level: int = _reached.get(building.id, 0)
		if level > 0:
			capacity += int(building.get_level(level).storage_bonus.get(resource_id, 0))
	return capacity
