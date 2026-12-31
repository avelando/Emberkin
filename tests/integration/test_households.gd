extends SimulationTestCase

const FOODS: Array[StringName] = [&"grain", &"fish", &"fruit"]


func _village_with_houses(count: int) -> VillageSimulation:
	var simulation := new_simulation()
	simulation.set_building_enabled(building_of(simulation, &"campfire").id, false)
	for index in count:
		spawn(simulation, &"house")
	return simulation


func _houses(simulation: VillageSimulation) -> Array[BuildingState]:
	var houses: Array[BuildingState] = []
	for building in simulation.state.buildings:
		if building.definition_id == &"house":
			houses.append(building)
	return houses


func _pantry(simulation: VillageSimulation, amounts: Dictionary) -> void:
	for food_id in FOODS:
		simulation.state.amounts[food_id] = amounts.get(food_id, 0)
	normalize(simulation)


func _serve_services(simulation: VillageSimulation) -> void:
	spawn(simulation, &"bandstand")
	spawn(simulation, &"healer_hut", 3)
	assert_ok(simulation.set_profession_count(&"entertainer", 1), "entertainer")
	assert_ok(simulation.set_profession_count(&"healer", 3), "healers")


func _keep_supplied(simulation: VillageSimulation, duration_ms: int) -> void:
	sustain(simulation, duration_ms, [&"grain", &"fish", &"fruit", &"firewood", &"winter_clothes", &"plank", &"stone", &"iron"])


func test_each_villager_eats_one_unit_and_households_split_the_demand() -> void:
	var simulation := _village_with_houses(2)
	_pantry(simulation, {&"grain": 100, &"fish": 100, &"fruit": 100})
	simulation.advance(2 * MINUTE)
	var houses := _houses(simulation)
	for house in houses:
		assert_equal(house.last_meal, {&"grain": 2, &"fish": 1, &"fruit": 1}, "split among the foods")
	assert_equal(simulation.state.last_meal, {&"grain": 7, &"fish": 4, &"fruit": 4}, "households and camp")
	assert_equal(simulation.get_amount(&"grain"), 93, "one unit each")
	assert_equal(simulation.state.hunger_permille, 0, "fed")
	assert_valid(simulation, "meal")


func test_missing_food_is_covered_by_the_others_in_household_order() -> void:
	var simulation := _village_with_houses(2)
	_pantry(simulation, {&"grain": 100, &"fish": 2})
	simulation.advance(2 * MINUTE)
	var houses := _houses(simulation)
	assert_equal(houses[0].last_meal, {&"grain": 2, &"fish": 2}, "first household gets the fish")
	assert_equal(houses[1].last_meal, {&"grain": 4}, "grain covers the rest")
	assert_equal(simulation.state.hunger_permille, 0, "nobody is hungry")


func test_the_camp_is_served_last_and_shortage_raises_hunger() -> void:
	var simulation := _village_with_houses(2)
	var events := record_events(simulation)
	_pantry(simulation, {&"grain": 5})
	simulation.advance(2 * MINUTE)
	var houses := _houses(simulation)
	assert_equal(houses[0].last_meal, {&"grain": 4}, "first household")
	assert_equal(houses[1].last_meal, {&"grain": 1}, "second household")
	assert_equal(simulation.state.last_meal, {&"grain": 5}, "nothing left for the camp")
	assert_equal(simulation.state.hunger_permille, 100 * 10 / 15, "proportional hunger")
	assert_equal(count_events(events, SimulationEvent.Kind.RESOURCE_SHORTAGE), 1, "one shortage")


func test_services_cover_whole_households_in_order() -> void:
	var simulation := _village_with_houses(3)
	var bandstand := spawn(simulation, &"bandstand")
	assert_equal(simulation.get_service_report(&"fun"), {"capacity_now": 0, "capacity_full_staff": 16, "people_served": 0, "people_total": 15}, "no workers")
	assert_ok(simulation.set_profession_count(&"entertainer", 1), "entertainer")
	assert_equal(simulation.get_service_report(&"fun"), {"capacity_now": 16, "capacity_full_staff": 16, "people_served": 12, "people_total": 15}, "three households")
	var smaller := catalog.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as GameCatalog
	smaller.get_building(&"bandstand").get_level(1).service_capacity_per_worker = 11
	var tight := VillageSimulation.restore(smaller, clone_state(simulation.state))
	assert_equal(tight.get_service_report(&"fun")["people_served"], 8, "households are never split")
	assert_ok(simulation.set_building_enabled(bandstand.id, false), "pause")
	assert_equal(simulation.get_service_report(&"fun")["people_served"], 0, "paused")


