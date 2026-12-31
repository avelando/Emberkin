extends SimulationTestCase


func test_random_slicing_matches_single_advance() -> void:
	for scenario_seed in [1, 2, 3]:
		var whole := _scenario(scenario_seed)
		var sliced := _scenario(scenario_seed)
		var reloaded := _scenario(scenario_seed)
		var whole_events := record_events(whole)
		var sliced_events := record_events(sliced)
		var random := RandomNumberGenerator.new()
		random.seed = scenario_seed
		for segment in 6:
			var duration := random.randi_range(5, 20) * MINUTE + random.randi_range(0, 999)
			whole.advance(duration)
			var remaining := duration
			while remaining > 0:
				var slice := mini(remaining, random.randi_range(1, 45_000))
				sliced.advance(slice)
				reloaded.advance(slice)
				remaining -= slice
				if random.randi_range(0, 9) == 0:
					reloaded = VillageSimulation.restore(catalog, clone_state(reloaded.state))
			assert_equal(dump_state(sliced.state), dump_state(whole.state), "sliced segment %d of %d" % [segment, scenario_seed])
			assert_equal(dump_state(reloaded.state), dump_state(whole.state), "reloaded segment %d of %d" % [segment, scenario_seed])
			assert_valid(whole, "segment invariants")
			for simulation: VillageSimulation in [whole, sliced, reloaded]:
				_interfere(simulation, segment)
		assert_equal(_describe(sliced_events), _describe(whole_events), "same events")
		if scenario_seed == 1:
			assert_true(count_events(whole_events, SimulationEvent.Kind.HOUSE_EVOLVED) > 0, "households evolved during the run")


func test_competing_households_and_reservations_slice_the_same() -> void:
	var whole := _scarce_village()
	var sliced := _scarce_village()
	var whole_events := record_events(whole)
	var sliced_events := record_events(sliced)
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for segment in 8:
		var remaining := 4 * MINUTE
		whole.advance(remaining)
		while remaining > 0:
			var slice := mini(remaining, random.randi_range(1, 30_000))
			sliced.advance(slice)
			remaining -= slice
		assert_equal(dump_state(sliced.state), dump_state(whole.state), "segment %d" % segment)
		for simulation: VillageSimulation in [whole, sliced]:
			if segment == 4:
				simulation.cancel_construction(building_of(simulation, &"farm").id)
			for spot in simulation.get_gathering_spots():
				simulation.collect_spot(spot["id"])
	assert_equal(_describe(sliced_events), _describe(whole_events), "same events")
	var evolved := count_events(whole_events, SimulationEvent.Kind.HOUSE_EVOLVED)
	assert_true(evolved > 0 and evolved < 3, "materials run out before the houses do: %d" % evolved)
	assert_valid(whole, "scarce village")


func test_workers_follow_the_seasons_inside_one_long_advance() -> void:
	var whole := _seasonal_village()
	var sliced := _seasonal_village()
	var whole_events := record_events(whole)
	var sliced_events := record_events(sliced)
	var duration := 0
	for season in catalog.seasons:
		duration += season.duration_seconds * 1000
	whole.advance(duration)
	var random := RandomNumberGenerator.new()
	random.seed = 23
	var remaining := duration
	while remaining > 0:
		var slice := mini(remaining, random.randi_range(1, 200_000))
		sliced.advance(slice)
		remaining -= slice
		if random.randi_range(0, 7) == 0:
			sliced = VillageSimulation.restore(catalog, clone_state(sliced.state))
			sliced_events = _keep_recording(sliced, sliced_events)
	assert_equal(dump_state(sliced.state), dump_state(whole.state), "a whole year")
	assert_equal(_describe(sliced_events), _describe(whole_events), "same events")
	assert_valid(whole, "after a year")


func _keep_recording(simulation: VillageSimulation, events: Array[SimulationEvent]) -> Array[SimulationEvent]:
	simulation.event_raised.connect(func(event: SimulationEvent) -> void: events.append(event))
	return events


