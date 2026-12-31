class_name ProductionSystem
extends RefCounted

var _context: SimulationContext
var _ledger: ResourceLedger
var _hauls: HaulSystem
var _growing: Array[TreeState] = []
var _pending: Dictionary[StringName, int] = {}
var _carried: Dictionary[StringName, int] = {}
var _awaited: Dictionary[StringName, bool] = {}


func _init(context: SimulationContext, ledger: ResourceLedger, hauls: HaulSystem) -> void:
	_hauls = hauls
	_context = context
	_ledger = ledger


func select_recipe(building_id: int, recipe_id: StringName) -> CommandResult:
	var building := _context.state.find_building(building_id)
	if building == null:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	if recipe_id != &"":
		if _context.get_recipe(recipe_id) == null:
			return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
		if building.level == 0 or not _context.get_level_definition(building).recipe_ids.has(recipe_id):
			return CommandResult.failure(CommandResult.Code.NOT_ALLOWED)
	building.selected_recipe_id = recipe_id
	if recipe_id != &"" and building.active_recipe_id != &"" and building.active_recipe_id != recipe_id:
		_abort_cycle(building)
	return CommandResult.success()


func get_required_work(building: BuildingState) -> int:
	if building.active_recipe_id == &"":
		return 0
	return maxi(1, _context.get_recipe(building.active_recipe_id).work_seconds) * SimulationContext.WORK_SCALE


func get_room(resource_id: StringName, capacity: int) -> int:
	_total_pending()
	return _get_room_left(resource_id, capacity)


func _get_room_left(resource_id: StringName, capacity: int) -> int:
	return maxi(0, capacity - _ledger.get_amount(resource_id) - int(_pending.get(resource_id, 0)))


func _total_pending() -> void:
	_pending.clear()
	for cargo in _context.state.cargo:
		_pending[cargo.resource_id] = _pending.get(cargo.resource_id, 0) + cargo.amount
	_carried = _pending.duplicate()
	for building in _context.state.buildings:
		if building.active_recipe_id != &"":
			_add_pending(_context.get_recipe(building.active_recipe_id))


func _add_pending(recipe: RecipeDefinition) -> void:
	for resource_id in recipe.outputs:
		_pending[resource_id] = _pending.get(resource_id, 0) + recipe.outputs[resource_id]


func start_cycles(producers: Dictionary[int, int], capacities: Dictionary[StringName, int]) -> void:
	var freed_room := true
	_total_pending()
	while freed_room:
		freed_room = false
		for building in _context.state.buildings:
			if building.active_recipe_id != &"" or producers.get(building.id, 0) == 0:
				continue
			for recipe in _rank_recipes(building, capacities):
				if _find_obstacle(building, recipe, capacities) == BuildingState.BlockReason.NONE:
					_start_cycle(building, recipe)
					_add_pending(recipe)
					freed_room = freed_room or not recipe.inputs.is_empty()
					break


func is_awaited(delivered: Array[StringName]) -> bool:
	for resource_id in delivered:
		if _awaited.has(resource_id):
			return true
	return false


func _note_awaited(producers: Dictionary[int, int]) -> void:
	_awaited.clear()
	for building in _context.state.buildings:
		if building.active_recipe_id != &"" or producers.get(building.id, 0) == 0:
			continue
		for recipe in _get_candidates(building):
			for resource_id in recipe.inputs:
				_awaited[resource_id] = true


func update_block_reasons(producers: Dictionary[int, int], capacities: Dictionary[StringName, int]) -> void:
	_note_awaited(producers)
	_total_pending()
	for building in _context.state.buildings:
		var reason := _find_block_reason(building, producers.get(building.id, 0), capacities)
		if reason == BuildingState.BlockReason.STORAGE_FULL and building.block_reason != reason:
			_context.raise_event(SimulationEvent.Kind.STORAGE_FULL, {"building_id": building.id})
		building.block_reason = reason