func test_full_households_grow_when_every_need_is_met() -> void:
	var simulation := _village_with_houses(1)
	var house := _houses(simulation)[0]
	_serve_services(simulation)
	var events := record_events(simulation)
	_keep_supplied(simulation, 9 * MINUTE)
	assert_equal(house.level, 2, "level two")
	assert_equal(simulation.get_household_report(house.id)["capacity"], 6, "six beds")
	assert_equal(simulation.get_population_summary()["camping"], 9, "campers move in")
	_keep_supplied(simulation, 125 * MINUTE)
	assert_equal(house.level, 3, "level three")
	assert_equal(count_events(events, SimulationEvent.Kind.HOUSE_EVOLVED), 2, "announced")
	var report := simulation.get_household_report(house.id)
	assert_true(report["is_maximum"], "maximum")
	assert_equal(report["next_capacity"], 8, "stays")
	assert_equal(report["needs"], [] as Array[Dictionary], "no more needs")
	assert_valid(simulation, "evolved")


func test_evolution_pauses_without_regressing_and_nobody_loses_a_level() -> void:
	var simulation := _village_with_houses(1)
	var house := _houses(simulation)[0]
	var bandstand := spawn(simulation, &"bandstand")
	assert_ok(simulation.set_profession_count(&"entertainer", 1), "entertainer")
	_keep_supplied(simulation, 5 * MINUTE)
	var progress := house.evolution_ms
	assert_true(progress > 0 and house.level == 1, "under way: %d" % progress)
	assert_ok(simulation.set_building_enabled(bandstand.id, false), "no fun")
	_keep_supplied(simulation, 10 * MINUTE)
	assert_equal(house.evolution_ms, progress, "paused")
	assert_ok(simulation.set_building_enabled(bandstand.id, true), "fun returns")
	_keep_supplied(simulation, 10 * MINUTE)
	assert_equal(house.level, 2, "resumed")
	_pantry(simulation, {})
	simulation.advance(30 * MINUTE)
	assert_equal(house.level, 2, "level kept")
	assert_equal(simulation.get_population_summary()["housed"], 6, "nobody evicted")


func test_only_full_households_progress() -> void:
	var simulation := _village_with_houses(4)
	spawn(simulation, &"bandstand")
	assert_ok(simulation.set_profession_count(&"entertainer", 1), "entertainer")
	_keep_supplied(simulation, 3 * MINUTE)
	var last := _houses(simulation)[3]
	var report := simulation.get_household_report(last.id)
	assert_equal(report["residents"], 3, "one bed free")
	assert_equal(last.evolution_ms, 0, "waits to be full")
	assert_false(report["needs"][0]["is_met"], "occupancy")
	assert_equal(report["needs"][0]["kind"], &"occupancy", "kind")


func test_household_report_lists_the_needs_of_the_next_level() -> void:
	var simulation := _village_with_houses(1)
	var house := _houses(simulation)[0]
	_pantry(simulation, {&"grain": 100})
	simulation.advance(2 * MINUTE)
	var report := simulation.get_household_report(house.id)
	var described := {}
	for need: Dictionary in report["needs"]:
		described[need["id"]] = [need["kind"], need["is_met"], need["required"]]
	assert_equal(described, {
		&"occupancy": [&"occupancy", true, 4],
		&"grain": [&"food", true, 1],
		&"fish": [&"food", false, 1],
		&"fun": [&"service", false, 1],
		&"comfort": [&"comfort", true, 800],
	}, "needs")
	assert_equal(report["progress"], 0.0, "no progress")
	assert_equal(simulation.get_household_report(building_of(simulation, &"campfire").id), {}, "not a house")


func _ready_houses(count: int, materials: Dictionary) -> VillageSimulation:
	var simulation := _village_with_houses(count)
	var bandstand := spawn(simulation, &"bandstand")
	bandstand.is_enabled = false
	assert_ok(simulation.set_profession_count(&"entertainer", 1), "entertainer")
	for resource_id: StringName in [&"plank", &"stone", &"iron"]:
		simulation.state.amounts[resource_id] = materials.get(resource_id, 0)
	_pantry(simulation, {&"grain": 100, &"fish": 100})
	for house in _houses(simulation):
		house.evolution_ms = catalog.get_building(&"house").get_level(2).evolution_seconds * 1000
		house.last_meal = {&"grain": 1, &"fish": 1, &"fruit": 1}
	normalize(simulation)
	return simulation


