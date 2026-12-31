class_name VillageSimulation
extends RefCounted

signal event_raised(event: SimulationEvent)

var catalog: GameCatalog:
	get:
		return _context.catalog
var state: VillageState:
	get:
		return _context.state

var _context: SimulationContext
var _ledger: ResourceLedger
var _workforce: WorkforceSystem
var _validator: PlacementValidator
var _construction: ConstructionSystem
var _production: ProductionSystem
var _population: PopulationSystem
var _seasons: SeasonSystem
var _needs: NeedsSystem
var _meals: MealSystem
var _households: HouseholdSystem
var _food_reports: FoodReportSystem
var _gathering: GatheringSystem
var _reports: StorageReportSystem


func _init(game_catalog: GameCatalog, village_state: VillageState) -> void:
	_context = SimulationContext.new(game_catalog, village_state)
	_ledger = ResourceLedger.new(_context)
	_workforce = WorkforceSystem.new(_context)
	_validator = PlacementValidator.new(_context, _ledger)
	_construction = ConstructionSystem.new(_context, _ledger, _validator)
	_production = ProductionSystem.new(_context, _ledger)
	_meals = MealSystem.new(_context, _ledger)
	_population = PopulationSystem.new(_context, _ledger)
	_seasons = SeasonSystem.new(_context)
	_needs = NeedsSystem.new(_context, _ledger, _meals)
	_households = HouseholdSystem.new(_context, _population, ServiceSystem.new(_context, _workforce), _workforce, _ledger)
	_food_reports = FoodReportSystem.new(_context, _ledger, _workforce, _production)
	_gathering = GatheringSystem.new(_context, _ledger, _production)
	_reports = StorageReportSystem.new(_context, _ledger)


static func create_new(game_catalog: GameCatalog, random_seed: int) -> VillageSimulation:
	return restore(game_catalog, NewGameFactory.create_state(game_catalog, random_seed))


static func restore(game_catalog: GameCatalog, village_state: VillageState) -> VillageSimulation:
	var simulation := VillageSimulation.new(game_catalog, village_state)
	simulation._refresh()
	simulation._context.pending_events.clear()
	return simulation


func advance(delta_ms: int) -> void:
	var remaining := delta_ms
	while remaining > 0:
		remaining -= _advance_step(remaining)


func set_profession_count(profession_id: StringName, count: int) -> CommandResult:
	return _finish_command(_workforce.set_profession_count(profession_id, count))


func place_building(definition_id: StringName, cell: Vector2i) -> CommandResult:
	return _finish_command(_construction.place(definition_id, cell))


func upgrade_building(building_id: int) -> CommandResult:
	return _finish_command(_construction.upgrade(building_id))


func cancel_construction(building_id: int) -> CommandResult:
	return _finish_command(_construction.cancel(building_id))


func demolish_building(building_id: int) -> CommandResult:
	return _finish_command(_construction.demolish(building_id))


func set_building_enabled(building_id: int, enabled: bool) -> CommandResult:
	var building := state.find_building(building_id)
	if building == null:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	building.is_enabled = enabled
	return _finish_command(CommandResult.success())


func select_recipe(building_id: int, recipe_id: StringName) -> CommandResult:
	return _finish_command(_production.select_recipe(building_id, recipe_id))


func set_protected_stock(resource_id: StringName, amount: int) -> CommandResult:
	if catalog.get_resource(resource_id) == null:
		return CommandResult.failure(CommandResult.Code.UNKNOWN_TARGET)
	if amount < 0:
		return CommandResult.failure(CommandResult.Code.INVALID_VALUE)
	state.protected_stock[resource_id] = amount
	return _finish_command(CommandResult.success())


func collect_spot(spot_id: int) -> CommandResult:
	return _finish_command(_gathering.collect(spot_id))


func equip_style(_villager_id: int, _slot: StringName, _value: int) -> CommandResult:
	return CommandResult.failure(CommandResult.Code.NOT_ALLOWED)


func check_placement(definition_id: StringName, cell: Vector2i) -> CommandResult:
	return _validator.check_placement(definition_id, cell)


func check_upgrade(building_id: int) -> CommandResult:
	return _validator.check_upgrade(building_id)


func get_amount(resource_id: StringName) -> int:
	return _ledger.get_amount(resource_id)


func get_available(resource_id: StringName) -> int:
	return _ledger.get_available(resource_id)


func get_capacity(resource_id: StringName) -> int:
	return _ledger.get_capacity(resource_id)


func get_population_summary() -> Dictionary:
	return _population.get_summary(_workforce)


func get_construction_progress(building_id: int) -> float:
	var building := state.find_building(building_id)
	if building == null or building.construction == null:
		return 0.0
	return float(building.construction.work_done) / float(building.construction.work_required)


func get_production_progress(building_id: int) -> float:
	var building := state.find_building(building_id)
	if building == null or building.active_recipe_id == &"":
		return 0.0
	return float(building.work_done) / float(_production.get_required_work(building))


func get_workers(building_id: int) -> Array[VillagerState]:
	var workers: Array[VillagerState] = []
	for villager in state.villagers:
		if villager.workplace_id == building_id:
			workers.append(villager)
	return workers


func get_worker_slots(building_id: int) -> int:
	var building := state.find_building(building_id)
	if building == null:
		return 0
	return _workforce.get_production_slots(building) + _workforce.get_builder_slots(building)


