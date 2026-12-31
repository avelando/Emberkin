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
var _routes: RouteSystem
var _hauls: HaulSystem
var _roads: RoadSystem
var _producers: Dictionary[int, int] = {}
var _builders: Dictionary[int, int] = {}
var _commands_run := 0
var _has_waiting_homes := false


func _init(game_catalog: GameCatalog, village_state: VillageState) -> void:
	_context = SimulationContext.new(game_catalog, village_state)
	_ledger = ResourceLedger.new(_context)
	_workforce = WorkforceSystem.new(_context)
	_validator = PlacementValidator.new(_context, _ledger)
	_construction = ConstructionSystem.new(_context, _ledger, _validator)
	_routes = RouteSystem.new(_context)
	_hauls = HaulSystem.new(_context, _ledger, _routes)
	_roads = RoadSystem.new(_context, _ledger, _validator)
	_production = ProductionSystem.new(_context, _ledger, _hauls)
	_meals = MealSystem.new(_context, _ledger)
	_population = PopulationSystem.new(_context, _ledger)
	_seasons = SeasonSystem.new(_context)
	_needs = NeedsSystem.new(_context, _ledger, _meals)
	_households = HouseholdSystem.new(_context, _population, ServiceSystem.new(_context, _workforce, _routes), _workforce, _ledger)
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
	_routes.sync()
	_count_workers()
	_production.track_growing_trees()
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


func place_road(cells: Array[Vector2i], road_id: StringName) -> CommandResult:
	return _finish_command(_roads.place(cells, road_id))


func remove_road(cells: Array[Vector2i]) -> CommandResult:
	return _finish_command(_roads.remove(cells))


func check_road(cell: Vector2i, road_id: StringName) -> CommandResult:
	return _roads.check(cell, road_id)


func get_roads() -> Array[Dictionary]:
	return _roads.get_roads()


func get_road_types() -> Array[Dictionary]:
	return _roads.get_types()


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
		"people_fed": food["people_fed"],
		"stock_minutes": food["stock_minutes"],
		"foods": food["foods"],
		"needs": get_needs(),
	}


func get_build_preview(definition_id: StringName) -> Dictionary:
	return _food_reports.get_build_preview(definition_id)


func get_cargo_in_transit() -> Array[Dictionary]:
	return _hauls.get_cargo()


func get_reach_preview(definition_id: StringName, cell: Vector2i) -> Dictionary:
	_routes.sync()
	return _households.get_reach_preview(definition_id, cell)


func get_style_options(_villager_id: int) -> Dictionary:
	return {}


func get_requests() -> Array[Dictionary]:
	return []


func find_invariant_violations() -> PackedStringArray:
	return InvariantChecker.new(_context, _ledger, _workforce).find_violations()


func _finish_command(result: CommandResult) -> CommandResult:
	if result.is_ok():
		_commands_run += 1
		_refresh()
		_flush_events()
	return result


func _advance_step(limit_ms: int) -> int:
	var comfort := _needs.get_comfort_permille()
	var jobs := _production.collect_tree_jobs()
	jobs.append_array(_construction.collect_jobs(_builders, comfort))
	jobs.append_array(_production.collect_jobs(_producers, comfort))
	jobs.append_array(_households.collect_jobs(_producers, comfort))
	var welcoming := _population.can_welcome(comfort)
	var next_event := mini(_seasons.get_time_to_next_event(), _needs.get_time_to_consumption())
	if welcoming:
		next_event = mini(next_event, _population.get_time_to_arrival())
	for job in jobs:
		next_event = mini(next_event, job.get_time_to_goal())
	var elapsed := 0
	while true:
		var target := mini(limit_ms, next_event) - elapsed
		var delivery := _hauls.get_time_to_next_arrival(target + 1)
		var step := mini(target, delivery)
		_pass_time(step, jobs, welcoming)
		elapsed += step
		if elapsed == next_event:
			_resolve_events()
			break
		if step == delivery and _receive_cargo(comfort, welcoming):
			break
		if elapsed == limit_ms:
			break
	return elapsed


func _pass_time(step: int, jobs: Array[WorkJob], welcoming: bool) -> void:
	state.elapsed_ms += step
	state.season_elapsed_ms += step
	state.consumption_elapsed_ms += step
	if welcoming:
		state.arrival_elapsed_ms += step
	for job in jobs:
		job.accrue(step)


func _receive_cargo(comfort: int, welcoming: bool) -> bool:
	var commands := _commands_run
	var delivered := _hauls.resolve_arrivals()
	var matters := delivered.has(SimulationContext.WINTER_CLOTHES) or _production.is_awaited(delivered)
	if _has_waiting_homes and _households.evolve_next():
		_refresh_assignments()
		matters = true
	if not matters and delivered.any(_context.food_ids.has):
		matters = welcoming != _population.can_welcome(comfort)
	if matters:
		_refresh_work()
	_flush_events()
	return matters or commands != _commands_run


func _resolve_events() -> void:
	var season_index := state.season_index
	_seasons.resolve()
	_needs.resolve_consumption()
	_hauls.resolve_arrivals()
	var completed := _construction.complete_finished()
	if completed:
		_routes.sync()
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
	_routes.sync()
	_refresh_assignments()
	_refresh_work()


func _refresh_assignments() -> void:
	_construction.update_active_sites()
	_workforce.reconcile()
	_population.assign_homes()


func _refresh_work() -> void:
	_needs.dress_villagers()
	_evolve_households()
	_has_waiting_homes = _households.has_waiting_homes()
	_count_workers()
	_construction.consume_due_stages(_builders)
	var capacities := _routes.get_capacities()
	_production.start_cycles(_producers, capacities)
	_production.update_block_reasons(_producers, capacities)
	if not _population.can_welcome(_needs.get_comfort_permille()):
		state.arrival_elapsed_ms = 0


func _count_workers() -> void:
	_producers.clear()
	_builders.clear()
	_workforce.count_workers(_producers, _builders)


func _evolve_households() -> void:
	while _households.evolve_next():
		_refresh_assignments()


func _flush_events() -> void:
	var events := _context.pending_events.duplicate()
	_context.pending_events.clear()
	for event: SimulationEvent in events:
		event_raised.emit(event)
