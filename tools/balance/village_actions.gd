class_name VillageActions
extends RefCounted

const BUILDER: StringName = &"builder"
const FARMER: StringName = &"farmer"
const LUMBERJACK: StringName = &"lumberjack"
const TAILOR: StringName = &"tailor"
const FISHER: StringName = &"fisher"
const HEALER: StringName = &"healer"
const ENTERTAINER: StringName = &"entertainer"
const CARPENTER: StringName = &"carpenter"
const MINER: StringName = &"miner"
const MATERIALS: Array[StringName] = [&"plank", &"stone", &"iron"]
const FOODS: Array[StringName] = [&"grain", &"fish", &"fruit"]
const TERRAIN_FAILURES: Array[CommandResult.Code] = [
	CommandResult.Code.OUT_OF_BOUNDS,
	CommandResult.Code.OVERLAPS_BUILDING,
	CommandResult.Code.BLOCKED_TERRAIN,
	CommandResult.Code.NEEDS_WATER,
	CommandResult.Code.NEEDS_MOUNTAIN,
]

var simulation: VillageSimulation
var _cells: Array[Vector2i] = []


func _init(village: VillageSimulation) -> void:
	simulation = village
	var map := village.catalog.map
	for y in map.size.y:
		for x in map.size.x:
			_cells.append(Vector2i(x, y))
	var centre := map.campfire_cell
	_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var first := a.distance_squared_to(centre)
		var second := b.distance_squared_to(centre)
		return first < second if first != second else a < b)


func get_population() -> int:
	return simulation.state.villagers.size()


func find_buildings(definition_id: StringName) -> Array[BuildingState]:
	var found: Array[BuildingState] = []
	for building in simulation.state.buildings:
		if building.definition_id == definition_id:
			found.append(building)
	return found


func count(definition_id: StringName) -> int:
	return find_buildings(definition_id).size()


func get_best_level(definition_id: StringName) -> int:
	var level := 0
	for building in find_buildings(definition_id):
		level = maxi(level, building.level)
	return level


func get_slots(profession_id: StringName, include_sites: bool = true) -> int:
	var slots := 0
	for building in simulation.state.buildings:
		var definition := simulation.catalog.get_building(building.definition_id)
		if definition.profession_id != profession_id:
			continue
		if building.level > 0:
			slots += definition.get_level(building.level).worker_slots
		elif include_sites:
			slots += definition.get_level(1).worker_slots
	return slots


func count_sites() -> int:
	var sites := 0
	for building in simulation.state.buildings:
		sites += int(building.is_under_construction())
	return sites


func get_builder_demand() -> int:
	var demand := 0
	for building in simulation.state.buildings:
		if building.construction != null and building.construction.is_active:
			demand += simulation.catalog.get_building(building.definition_id).builder_slots
	return demand


func get_house_capacity() -> int:
	var capacity := 0
	for building in find_buildings(&"house"):
		capacity += simulation.catalog.get_building(&"house").get_level(maxi(1, building.level)).housing_capacity
	return capacity


func place(definition_id: StringName) -> CommandResult:
	var last := CommandResult.failure(CommandResult.Code.OUT_OF_BOUNDS)
	for cell in _cells:
		var check := simulation.check_placement(definition_id, cell)
		if check.is_ok():
			return simulation.place_building(definition_id, cell)
		if not TERRAIN_FAILURES.has(check.code):
			return check
		last = check
	return last


func upgrade(definition_id: StringName) -> bool:
	var candidates := find_buildings(definition_id)
	candidates.sort_custom(func(a: BuildingState, b: BuildingState) -> bool:
		return a.level < b.level if a.level != b.level else a.id < b.id)
	for building in candidates:
		if simulation.check_upgrade(building.id).is_ok():
			return simulation.upgrade_building(building.id).is_ok()
	return false


func find_upgrade_obstacle(definition_id: StringName) -> CommandResult:
	for building in find_buildings(definition_id):
		var check := simulation.check_upgrade(building.id)
		if check.code != CommandResult.Code.ALREADY_UNDER_CONSTRUCTION and check.code != CommandResult.Code.MAX_LEVEL_REACHED:
			return check
	return null


func assign(targets: Dictionary) -> void:
	var professions := simulation.get_population_summary()["professions"] as Dictionary
	var remaining := get_population()
	var wanted := {}
	for profession_id: StringName in targets:
		var amount := clampi(int(targets[profession_id]), 0, remaining)
		wanted[profession_id] = amount
		remaining -= amount
	for profession_id: StringName in professions:
		if int(professions[profession_id]["assigned"]) > int(wanted.get(profession_id, 0)):
			simulation.set_profession_count(profession_id, int(wanted.get(profession_id, 0)))
	for profession_id: StringName in wanted:
		simulation.set_profession_count(profession_id, wanted[profession_id])