func collect_jobs(producers: Dictionary[int, int], comfort_permille: int) -> Array[WorkJob]:
	var jobs: Array[WorkJob] = []
	for building in _context.state.buildings:
		if building.active_recipe_id == &"" or not building.is_operational():
			continue
		var workers: int = producers.get(building.id, 0)
		if workers == 0:
			continue
		var recipe := _context.get_recipe(building.active_recipe_id)
		var rate := get_work_rate(building, recipe, workers, _context.get_season(), comfort_permille)
		if rate > 0:
			jobs.append(WorkJob.create(building, &"work_done", rate, get_required_work(building)))
	return jobs


func get_work_rate(building: BuildingState, recipe: RecipeDefinition, workers: int, season: SeasonDefinition, comfort_permille: int) -> int:
	var permille := _context.get_level_definition(building).productivity_permille
	permille = permille * _get_season_permille(recipe, season) / SimulationContext.PERMILLE
	permille = permille * comfort_permille / SimulationContext.PERMILLE
	return workers * permille


func get_output_milli(recipe: RecipeDefinition, resource_id: StringName, rate: int, duration_ms: int) -> int:
	var required := maxi(1, recipe.work_seconds) * SimulationContext.WORK_SCALE
	return recipe.outputs.get(resource_id, 0) * rate * duration_ms * SimulationContext.PERMILLE / required


func track_growing_trees() -> void:
	_growing.clear()
	for tree in _context.state.trees:
		if not tree.is_mature():
			_growing.append(tree)


func collect_tree_jobs() -> Array[WorkJob]:
	var jobs: Array[WorkJob] = []
	var rate := _context.get_season().tree_growth_permille
	if rate <= 0:
		return jobs
	for index in range(_growing.size() - 1, -1, -1):
		var tree := _growing[index]
		if tree.is_mature():
			_growing.remove_at(index)
		else:
			jobs.append(WorkJob.create(tree, &"growth_done", rate, tree.growth_required))
	return jobs


func complete_finished() -> void:
	for building in _context.state.buildings:
		if building.active_recipe_id == &"" or building.work_done < get_required_work(building):
			continue
		var recipe := _context.get_recipe(building.active_recipe_id)
		var produced: Dictionary[StringName, int] = {}
		var first_cargo_id := _context.state.next_cargo_id
		for resource_id in recipe.outputs:
			produced[resource_id] = _hauls.dispatch(building, resource_id, recipe.outputs[resource_id])
		_fell_tree(building)
		building.active_recipe_id = &""
		building.work_done = 0
		_context.raise_event(SimulationEvent.Kind.RESOURCE_PRODUCED, {"building_id": building.id, "resources": produced, "cargo_ids": Array(range(first_cargo_id, _context.state.next_cargo_id), TYPE_INT, &"", null)})


func _fell_tree(building: BuildingState) -> void:
	if building.target_tree_id == -1:
		return
	for tree in _context.state.trees:
		if tree.id == building.target_tree_id:
			tree.growth_done = 0
			tree.reserved_by = -1
			_growing.append(tree)
	building.target_tree_id = -1


func _abort_cycle(building: BuildingState) -> void:
	var recipe := _context.get_recipe(building.active_recipe_id)
	for resource_id in recipe.inputs:
		_ledger.add(resource_id, recipe.inputs[resource_id])
	for tree in _context.state.trees:
		if tree.reserved_by == building.id:
			tree.reserved_by = -1
	building.target_tree_id = -1
	building.active_recipe_id = &""
	building.work_done = 0


func _start_cycle(building: BuildingState, recipe: RecipeDefinition) -> void:
	for resource_id in recipe.inputs:
		_ledger.consume(resource_id, recipe.inputs[resource_id], ResourceLedger.Purpose.PRODUCTION)
	if recipe.requires_mature_tree:
		var tree := _find_tree(building.cell)
		tree.reserved_by = building.id
		building.target_tree_id = tree.id
	building.active_recipe_id = recipe.id
	building.work_done = 0


func _get_candidates(building: BuildingState) -> Array[RecipeDefinition]:
	var candidates: Array[RecipeDefinition] = []
	if not building.is_operational():
		return candidates
	var allowed := _context.get_level_definition(building).recipe_ids
	if building.selected_recipe_id != &"" and allowed.has(building.selected_recipe_id):
		candidates.append(_context.get_recipe(building.selected_recipe_id))
		return candidates
	for recipe_id in allowed:
		candidates.append(_context.get_recipe(recipe_id))
	return candidates