func _let_evolve(simulation: VillageSimulation) -> void:
	assert_ok(simulation.set_building_enabled(building_of(simulation, &"bandstand").id, true), "fun")
	assert_ok(simulation.set_profession_count(&"entertainer", 1), "entertainer")


func test_evolution_takes_every_material_at_once_or_none() -> void:
	var simulation := _ready_houses(1, {&"plank": 20, &"stone": 9})
	_let_evolve(simulation)
	var house := _houses(simulation)[0]
	var report := simulation.get_household_report(house.id)
	assert_equal([house.level, simulation.get_amount(&"plank"), simulation.get_amount(&"stone")], [1, 20, 9], "nothing taken")
	assert_true(report["is_waiting_for_materials"], "waiting")
	assert_equal(report["progress"], 1.0, "full progress")
	assert_equal(report["materials"], {&"plank": {"required": 20, "available": 20}, &"stone": {"required": 10, "available": 9}}, "materials")
	set_amount(simulation, &"stone", 12)
	assert_equal([house.level, simulation.get_amount(&"plank"), simulation.get_amount(&"stone")], [2, 0, 2], "paid")
	assert_valid(simulation, "paid")


func test_evolution_respects_protected_and_reserved_stock() -> void:
	var simulation := _ready_houses(1, {&"plank": 40, &"stone": 20})
	var farm := spawn(simulation, &"farm")
	assert_ok(simulation.upgrade_building(farm.id), "reserve for the farm")
	_let_evolve(simulation)
	var house := _houses(simulation)[0]
	assert_equal(house.level, 1, "reserved stock is off limits")
	assert_ok(simulation.cancel_construction(farm.id), "release")
	assert_equal(house.level, 2, "released stock is used")
	var guarded := _ready_houses(1, {&"plank": 30, &"stone": 20})
	assert_ok(guarded.set_protected_stock(&"plank", 15), "protect")
	_let_evolve(guarded)
	assert_equal(_houses(guarded)[0].level, 1, "protected stock is off limits")
	assert_ok(guarded.set_protected_stock(&"plank", 10), "relax")
	assert_equal(_houses(guarded)[0].level, 2, "free stock is used")


func test_scarce_materials_go_to_the_lowest_level_and_identifier_first() -> void:
	var simulation := _ready_houses(3, {&"plank": 30, &"stone": 20, &"iron": 8})
	var houses := _houses(simulation)
	houses[0].level = 2
	houses[0].evolution_ms = catalog.get_building(&"house").get_level(3).evolution_seconds * 1000
	houses.remove_at(0)
	simulation.state.amounts[&"plank"] = 20
	simulation.state.amounts[&"stone"] = 10
	normalize(simulation)
	_let_evolve(simulation)
	assert_equal(_houses(simulation).map(func(house: BuildingState) -> int: return house.level), [2, 2, 1], "one house, by identifier")


func test_houses_cannot_be_upgraded_by_hand() -> void:
	var simulation := _village_with_houses(1)
	var house := _houses(simulation)[0]
	stock_up(simulation, [&"wood", &"cloth"])
	var result := simulation.upgrade_building(house.id)
	assert_code(result, CommandResult.Code.NOT_ALLOWED, "refused")
	assert_equal(result.details["reason"], "automatic_evolution", "reason")
	assert_false(house.is_under_construction(), "no builders")


func test_fishing_houses_need_adjacent_water() -> void:
	var simulation := new_simulation()
	var map := catalog.map
	assert_code(simulation.check_placement(&"fishing_house", Vector2i(21, 28)), CommandResult.Code.NEEDS_WATER, "dry land")
	assert_code(simulation.check_placement(&"fishing_house", map.water_cells[0]), CommandResult.Code.BLOCKED_TERRAIN, "not on the river")
	var footprint := catalog.get_building(&"fishing_house").footprint
	for waters: Array[Vector2i] in [map.water_cells, map.sea_cells]:
		var beside := cells_near_campfire(map).filter(func(cell: Vector2i) -> bool:
			var across := Rect2i(cell, footprint).grow_individual(1, 0, 1, 0)
			var along := Rect2i(cell, footprint).grow_individual(0, 1, 0, 1)
			var touches := waters.any(func(water: Vector2i) -> bool: return across.has_point(water) or along.has_point(water))
			return touches and simulation.check_placement(&"fishing_house", cell).is_ok())
		assert_false(beside.is_empty(), "room beside fresh water and beside the sea")
	assert_equal(simulation.get_water_cells(), catalog.map.water_cells, "water is exposed")


