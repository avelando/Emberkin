extends SimulationTestCase


func test_fiber_becomes_cloth_then_worn_clothes() -> void:
	var simulation := new_simulation()
	var farm := spawn(simulation, &"farm")
	spawn(simulation, &"textile_workshop")
	simulation.select_recipe(farm.id, &"grow_flax")
	set_amount(simulation, &"fiber", 0)
	simulation.set_profession_count(&"farmer", 4)
	simulation.set_profession_count(&"tailor", 2)
	var events := record_events(simulation)
	sustain(simulation, 15 * MINUTE)
	var produced := {}
	for event in events:
		if event.kind == SimulationEvent.Kind.RESOURCE_PRODUCED:
			for resource_id: StringName in event.details["resources"]:
				produced[resource_id] = true
	assert_true(produced.has(&"fiber") and produced.has(&"cloth") and produced.has(&"winter_clothes"), "whole chain ran")
	assert_true(simulation.get_population_summary()["without_winter_clothes"] < 15, "somebody is dressed")
	assert_valid(simulation, "chain")


func test_upgrades_change_capacity_slots_and_productivity() -> void:
	var simulation := new_simulation()
	stock_up(simulation, [&"wood", &"plank", &"stone"])
	simulation.set_profession_count(&"builder", 2)
	assert_ok(simulation.upgrade_building(building_of(simulation, &"warehouse").id), "warehouse")
	assert_equal(simulation.get_capacity(&"grain"), 200, "capacity unchanged while building")
	sustain(simulation, 3 * MINUTE)
	assert_equal(simulation.get_capacity(&"grain"), 350, "capacity raised")
	var farm := spawn(simulation, &"farm")
	simulation.select_recipe(farm.id, &"grow_grain")
	simulation.set_profession_count(&"farmer", 6)
	assert_equal(simulation.get_workers(farm.id).size(), 4, "level one slots")
	stock_up(simulation, [&"wood", &"plank", &"stone"])
	set_amount(simulation, &"grain", 100)
	assert_ok(simulation.upgrade_building(farm.id), "farm")
	assert_equal(simulation.get_worker_slots(farm.id), 6, "four workers and two builders")
	simulation.advance(30_000)
	assert_true(simulation.get_production_progress(farm.id) > 0.0, "keeps working during upgrade")
	sustain(simulation, 3 * MINUTE, [&"firewood"])
	assert_equal(farm.level, 2, "upgraded")
	assert_equal(simulation.get_worker_slots(farm.id), 6, "six worker slots")
	assert_equal(simulation.get_workers(farm.id).size(), 6, "filled")
	set_amount(simulation, &"grain", 50)
	farm.work_done = 0
	simulation.advance(1_000)
	assert_equal(farm.work_done, 6 * 1150 * 1_000, "level two productivity")
	assert_valid(simulation, "upgraded")


func test_workshop_speeds_up_construction() -> void:
	var simulation := new_simulation()
	spawn(simulation, &"builder_workshop")
	simulation.set_profession_count(&"builder", 2)
	var id: int = simulation.place_building(&"farm", find_free_cell(simulation, &"farm")).details["building_id"]
	simulation.advance(52_176)
	assert_equal(simulation.state.find_building(id).level, 1, "faster than a minute")