func _seasonal_village() -> VillageSimulation:
	var simulation := new_simulation(9)
	for definition_id: StringName in [&"farm", &"orchard", &"orchard", &"lumber_hut", &"sawmill"]:
		spawn(simulation, definition_id)
	simulation.set_profession_count(&"farmer", 7)
	simulation.set_profession_count(&"lumberjack", 3)
	simulation.set_profession_count(&"carpenter", 2)
	return simulation


func _scarce_village() -> VillageSimulation:
	var simulation := new_simulation(5)
	for definition_id: StringName in [&"house", &"house", &"house", &"farm", &"bandstand"]:
		spawn(simulation, definition_id)
	simulation.state.amounts[&"grain"] = 2000
	simulation.state.amounts[&"fish"] = 2000
	simulation.state.amounts[&"firewood"] = 500
	simulation.state.amounts[&"plank"] = 40
	simulation.state.amounts[&"stone"] = 27
	for resource_id: StringName in [&"grain", &"fish", &"firewood"]:
		simulation.state.overflow_allowance[resource_id] = simulation.state.amounts[resource_id]
	normalize(simulation)
	assert_ok(simulation.upgrade_building(building_of(simulation, &"farm").id), "reservation")
	simulation.set_profession_count(&"entertainer", 1)
	return simulation


func _scenario(scenario_seed: int) -> VillageSimulation:
	var simulation := new_simulation(scenario_seed)
	spawn(simulation, &"farm")
	spawn(simulation, &"lumber_hut")
	spawn(simulation, &"textile_workshop")
	spawn(simulation, &"house")
	spawn(simulation, &"house")
	spawn(simulation, &"fishing_house")
	spawn(simulation, &"orchard")
	spawn(simulation, &"bandstand")
	spawn(simulation, &"healer_hut", 3)
	spawn(simulation, &"sawmill")
	spawn(simulation, &"mine", 2)
	simulation.state.amounts[&"plank"] = 22
	simulation.state.amounts[&"stone"] = 12
	simulation.set_profession_count(&"carpenter", 1)
	simulation.set_profession_count(&"miner", 1)
	simulation.state.amounts[&"fish"] = 100
	simulation.state.amounts[&"fruit"] = 100
	simulation.set_profession_count(&"fisher", 2)
	simulation.set_profession_count(&"entertainer", 1)
	simulation.set_profession_count(&"healer", 2)
	simulation.set_profession_count(&"farmer", 3)
	simulation.set_profession_count(&"lumberjack", 3)
	simulation.set_profession_count(&"tailor", 2)
	simulation.set_profession_count(&"builder", 3)
	simulation.place_building(&"house", find_free_cell(simulation, &"house"))
	simulation.place_building(&"farm", find_free_cell(simulation, &"farm"))
	simulation.upgrade_building(building_of(simulation, &"lumber_hut").id)
	if scenario_seed > 1:
		simulation.state.season_index = scenario_seed
		set_amount(simulation, &"grain", 5)
		set_amount(simulation, &"firewood", 0)
	return simulation


func _interfere(simulation: VillageSimulation, segment: int) -> void:
	for spot in simulation.get_gathering_spots():
		if int(spot["id"]) % 6 == segment:
			simulation.collect_spot(spot["id"])
	var street: Array[Vector2i] = []
	for x in range(24, 36):
		if simulation.check_road(Vector2i(x, 35), &"dirt").is_ok():
			street.append(Vector2i(x, 35))
	if segment % 2 == 1:
		simulation.place_road(street, &"dirt" if segment < 3 else &"stone")
	elif segment > 0:
		simulation.remove_road(street)
	match segment:
		0:
			simulation.place_building(&"house", find_free_cell(simulation, &"house"))
		1:
			simulation.set_profession_count(&"farmer", 6)
		2:
			simulation.upgrade_building(building_of(simulation, &"farm").id)
		3:
			simulation.set_profession_count(&"builder", 0)
		4:
			simulation.set_profession_count(&"builder", 2)


func _describe(events: Array[SimulationEvent]) -> Array:
	return events.map(func(event: SimulationEvent) -> String: return "%d %d %s" % [event.at_ms, event.kind, event.details])
