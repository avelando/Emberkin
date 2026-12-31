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


func is_productive(building: BuildingState) -> bool:
	if building.active_recipe_id != &"":
		return _is_in_season(building.active_recipe_id)
	var allowed := _context.get_level_definition(building).recipe_ids
	if building.selected_recipe_id != &"" and allowed.has(building.selected_recipe_id):
		return _is_in_season(building.selected_recipe_id)
	return allowed.is_empty() or allowed.any(_is_in_season)


func reconcile() -> void:
	var builder_id := SimulationContext.BUILDER_PROFESSION
	var post_professions: Dictionary[int, StringName] = {}
	var posts: Dictionary[StringName, Array] = {}
	for building in _context.state.buildings:
		if get_production_slots(building) > 0:
			var profession_id := _context.get_building_definition(building.definition_id).profession_id
			post_professions[building.id] = profession_id
			if not posts.has(profession_id):
				posts[profession_id] = []
			posts[profession_id].append(building)
	var workers: Dictionary[StringName, int] = {}
	var held: Dictionary[int, int] = {}
	for villager in _context.state.villagers:
		if villager.profession_id == builder_id:
			continue
		workers[villager.profession_id] = workers.get(villager.profession_id, 0) + 1
		if post_professions.get(villager.workplace_id) == villager.profession_id:
			held[villager.workplace_id] = held.get(villager.workplace_id, 0) + 1
	var free_production: Dictionary[int, int] = {}
	for profession_id in posts:
		var remaining: int = workers.get(profession_id, 0)
		var productive: Array[BuildingState] = []
		var resting: Array[BuildingState] = []
		for building: BuildingState in posts[profession_id]:
			(productive if is_productive(building) else resting).append(building)
		remaining -= _spread(productive, remaining, held, free_production)
		_spread(resting, remaining, held, free_production)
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
		for post: int in (free_building if builds else post_professions):
			if free.get(post, 0) > 0 and (builds or post_professions[post] == villager.profession_id):
				free[post] -= 1
				villager.workplace_id = post
				break


func _spread(buildings: Array[BuildingState], available: int, held: Dictionary[int, int], targets: Dictionary[int, int]) -> int:
	var slots: Dictionary[int, int] = {}
	var total := 0
	var deepest := 0
	for building in buildings:
		slots[building.id] = get_production_slots(building)
		total += slots[building.id]
		deepest = maxi(deepest, slots[building.id])
	var placed := mini(available, total)
	var level := 0
	while level < deepest and _count_up_to(slots, level + 1) <= placed:
		level += 1
	var remainder := placed - _count_up_to(slots, level)
	var open: Array[int] = []
	for id in slots:
		targets[id] = mini(slots[id], level)
		if slots[id] > level:
			open.append(id)
	open.sort_custom(func(a: int, b: int) -> bool:
		var first: bool = held.get(a, 0) > level
		var second: bool = held.get(b, 0) > level
		return first if first != second else a < b)
	for index in remainder:
		targets[open[index]] += 1
	return placed


func _count_up_to(slots: Dictionary[int, int], level: int) -> int:
	var count := 0
	for id in slots:
		count += mini(slots[id], level)
	return count


func _is_in_season(recipe_id: StringName) -> bool:
	return _context.get_recipe(recipe_id).season_permille.get(_context.get_season().id, SimulationContext.PERMILLE) > 0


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
