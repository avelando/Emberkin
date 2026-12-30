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
