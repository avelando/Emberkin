class_name RichVillage
extends RefCounted


static func create() -> VillageState:
	var state := VillageState.new()
	state.random_seed = -9223372036854775807 - 1
	state.random_state = 9223372036854775807
	state.elapsed_ms = 123456789012
	state.season_index = 3
	state.season_elapsed_ms = 45000
	state.year = 4
	state.consumption_elapsed_ms = 1500
	state.arrival_elapsed_ms = 2500
	state.hunger_permille = 150
	state.cold_permille = 80
	state.next_villager_id = 10
	state.next_building_id = 10
	state.next_construction_sequence = 5
	state.amounts = {&"wood": 40, &"grain": 25}
	state.reserved = {&"wood": 12}
	state.protected_stock = {&"grain": 10}
	state.last_meal = {&"grain": 3}
	state.overflow_allowance = {&"wood": 40}
	var worker := VillagerState.new()
	worker.id = 1
	worker.given_name = "Aurélia \"Ember\"\nJoão"
	worker.appearance = {&"skin": 2, &"hair": 0}
	worker.profession_id = &"farmer"
	worker.workplace_id = 2
	worker.home_id = 3
	worker.has_winter_clothes = true
	var newcomer := VillagerState.new()
	newcomer.id = 9
	newcomer.given_name = "Bo"
	state.villagers = [worker, newcomer]
	var farm := BuildingState.new()
	farm.id = 2
	farm.definition_id = &"farm"
	farm.cell = Vector2i(4, 7)
	farm.level = 1
	farm.is_enabled = false
	farm.selected_recipe_id = &"grow_grain"
	farm.active_recipe_id = &"grow_flax"
	farm.work_done = 777
	farm.target_tree_id = 0
	farm.block_reason = BuildingState.BlockReason.OUT_OF_SEASON
	farm.last_meal = {&"grain": 2}
	farm.evolution_ms = 1234
	var site := BuildingState.new()
	site.id = 3
	site.definition_id = &"house"
	site.cell = Vector2i(0, 27)
	site.construction = ConstructionState.new()
	site.construction.sequence = 4
	site.construction.target_level = 1
	site.construction.work_done = 30000
	site.construction.work_required = 60000000
	site.construction.stages_consumed = 2
	site.construction.cost = {&"wood": 24}
	site.construction.reserved = {&"wood": 12}
	site.construction.is_active = true
	state.buildings = [farm, site]
	var tree := TreeState.new()
	tree.id = 0
	tree.cell = Vector2i(1, 2)
	tree.tree_kind = &"pine"
	tree.growth_done = 10
	tree.growth_required = 480000
	tree.reserved_by = 2
	state.trees = [tree]
	var spot := SpotState.new()
	spot.id = 1
	spot.kind = &"branches"
	spot.cell = Vector2i(2, 3)
	spot.amount = 4
	spot.updated_ms = 90000
	state.spots = [spot]
	state.next_cargo_id = 3
	var cargo := CargoState.new()
	cargo.id = 2
	cargo.from_building_id = 0
	cargo.to_building_id = 2
	cargo.resource_id = &"grain"
	cargo.amount = 5
	cargo.departure_ms = 90000
	cargo.arrival_ms = 2000000000
	state.cargo = [cargo]
	var road := RoadState.new()
	road.cell = Vector2i(3, 4)
	road.road_id = &"stone"
	state.roads = [road]
	state.road_credit = {&"stone": 2}
	return state


static func create_catalog() -> GameCatalog:
	var catalog := GameCatalog.new()
	catalog.map = MapDefinition.new()
	for resource_id: StringName in [&"wood", &"grain"]:
		var resource := ResourceDefinition.new()
		resource.id = resource_id
		catalog.resources.append(resource)
	var profession := ProfessionDefinition.new()
	profession.id = &"farmer"
	catalog.professions = [profession]
	var spot := GatheringSpotDefinition.new()
	spot.id = &"branches"
	catalog.spots = [spot]
	var road := RoadDefinition.new()
	road.id = &"stone"
	catalog.roads = [road]
	for recipe_id: StringName in [&"grow_grain", &"grow_flax"]:
		var recipe := RecipeDefinition.new()
		recipe.id = recipe_id
		catalog.recipes.append(recipe)
	for building_id: StringName in [&"farm", &"house"]:
		var building := BuildingDefinition.new()
		building.id = building_id
		building.levels = [BuildingLevelDefinition.new()]
		catalog.buildings.append(building)
	for index in 4:
		catalog.seasons.append(SeasonDefinition.new())
	return catalog


static func fingerprint(state: VillageState) -> String:
	return JSON.stringify(VillageStateCodec.encode(state), "", false)
