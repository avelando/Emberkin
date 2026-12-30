extends SimulationTestCase


func test_profession_distribution() -> void:
	var simulation := new_simulation()
	spawn(simulation, &"farm")
	spawn(simulation, &"lumber_hut")
	spawn(simulation, &"textile_workshop")
	assert_ok(simulation.set_profession_count(&"farmer", 4), "farmers")
	assert_ok(simulation.set_profession_count(&"lumberjack", 3), "lumberjacks")
	assert_ok(simulation.set_profession_count(&"builder", 2), "builders")
	assert_ok(simulation.set_profession_count(&"tailor", 2), "tailors")
	var summary := simulation.get_population_summary()
	assert_equal(summary["unassigned"], 4, "unassigned")
	assert_equal(summary["professions"][&"farmer"], {"assigned": 4, "active": 4, "idle": 0, "slots": 4}, "farmers")
	assert_equal(summary["professions"][&"builder"], {"assigned": 2, "active": 0, "idle": 2, "slots": 0}, "builders wait")
	assert_equal(summary["active"], summary["occupied_slots"], "occupied slots")
	assert_valid(simulation, "distribution")


func test_assigning_more_than_population_fails() -> void:
	var simulation := new_simulation()
	assert_ok(simulation.set_profession_count(&"farmer", 10), "farmers")
	var result := simulation.set_profession_count(&"builder", 6)
	assert_code(result, CommandResult.Code.INSUFFICIENT_POPULATION, "too many builders")
	assert_equal(result.details["available"], 5, "available")
	assert_code(simulation.set_profession_count(&"farmer", -1), CommandResult.Code.INVALID_VALUE, "negative")
	assert_code(simulation.set_profession_count(&"wizard", 1), CommandResult.Code.UNKNOWN_TARGET, "unknown")
	assert_equal(simulation.get_population_summary()["professions"][&"farmer"]["assigned"], 10, "unchanged")


func test_ten_farmers_fill_four_then_eight_slots() -> void:
	var simulation := new_simulation()
	var first := spawn(simulation, &"farm")
	assert_ok(simulation.set_profession_count(&"farmer", 10), "farmers")
	var summary: Dictionary = simulation.get_population_summary()["professions"][&"farmer"]
	assert_equal(summary, {"assigned": 10, "active": 4, "idle": 6, "slots": 4}, "one farm")
	var second := spawn(simulation, &"farm")
	summary = simulation.get_population_summary()["professions"][&"farmer"]
	assert_equal(summary, {"assigned": 10, "active": 8, "idle": 2, "slots": 8}, "two farms")
	assert_equal(simulation.get_workers(first.id).size(), 4, "first farm")
	assert_equal(simulation.get_workers(second.id).size(), 4, "second farm")
	assert_valid(simulation, "ten farmers")


func test_posts_stay_stable_and_excess_becomes_idle() -> void:
	var simulation := new_simulation()
	var first := spawn(simulation, &"farm")
	var second := spawn(simulation, &"farm")
	simulation.set_profession_count(&"farmer", 8)
	var kept := simulation.get_workers(second.id).map(func(villager: VillagerState) -> int: return villager.id)
	assert_ok(simulation.set_building_enabled(first.id, false), "disable")
	assert_equal(simulation.get_workers(second.id).map(func(villager: VillagerState) -> int: return villager.id), kept, "second farm untouched")
	assert_equal(simulation.get_population_summary()["professions"][&"farmer"]["assigned"], 8, "professions kept")
	assert_equal(simulation.get_population_summary()["professions"][&"farmer"]["idle"], 4, "idle")
	assert_ok(simulation.set_building_enabled(first.id, true), "enable")
	assert_equal(simulation.get_population_summary()["professions"][&"farmer"]["active"], 8, "refilled")
	assert_ok(simulation.demolish_building(first.id), "demolish")
	assert_equal(simulation.get_population_summary()["professions"][&"farmer"]["assigned"], 8, "professions survive demolition")
	assert_valid(simulation, "after demolition")


func test_reducing_a_profession_releases_idle_villagers_first() -> void:
	var simulation := new_simulation()
	var farm := spawn(simulation, &"farm")
	simulation.set_profession_count(&"farmer", 7)
	var working := simulation.get_workers(farm.id).map(func(villager: VillagerState) -> int: return villager.id)
	assert_ok(simulation.set_profession_count(&"farmer", 4), "reduce")
	assert_equal(simulation.get_workers(farm.id).map(func(villager: VillagerState) -> int: return villager.id), working, "workers kept")


func test_profession_change_mid_production_keeps_progress() -> void:
	var simulation := new_simulation()
	var farm := spawn(simulation, &"farm")
	simulation.select_recipe(farm.id, &"grow_grain")
	simulation.set_profession_count(&"farmer", 4)
	simulation.advance(MINUTE)
	var progress := simulation.get_production_progress(farm.id)
	assert_true(progress > 0.4 and progress < 0.6, "half way")
	simulation.set_profession_count(&"farmer", 0)
	simulation.advance(5 * MINUTE)
	assert_equal(simulation.get_production_progress(farm.id), progress, "progress frozen")
	assert_equal(farm.block_reason, BuildingState.BlockReason.NO_WORKERS, "blocked")
	simulation.set_profession_count(&"farmer", 2)
	simulation.advance(30_000)
	assert_true(simulation.get_production_progress(farm.id) > progress, "progress resumes")
	assert_valid(simulation, "mid production")
