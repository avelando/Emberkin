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


func _counts(simulation: VillageSimulation, buildings: Array) -> Array:
	return buildings.map(func(building: BuildingState) -> int: return simulation.get_workers(building.id).size())


func _posts(simulation: VillageSimulation) -> Array:
	return simulation.state.villagers.map(func(villager: VillagerState) -> int: return villager.workplace_id)


func test_people_of_a_profession_spread_evenly_and_stay_put() -> void:
	var simulation := new_simulation()
	var farm := spawn(simulation, &"farm")
	assert_ok(simulation.set_profession_count(&"farmer", 5), "farmers")
	assert_equal(_counts(simulation, [farm]), [4], "one farm")
	var orchard := spawn(simulation, &"orchard")
	assert_equal(_counts(simulation, [farm, orchard]), [3, 2], "the new orchard receives people, ties by identifier")
	var settled := _posts(simulation)
	normalize(simulation)
	normalize(simulation)
	assert_equal(_posts(simulation), settled, "a settled village does not shuffle")
	assert_ok(simulation.set_profession_count(&"farmer", 8), "more")
	assert_equal(_counts(simulation, [farm, orchard]), [4, 4], "full")
	assert_ok(simulation.set_profession_count(&"farmer", 1), "fewer")
	assert_equal(_counts(simulation, [farm, orchard]).reduce(func(sum: int, value: int) -> int: return sum + value), 1, "one left")
	assert_valid(simulation, "spread")


func test_as_few_people_as_possible_move() -> void:
	var simulation := new_simulation()
	var first := spawn(simulation, &"farm")
	var second := spawn(simulation, &"farm")
	assert_ok(simulation.set_profession_count(&"farmer", 5), "farmers")
	assert_ok(simulation.set_building_enabled(first.id, false), "pause")
	assert_equal(_counts(simulation, [first, second]), [0, 4], "pauses win")
	var before := _posts(simulation)
	assert_ok(simulation.set_building_enabled(first.id, true), "resume")
	assert_equal(_counts(simulation, [first, second]), [2, 3], "the larger share stays where it is")
	var moved := 0
	for index in before.size():
		moved += int(before[index] == second.id and _posts(simulation)[index] != second.id)
	assert_equal(moved, 1, "one of the working farmers moved")


func test_a_resting_orchard_lends_its_people_and_takes_them_back() -> void:
	var simulation := new_simulation()
	var farm := spawn(simulation, &"farm")
	var orchard := spawn(simulation, &"orchard")
	assert_ok(simulation.set_profession_count(&"farmer", 4), "farmers")
	simulation.advance(MINUTE / 2)
	var recipe := orchard.active_recipe_id
	var work := orchard.work_done
	assert_true(recipe != &"" and work > 0, "picking")
	simulation.state.season_index = 2
	simulation.state.season_elapsed_ms = catalog.seasons[2].duration_seconds * 1000 - 1000
	simulation.advance(1000)
	assert_equal(_counts(simulation, [farm, orchard]), [4, 0], "winter")
	var frozen := orchard.work_done
	simulation.advance(catalog.seasons[3].duration_seconds * 1000 - 1000)
	assert_equal([orchard.active_recipe_id, orchard.work_done], [recipe, frozen], "the job waits")
	simulation.advance(1000)
	assert_equal(_counts(simulation, [farm, orchard]), [2, 2], "spring")
	assert_valid(simulation, "seasons")


func test_surplus_people_wait_in_a_resting_building() -> void:
	var simulation := new_simulation()
	simulation.state.season_index = 3
	var farm := spawn(simulation, &"farm")
	var orchard := spawn(simulation, &"orchard")
	assert_ok(simulation.set_profession_count(&"farmer", 6), "farmers")
	assert_equal(_counts(simulation, [farm, orchard]), [4, 2], "no other post")
	assert_valid(simulation, "surplus")


func test_builders_on_an_upgrade_are_not_counted_as_its_crew() -> void:
	var simulation := new_simulation()
	var first := spawn(simulation, &"lumber_hut")
	spawn(simulation, &"lumber_hut")
	spawn(simulation, &"lumber_hut")
	stock_up(simulation, [&"wood", &"plank", &"stone", &"iron"])
	assert_ok(simulation.set_profession_count(&"lumberjack", 7), "crew")
	assert_ok(simulation.set_profession_count(&"builder", 2), "builders")
	assert_ok(simulation.upgrade_building(first.id), "upgrade")
	assert_equal(simulation.get_workers(first.id).size(), 5, "crew and builders share the site")
	assert_valid(simulation, "not overcrowded")