func _rank_recipes(building: BuildingState, capacities: Dictionary[StringName, int]) -> Array[RecipeDefinition]:
	var candidates := _get_candidates(building)
	if candidates.size() < 2:
		return candidates
	var ranked: Array[RecipeDefinition] = []
	var scores: Array[int] = []
	for recipe in candidates:
		var score := _get_stock_score(recipe, capacities)
		var index := 0
		while index < ranked.size() and scores[index] <= score:
			index += 1
		ranked.insert(index, recipe)
		scores.insert(index, score)
	return ranked


func _get_stock_score(recipe: RecipeDefinition, capacities: Dictionary[StringName, int]) -> int:
	var score := SimulationContext.WORK_SCALE
	for resource_id in recipe.outputs:
		var capacity: int = capacities.get(resource_id, 0)
		if capacity > 0:
			var priority := maxi(1, _context.get_resource(resource_id).automatic_priority)
			var stock: int = _ledger.get_amount(resource_id) + _carried.get(resource_id, 0)
			score = mini(score, stock * SimulationContext.WORK_SCALE / (capacity * priority))
	return score


func _find_obstacle(building: BuildingState, recipe: RecipeDefinition, capacities: Dictionary[StringName, int]) -> BuildingState.BlockReason:
	if _get_season_permille(recipe, _context.get_season()) <= 0:
		return BuildingState.BlockReason.OUT_OF_SEASON
	var has_room := recipe.outputs.is_empty()
	for resource_id in recipe.outputs:
		var capacity: int = capacities.get(resource_id, 0)
		if recipe.outputs.size() == 1 and _context.get_resource(resource_id).category == SimulationContext.MATERIAL:
			has_room = has_room or _get_room_left(resource_id, capacity) >= recipe.outputs[resource_id]
		elif _ledger.get_amount(resource_id) + _carried.get(resource_id, 0) < capacity:
			has_room = true
	if not has_room:
		return BuildingState.BlockReason.STORAGE_FULL
	for resource_id in recipe.inputs:
		if _ledger.get_spendable(resource_id, ResourceLedger.Purpose.PRODUCTION) < recipe.inputs[resource_id]:
			return BuildingState.BlockReason.MISSING_INPUTS
	if recipe.requires_mature_tree and not _has_free_tree():
		return BuildingState.BlockReason.NO_MATURE_TREES
	return BuildingState.BlockReason.NONE


func _find_block_reason(building: BuildingState, workers: int, capacities: Dictionary[StringName, int]) -> BuildingState.BlockReason:
	if building.level == 0:
		return BuildingState.BlockReason.UNDER_CONSTRUCTION
	if not building.is_enabled:
		return BuildingState.BlockReason.DISABLED
	if _context.get_level_definition(building).worker_slots == 0:
		return BuildingState.BlockReason.NONE
	if workers == 0:
		return BuildingState.BlockReason.NO_WORKERS
	if building.active_recipe_id != &"":
		if _get_season_permille(_context.get_recipe(building.active_recipe_id), _context.get_season()) <= 0:
			return BuildingState.BlockReason.OUT_OF_SEASON
		return BuildingState.BlockReason.NONE
	var reason := BuildingState.BlockReason.NONE
	for recipe in _get_candidates(building):
		var obstacle := _find_obstacle(building, recipe, capacities)
		if reason == BuildingState.BlockReason.NONE or reason == BuildingState.BlockReason.STORAGE_FULL:
			reason = obstacle
	return reason


func _has_free_tree() -> bool:
	for tree in _context.state.trees:
		if tree.reserved_by == -1 and tree.is_mature():
			return true
	return false


func _find_tree(origin: Vector2i) -> TreeState:
	var best: TreeState = null
	var best_distance := 0
	for tree in _context.state.trees:
		if tree.reserved_by != -1 or not tree.is_mature():
			continue
		var distance := absi(tree.cell.x - origin.x) + absi(tree.cell.y - origin.y)
		if best == null or distance < best_distance:
			best = tree
			best_distance = distance
	return best


func _get_season_permille(recipe: RecipeDefinition, season: SeasonDefinition) -> int:
	return recipe.season_permille.get(season.id, SimulationContext.PERMILLE)
