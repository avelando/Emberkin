class_name FoodReportSystem
extends RefCounted

var _context: SimulationContext
var _ledger: ResourceLedger
var _workforce: WorkforceSystem
var _production: ProductionSystem


func _init(context: SimulationContext, ledger: ResourceLedger, workforce: WorkforceSystem, production: ProductionSystem) -> void:
	_context = context
	_ledger = ledger
	_workforce = workforce
	_production = production


func get_food_report() -> Dictionary:
	var produced := _sum_production()
	var people := _context.state.villagers.size()
	var foods := {}
	var total_milli := 0
	var stock := 0
	for food_id in _context.food_ids:
		var milli: int = produced.get(food_id, 0)
		total_milli += milli
		stock += _ledger.get_available(food_id)
		foods[food_id] = {
			"stock": _ledger.get_amount(food_id),
			"produced_per_meal": float(milli) / float(SimulationContext.PERMILLE),
			"eaten_per_meal": int(_context.state.last_meal.get(food_id, 0)),
			"people_fed": milli / SimulationContext.PERMILLE,
		}
	var interval := _context.catalog.balance.consumption_interval_seconds
	return {
		"people": people,
		"people_fed": total_milli / SimulationContext.PERMILLE,
		"stock_minutes": stock * interval / (people * 60) if people > 0 else 0,
		"foods": foods,
	}


func get_feeding_report(building_id: int) -> Dictionary:
	var building := _context.state.find_building(building_id)
	if building == null or building.level == 0:
		return {}
	var recipe := _find_food_recipe(building)
	if recipe == null:
		return {}
	var food_id := _context.get_food_output(recipe)
	var comfort := NeedsSystem.compute_comfort_permille(_context)
	var season := _context.get_season()
	var slots := _context.get_level_definition(building).worker_slots
	var workers := _count_producers()
	var now_milli := _get_current_milli(building, int(workers.get(building.id, 0)), comfort)
	var by_season := {}
	for other in _context.catalog.seasons:
		by_season[other.id] = _get_meal_milli(building, recipe, slots, other, comfort) / SimulationContext.PERMILLE
	var village_milli := 0
	var produced := _sum_production()
	for id in produced:
		village_milli += produced[id]
	return {
		"food_id": food_id,
		"people_fed_now": now_milli / SimulationContext.PERMILLE,
		"people_fed_full_staff": _get_meal_milli(building, recipe, slots, season, comfort) / SimulationContext.PERMILLE,
		"people_fed_by_season": by_season,
		"village_share_permille": now_milli * SimulationContext.PERMILLE / village_milli if village_milli > 0 else 0,
	}


func get_build_preview(definition_id: StringName) -> Dictionary:
	var definition := _context.get_building_definition(definition_id)
	if definition == null:
		return {}
	var planned := BuildingState.new()
	planned.definition_id = definition_id
	planned.level = 1
	var recipe := _find_food_recipe(planned)
	if recipe == null:
		return {}
	var comfort := NeedsSystem.compute_comfort_permille(_context)
	var milli := _get_meal_milli(planned, recipe, definition.get_level(1).worker_slots, _context.get_season(), comfort)
	return {"people_fed_full_staff": milli / SimulationContext.PERMILLE}


func _count_producers() -> Dictionary[int, int]:
	var producers: Dictionary[int, int] = {}
	var builders: Dictionary[int, int] = {}
	_workforce.count_workers(producers, builders)
	return producers


func _sum_production() -> Dictionary[StringName, int]:
	var producers := _count_producers()
	var comfort := NeedsSystem.compute_comfort_permille(_context)
	var produced: Dictionary[StringName, int] = {}
	for building in _context.state.buildings:
		var food_id := _get_active_food(building)
		if food_id != &"":
			produced[food_id] = produced.get(food_id, 0) + _get_current_milli(building, int(producers.get(building.id, 0)), comfort)
	return produced


func _get_active_food(building: BuildingState) -> StringName:
	if building.active_recipe_id == &"" or not building.is_operational():
		return &""
	return _context.get_food_output(_context.get_recipe(building.active_recipe_id))


func _get_current_milli(building: BuildingState, workers: int, comfort_permille: int) -> int:
	if _get_active_food(building) == &"":
		return 0
	var recipe := _context.get_recipe(building.active_recipe_id)
	return _get_meal_milli(building, recipe, workers, _context.get_season(), comfort_permille)


func _get_meal_milli(building: BuildingState, recipe: RecipeDefinition, workers: int, season: SeasonDefinition, comfort_permille: int) -> int:
	var rate := _production.get_work_rate(building, recipe, workers, season, comfort_permille)
	var interval_ms := _context.catalog.balance.consumption_interval_seconds * 1000
	return _production.get_output_milli(recipe, _context.get_food_output(recipe), rate, interval_ms)


func _find_food_recipe(building: BuildingState) -> RecipeDefinition:
	var chosen := building.active_recipe_id if building.active_recipe_id != &"" else building.selected_recipe_id
	if chosen != &"":
		var recipe := _context.get_recipe(chosen)
		if _context.get_food_output(recipe) != &"":
			return recipe
	for recipe_id in _context.get_level_definition(building).recipe_ids:
		var recipe := _context.get_recipe(recipe_id)
		if _context.get_food_output(recipe) != &"":
			return recipe
	return null