func test_the_river_never_cuts_the_village_off() -> void:
	var map := catalog.map
	var water := {}
	for cell in map.water_cells:
		water[cell] = true
	var reached := {map.campfire_cell: true}
	var frontier: Array[Vector2i] = [map.campfire_cell]
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if Rect2i(Vector2i.ZERO, map.size).has_point(next) and not water.has(next) and not reached.has(next):
				reached[next] = true
				frontier.append(next)
	assert_equal(reached.size(), map.size.x * map.size.y - water.size(), "every dry cell is reachable")


func test_a_farm_growing_flax_and_a_planned_building_still_describe_their_food() -> void:
	var simulation := new_simulation()
	simulation.set_building_enabled(building_of(simulation, &"campfire").id, false)
	var farm := spawn(simulation, &"farm")
	assert_ok(simulation.select_recipe(farm.id, &"grow_flax"), "flax")
	assert_ok(simulation.set_profession_count(&"farmer", 4), "farmers")
	var report := simulation.get_feeding_report(farm.id)
	assert_equal([report["food_id"], report["people_fed_now"]], [&"grain", 0], "no food now")
	assert_true(report["people_fed_full_staff"] > 0, "what it could feed")
	assert_equal(simulation.get_build_preview(&"farm")["people_fed_full_staff"], report["people_fed_full_staff"], "preview matches")
	assert_equal(simulation.get_build_preview(&"house"), {}, "not a producer")


func test_orchard_rests_in_winter_and_fishing_continues() -> void:
	var produced := {}
	for season in [0, 3]:
		var simulation := new_simulation()
		simulation.set_building_enabled(building_of(simulation, &"campfire").id, false)
		simulation.state.season_index = season
		var orchard := spawn(simulation, &"orchard")
		var fishing := spawn(simulation, &"fishing_house")
		_pantry(simulation, {&"grain": 100})
		simulation.set_profession_count(&"farmer", 4)
		simulation.set_profession_count(&"fisher", 3)
		produced[season] = [simulation.get_feeding_report(orchard.id)["people_fed_now"], simulation.get_feeding_report(fishing.id)["people_fed_now"]]
	assert_true(produced[0][0] > 0 and produced[3][0] == 0, "orchard %s" % produced)
	assert_true(produced[3][1] > 0 and produced[3][1] < produced[0][1], "fishing %s" % produced)


func test_reports_match_what_the_simulation_produces() -> void:
	var simulation := new_simulation()
	simulation.set_building_enabled(building_of(simulation, &"campfire").id, false)
	var fishing := spawn(simulation, &"fishing_house")
	_pantry(simulation, {&"grain": 100})
	assert_equal(simulation.get_feeding_report(building_of(simulation, &"warehouse").id), {}, "not a producer")
	assert_ok(simulation.set_profession_count(&"fisher", 3), "fishers")
	var report := simulation.get_feeding_report(fishing.id)
	assert_equal(report["food_id"], &"fish", "food")
	assert_equal(report["people_fed_now"], 18, "three fishers in spring")
	assert_equal(report["people_fed_full_staff"], 18, "full staff")
	assert_equal(report["people_fed_by_season"], {&"spring": 18, &"summer": 15, &"autumn": 15, &"winter": 9}, "seasons")
	assert_equal(report["village_share_permille"], 1000, "only producer")
	var food := simulation.get_food_report()
	assert_equal([food["people"], food["people_fed"]], [15, 18], "people")
	assert_equal(food["stock_minutes"], 100 * 2 / 15, "stock")
	assert_equal(food["foods"][&"fish"]["produced_per_meal"], 18.0, "produced")
	var events := record_events(simulation)
	simulation.advance(20 * MINUTE + 100)
	var caught := 0
	for event in events:
		if event.kind == SimulationEvent.Kind.RESOURCE_PRODUCED:
			caught += event.details["resources"][&"fish"]
	assert_equal(caught, 18 * 10, "ten meals of production")