func get_season() -> SeasonDefinition:
	return _context.get_season()


func get_next_season() -> SeasonDefinition:
	return _context.get_next_season()


func get_season_remaining_ms() -> int:
	return _seasons.get_remaining_ms()


func get_comfort_permille() -> int:
	return _needs.get_comfort_permille()


func get_needs() -> Array[Dictionary]:
	return _needs.get_needs(_population, _seasons.get_remaining_ms())


func get_food_report() -> Dictionary:
	return _food_reports.get_food_report()


func get_feeding_report(building_id: int) -> Dictionary:
	return _food_reports.get_feeding_report(building_id)


func get_household_report(building_id: int) -> Dictionary:
	return _households.get_report(building_id)


func get_service_report(service_id: StringName) -> Dictionary:
	return _households.get_service_report(service_id)


func get_water_cells() -> Array[Vector2i]:
	return catalog.map.water_cells.duplicate()


func get_mountain_cells() -> Array[Vector2i]:
	return catalog.map.mountain_cells.duplicate()


func get_gathering_spots() -> Array[Dictionary]:
	return _gathering.get_spots()


func get_storage_report(building_id: int) -> Dictionary:
	return _reports.get_storage_report(building_id)


func get_village_overview() -> Dictionary:
	var population := _population.get_summary(_workforce)
	var levels := {}
	for household in _population.get_households():
		levels[household.level] = levels.get(household.level, 0) + 1
	var food := _food_reports.get_food_report()
	return {
		"population": population["total"],
		"housing_capacity": population["housing_capacity"],
		"professions": population["professions"],
		"households_by_level": levels,
		"comfort": _needs.get_comfort_permille(),
		"happiness": get_happiness_permille(),
		"health": 0,
		"people_fed": food["people_fed"],
		"stock_minutes": food["stock_minutes"],
		"foods": food["foods"],
		"needs": get_needs(),
	}


func get_happiness_permille() -> int:
	return 0


func get_build_preview(definition_id: StringName) -> Dictionary:
	return _food_reports.get_build_preview(definition_id)


func get_cargo_in_transit() -> Array[Dictionary]:
	return []


func get_reach_preview(_definition_id: StringName, _cell: Vector2i) -> Dictionary:
	return {}


func get_style_options(_villager_id: int) -> Dictionary:
	return {}


func get_requests() -> Array[Dictionary]:
	return []


func find_invariant_violations() -> PackedStringArray:
	return InvariantChecker.new(_context, _ledger, _workforce).find_violations()


func _finish_command(result: CommandResult) -> CommandResult:
	if result.is_ok():
		_refresh()
		_flush_events()
	return result


func _advance_step(limit_ms: int) -> int:
	var comfort := _needs.get_comfort_permille()
	var producers: Dictionary[int, int] = {}
	var builders: Dictionary[int, int] = {}
	_workforce.count_workers(producers, builders)
	var jobs := _production.collect_tree_jobs()
	jobs.append_array(_construction.collect_jobs(builders, comfort))
	jobs.append_array(_production.collect_jobs(producers, comfort))
	jobs.append_array(_households.collect_jobs(producers, comfort))
	var welcoming := _population.can_welcome(comfort)
	var next_event := mini(_seasons.get_time_to_next_event(), _needs.get_time_to_consumption())
	if welcoming:
		next_event = mini(next_event, _population.get_time_to_arrival())
	for job in jobs:
		next_event = mini(next_event, job.get_time_to_goal())
	var step := mini(limit_ms, next_event)
	state.elapsed_ms += step
	state.season_elapsed_ms += step
	state.consumption_elapsed_ms += step
	if welcoming:
		state.arrival_elapsed_ms += step
	for job in jobs:
		job.accrue(step)
	if step == next_event:
		_resolve_events()
	return step


func _resolve_events() -> void:
	var season_index := state.season_index
	_seasons.resolve()
	_needs.resolve_consumption()
	var completed := _construction.complete_finished()
	_production.complete_finished()
	if completed or state.season_index != season_index:
		_refresh_assignments()
	_evolve_households()
	var arrived := _population.resolve_arrival(_needs.get_comfort_permille())
	if arrived:
		_refresh_assignments()
	_refresh_work()
	_flush_events()


func _refresh() -> void:
	_refresh_assignments()
	_refresh_work()


func _refresh_assignments() -> void:
	_construction.update_active_sites()
	_workforce.reconcile()
	_population.assign_homes()


func _refresh_work() -> void:
	_needs.dress_villagers()
	_evolve_households()
	var producers: Dictionary[int, int] = {}
	var builders: Dictionary[int, int] = {}
	_workforce.count_workers(producers, builders)
	_construction.consume_due_stages(builders)
	var capacities := _ledger.get_capacities()
	_production.start_cycles(producers, capacities)
	_production.update_block_reasons(producers, capacities)
	if not _population.can_welcome(_needs.get_comfort_permille()):
		state.arrival_elapsed_ms = 0


func _evolve_households() -> void:
	while _households.evolve_next():
		_refresh_assignments()


func _flush_events() -> void:
	var events := _context.pending_events.duplicate()
	_context.pending_events.clear()
	for event: SimulationEvent in events:
		event_raised.emit(event)
