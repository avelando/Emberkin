class_name WorkforceSystem
extends RefCounted

var _context: SimulationContext


func _init(context: SimulationContext) -> void:
	_context = context


func get_production_slots(building: BuildingState) -> int:
	if not building.is_operational():
		return 0
	return _context.get_level_definition(building).worker_slots


func get_builder_slots(building: BuildingState) -> int:
	if building.construction == null or not building.construction.is_active:
		return 0
	return _context.get_building_definition(building.definition_id).builder_slots


func count_workers(producers: Dictionary[int, int], builders: Dictionary[int, int]) -> void:
	for villager in _context.state.villagers:
		var post := villager.workplace_id
		if post == VillagerState.UNASSIGNED:
			continue
		var counts := builders if villager.profession_id == SimulationContext.BUILDER_PROFESSION else producers
		counts[post] = counts.get(post, 0) + 1


func count_assigned(profession_id: StringName) -> int:
	var count := 0
	for villager in _context.state.villagers:
		if villager.profession_id == profession_id:
			count += 1
	return count


func set_profession_count(profession_id: StringName, count: int) -> CommandResult:
	if _context.catalog.get_profession(profession_id) == null:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	if count < 0:
		return CommandResult.failure(CommandResult.Code.INVALID_VALUE)
	var current := count_assigned(profession_id)
	var free := count_assigned(&"")
	if count - current > free:
		return CommandResult.failure(CommandResult.Code.INSUFFICIENT_POPULATION, {"available": current + free})
	if count > current:
		_assign_profession(profession_id, count - current)
	else:
		_release_profession(profession_id, current - count)
	return CommandResult.success()


func reconcile() -> void:
	var builder_id := SimulationContext.BUILDER_PROFESSION
	var free_production: Dictionary[int, int] = {}
	var post_professions: Dictionary[int, StringName] = {}
	for building in _context.state.buildings:
		var slots := get_production_slots(building)
		if slots > 0:
			free_production[building.id] = slots
			post_professions[building.id] = _context.get_building_definition(building.definition_id).profession_id
	var free_building: Dictionary[int, int] = {}
	for building in _get_active_sites():
		free_building[building.id] = get_builder_slots(building)
	var waiting: Array[VillagerState] = []
	for villager in _context.state.villagers:
		var post := villager.workplace_id
		var builds := villager.profession_id == builder_id
		var free := free_building if builds else free_production
		var fits: bool = free.get(post, 0) > 0 and (builds or post_professions.get(post) == villager.profession_id)
		if fits:
			free[post] -= 1
		else:
			villager.workplace_id = VillagerState.UNASSIGNED
			waiting.append(villager)
	for villager in waiting:
		var builds := villager.profession_id == builder_id
		var free := free_building if builds else free_production
		for post: int in free:
			if free[post] > 0 and (builds or post_professions[post] == villager.profession_id):
				free[post] -= 1
				villager.workplace_id = post
				break


func _get_active_sites() -> Array[BuildingState]:
	var sites: Array[BuildingState] = []
	for building in _context.state.buildings:
		if building.construction != null and building.construction.is_active:
			sites.append(building)
	sites.sort_custom(func(a: BuildingState, b: BuildingState) -> bool: return a.construction.sequence < b.construction.sequence)
	return sites


func _assign_profession(profession_id: StringName, amount: int) -> void:
	var remaining := amount
	for wants_working: bool in [false, true]:
		for villager in _context.state.villagers:
			if remaining == 0:
				return
			if villager.profession_id == &"" and villager.is_working() == wants_working:
				_change_profession(villager, profession_id)
				remaining -= 1


func _release_profession(profession_id: StringName, amount: int) -> void:
	var remaining := amount
	for wants_working: bool in [false, true]:
		for index in range(_context.state.villagers.size() - 1, -1, -1):
			var villager := _context.state.villagers[index]
			if remaining == 0:
				return
			if villager.profession_id == profession_id and villager.is_working() == wants_working:
				_change_profession(villager, &"")
				remaining -= 1


func _change_profession(villager: VillagerState, profession_id: StringName) -> void:
	villager.profession_id = profession_id
	villager.workplace_id = VillagerState.UNASSIGNED
