extends SimulationTestCase


func test_seasons_cycle_with_one_warning_each() -> void:
	var simulation := new_simulation()
	var events := record_events(simulation)
	simulation.advance(1_499_999)
	assert_equal(count_events(events, SimulationEvent.Kind.SEASON_WARNING), 0, "no warning yet")
	simulation.advance(1)
	assert_equal(count_events(events, SimulationEvent.Kind.SEASON_WARNING), 1, "warned")
	assert_equal(simulation.get_next_season().id, &"summer", "next season")
	simulation.advance(299_999)
	assert_equal(simulation.get_season().id, &"spring", "still spring")
	assert_equal(simulation.get_season_remaining_ms(), 1, "remaining")
	simulation.advance(1)
	assert_equal(simulation.get_season().id, &"summer", "summer")
	simulation.advance(3 * 1_800_000)
	assert_equal(simulation.get_season().id, &"spring", "full cycle")
	assert_equal(simulation.state.year, 2, "second year")
	assert_equal(count_events(events, SimulationEvent.Kind.SEASON_CHANGED), 4, "changes")
	assert_equal(count_events(events, SimulationEvent.Kind.SEASON_WARNING), 4, "warnings")
	assert_valid(simulation, "one year")


func test_food_shortage_and_recovery() -> void:
	var simulation := new_simulation()
	simulation.set_building_enabled(building_of(simulation, &"campfire").id, false)
	set_amount(simulation, &"grain", 0)
	var events := record_events(simulation)
	simulation.advance(10 * MINUTE)
	assert_equal(simulation.state.hunger_permille, 500, "hunger rises")
	assert_equal(simulation.get_comfort_permille(), 800, "comfort drops")
	assert_true(count_events(events, SimulationEvent.Kind.RESOURCE_SHORTAGE) >= 5, "shortage events")
	assert_equal(_severity(simulation, &"food"), 2, "critical")
	sustain(simulation, 6 * MINUTE)
	assert_equal(simulation.state.hunger_permille, 0, "recovered")
	assert_equal(simulation.get_comfort_permille(), 1000, "comfort restored")
	assert_equal(simulation.state.villagers.size(), 15, "nobody dies")


func test_campfire_gathering_recovers_from_total_scarcity() -> void:
	var simulation := new_simulation()
	for id: StringName in [&"grain", &"wood", &"firewood", &"fiber"]:
		set_amount(simulation, id, 0)
	simulation.advance(20 * MINUTE)
	assert_true(simulation.get_amount(&"wood") >= 30, "enough wood for a farm")
	assert_ok(simulation.set_profession_count(&"builder", 2), "builders")
	assert_ok(simulation.place_building(&"farm", find_free_cell(simulation, &"farm")), "farm")
	simulation.advance(5 * MINUTE)
	assert_ok(simulation.set_profession_count(&"builder", 0), "builders leave")
	assert_ok(simulation.set_profession_count(&"farmer", 4), "farmers")
	simulation.advance(30 * MINUTE)
	assert_true(simulation.state.hunger_permille < 300, "hunger under control: %d" % simulation.state.hunger_permille)


func test_firewood_shortage_and_recovery() -> void:
	var simulation := new_simulation()
	simulation.set_building_enabled(building_of(simulation, &"campfire").id, false)
	set_amount(simulation, &"firewood", 0)
	stock_up(simulation, [&"grain"])
	simulation.advance(4 * MINUTE)
	assert_equal(simulation.state.cold_permille, 160, "cold rises")
	assert_true(simulation.get_comfort_permille() < 1000, "comfort drops")
	sustain(simulation, 3 * MINUTE)
	assert_equal(simulation.state.cold_permille, 0, "recovered")


func test_winter_clothes_shortage_recovery_and_wear() -> void:
	var simulation := new_simulation()
	simulation.state.season_index = 3
	sustain(simulation, 5 * MINUTE)
	assert_equal(simulation.state.cold_permille, 160, "unclothed village freezes")
	assert_equal(_severity(simulation, &"winter_clothes"), 2, "critical")
	set_amount(simulation, &"winter_clothes", 15)
	assert_equal(simulation.get_population_summary()["without_winter_clothes"], 0, "dressed")
	assert_equal(simulation.get_amount(&"winter_clothes"), 0, "stock worn")
	sustain(simulation, 3 * MINUTE)
	assert_equal(simulation.state.cold_permille, 0, "recovered")
	var events := record_events(simulation)
	sustain(simulation, 22 * MINUTE)
	assert_equal(simulation.get_season().id, &"spring", "winter over")
	assert_equal(count_events(events, SimulationEvent.Kind.CLOTHES_WORN_OUT), 1, "wear event")
	assert_equal(simulation.get_population_summary()["without_winter_clothes"], 4, "a quarter wears out")


func test_no_growth_until_houses_have_a_vacancy() -> void:
	var simulation := new_simulation()
	sustain(simulation, 30 * MINUTE)
	assert_equal(simulation.state.villagers.size(), 15, "the camp attracts nobody")
	for index in 3:
		spawn(simulation, &"house")
	sustain(simulation, 30 * MINUTE)
	assert_equal(simulation.state.villagers.size(), 15, "campers are housed first")
	assert_equal(simulation.get_population_summary()["camping"], 3, "three still camping")
	for index in 2:
		spawn(simulation, &"house")
	var events := record_events(simulation)
	sustain(simulation, 30 * MINUTE)
	assert_equal(simulation.state.villagers.size(), 20, "grows into the vacancies")
	assert_equal(count_events(events, SimulationEvent.Kind.VILLAGER_ARRIVED), 5, "arrivals")
	assert_equal(simulation.get_population_summary()["camping"], 0, "nobody camps")
	assert_valid(simulation, "grown")


func test_arrival_counter_resets_without_food() -> void:
	var simulation := new_simulation()
	for index in 4:
		spawn(simulation, &"house")
	simulation.set_building_enabled(building_of(simulation, &"campfire").id, false)
	stock_up(simulation, [&"grain", &"firewood"])
	simulation.advance(2 * MINUTE)
	assert_equal(simulation.state.arrival_elapsed_ms, 2 * MINUTE, "counting")
	set_amount(simulation, &"grain", 0)
	assert_equal(simulation.state.arrival_elapsed_ms, 0, "reset")


func _severity(simulation: VillageSimulation, id: StringName) -> int:
	for need in simulation.get_needs():
		if need["id"] == id:
			return need["severity"]
	return -1
