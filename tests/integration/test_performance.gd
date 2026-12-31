extends SimulationTestCase

const OFFLINE_MS := 28_800_000
const LIMIT_MS := 6000


func test_eight_hours_with_a_large_village() -> void:
	var simulation := new_simulation()
	var context := SimulationContext.new(catalog, simulation.state)
	var population := PopulationSystem.new(context, ResourceLedger.new(context))
	for index in 6:
		spawn(simulation, &"house", 3)
	for index in 45:
		population.add_villager()
	building_of(simulation, &"warehouse").level = 3
	for index in 5:
		spawn(simulation, &"farm", 2)
	for index in 3:
		spawn(simulation, &"lumber_hut", 2)
	for index in 2:
		spawn(simulation, &"textile_workshop", 2)
	spawn(simulation, &"builder_workshop")
	stock_up(simulation, [&"wood", &"grain", &"firewood", &"cloth"])
	assert_ok(simulation.set_profession_count(&"farmer", 30), "farmers")
	assert_ok(simulation.set_profession_count(&"lumberjack", 12), "lumberjacks")
	assert_ok(simulation.set_profession_count(&"tailor", 6), "tailors")
	assert_ok(simulation.set_profession_count(&"builder", 4), "builders")
	assert_ok(simulation.place_building(&"house", find_free_cell(simulation, &"house")), "site")
	assert_equal(simulation.state.buildings.size(), 21, "twenty buildings and the stockyard")
	var street: Array[Vector2i] = []
	for cell in cells_near_campfire(catalog.map):
		if street.size() < 80 and simulation.check_road(cell, &"dirt").is_ok():
			street.append(cell)
	assert_ok(simulation.place_road(street, &"dirt"), "roads")
	var events := record_events(simulation)
	var started := Time.get_ticks_msec()
	simulation.advance(OFFLINE_MS)
	var duration := Time.get_ticks_msec() - started
	print("PERF 8h with %d villagers, %d buildings, %d road cells and %d deliveries: %d ms, %d events" % [simulation.state.villagers.size(), simulation.state.buildings.size(), simulation.state.roads.size(), count_events(events, SimulationEvent.Kind.CARGO_DELIVERED), duration, events.size()])
	assert_true(duration < LIMIT_MS, "advance took %d ms" % duration)
	assert_true(simulation.state.villagers.size() >= 60, "large village")
	assert_valid(simulation, "after eight hours")