func select_recipe(definition_id: StringName, recipe_id: StringName) -> void:
	for building in find_buildings(definition_id):
		if building.level > 0 and building.selected_recipe_id != recipe_id:
			simulation.select_recipe(building.id, recipe_id)


func get_fill(resource_id: StringName) -> float:
	return float(simulation.get_amount(resource_id)) / float(maxi(1, simulation.get_capacity(resource_id)))


func get_food_fill() -> float:
	var amount := 0
	var capacity := 0
	for food_id in FOODS:
		amount += simulation.get_amount(food_id)
		capacity += simulation.get_capacity(food_id)
	return float(amount) / float(maxi(1, capacity))


func count_evolved(level: int) -> int:
	var found := 0
	for building in find_buildings(&"house"):
		found += int(building.level >= level)
	return found


func count_full_houses() -> int:
	var found := 0
	for building in find_buildings(&"house"):
		var report := simulation.get_household_report(building.id)
		found += int(not report.is_empty() and report["residents"] >= report["capacity"])
	return found


func get_service_workers(definition_id: StringName) -> int:
	var definition := simulation.catalog.get_building(definition_id)
	var per_worker := definition.get_level(maxi(1, get_best_level(definition_id))).service_capacity_per_worker
	return ceili(float(get_population()) / float(per_worker))


func pause_surplus(definition_id: StringName, workers: int) -> void:
	var covered := 0
	for building in find_buildings(definition_id):
		if building.level == 0:
			continue
		var wanted := covered < workers
		if building.is_enabled != wanted:
			simulation.set_building_enabled(building.id, wanted)
		if wanted:
			covered += simulation.catalog.get_building(definition_id).get_level(building.level).worker_slots


func get_need_severity(need_id: StringName) -> int:
	for need in simulation.get_needs():
		if need["id"] == need_id:
			return need["severity"]
	return -1


func get_rate_per_worker(definition_id: StringName, recipe_id: StringName, resource_id: StringName, season: SeasonDefinition) -> float:
	var recipe := simulation.catalog.get_recipe(recipe_id)
	var level := get_best_level(definition_id)
	var productivity := simulation.catalog.get_building(definition_id).get_level(maxi(1, level)).productivity_permille
	var seasonal: int = recipe.season_permille.get(season.id, 1000)
	return recipe.outputs[resource_id] * 60.0 / recipe.work_seconds * productivity / 1000.0 * seasonal / 1000.0


func gather() -> void:
	for spot in simulation.get_gathering_spots():
		if spot["amount"] > 0:
			simulation.collect_spot(spot["id"])


func find_missing_materials() -> Dictionary[StringName, bool]:
	var missing: Dictionary[StringName, bool] = {}
	for building in simulation.state.buildings:
		var report := simulation.get_household_report(building.id)
		if report.is_empty():
			continue
		for resource_id: StringName in report["materials"]:
			var material: Dictionary = report["materials"][resource_id]
			if material["available"] < material["required"]:
				missing[resource_id] = true
	return missing


func build_material_chain() -> bool:
	if count(&"house") == 0:
		return false
	for definition_id: StringName in [&"sawmill", &"mine"]:
		if count(definition_id) == 0 and place(definition_id).is_ok():
			return true
	if _outgrows_storage() and upgrade(&"stockyard"):
		return true
	if count(&"sawmill") == 1 and get_population() >= 30 and get_fill(&"plank") < 0.2:
		return place(&"sawmill").is_ok()
	return false


func add_material_targets(targets: Dictionary) -> void:
	var limit := maxi(2, get_population() / 7)
	var planks := get_fill(&"plank") < 0.9 and get_fill(&"wood") > 0.15
	var minerals := get_fill(&"stone") < 0.9 or (get_best_level(&"mine") >= 2 and get_fill(&"iron") < 0.9)
	targets[CARPENTER] = mini(limit, get_slots(CARPENTER, false)) if planks else 0
	targets[MINER] = mini(limit, get_slots(MINER, false)) if minerals else 0


func _outgrows_storage() -> bool:
	for building in simulation.state.buildings:
		var next := simulation.catalog.get_building(building.definition_id).get_level(building.level + 1)
		if next == null:
			continue
		for resource_id in next.cost:
			if MATERIALS.has(resource_id) and next.cost[resource_id] > simulation.get_capacity(resource_id):
				return true
	return false


func get_food_demand_per_minute() -> float:
	return get_population() * 60.0 / simulation.catalog.balance.consumption_interval_seconds


func get_firewood_demand_per_minute(season: SeasonDefinition) -> float:
	var per_interval := get_population() * season.firewood_per_ten_villagers / 10.0
	return per_interval * 60.0 / simulation.catalog.balance.consumption_interval_seconds
