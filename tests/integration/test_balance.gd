extends SimulationTestCase

const SEED := 2
const YEAR_MINUTES := 120
const EARLIEST_LEVEL_THREE_MINUTE := 105.0
const HOUSES_FOR_MAXIMUM_POPULATION := 27

static var _runs: Dictionary = {}


func test_passive_village_stagnates_without_collapsing() -> void:
	var run := _play("passive", 2 * YEAR_MINUTES)
	assert_equal(run.simulation.state.villagers.size(), 15, "no growth")
	assert_true(run.metrics.minimum_comfort >= 600, "comfort floor %d" % run.metrics.minimum_comfort)
	assert_true(_season(run, 1, "winter")["maximum_cold"] >= 500, "winter is felt")
	assert_equal(_season(run, 2, "autumn")["maximum_hunger"], 0, "fed outside winter")
	assert_true(_season(run, 2, "autumn")["maximum_cold"] <= 100, "warm again")


func test_careless_beginner_has_a_hard_but_recoverable_winter() -> void:
	var run := _play("careless", YEAR_MINUTES)
	var winter := _season(run, 1, "winter")
	assert_true(winter["maximum_cold"] >= 500, "uncomfortable: cold %d" % winter["maximum_cold"])
	assert_true(run.metrics.minimum_comfort >= 600 and run.metrics.minimum_comfort <= 850, "comfort %d" % run.metrics.minimum_comfort)
	_assert_recoverable(run)


func test_prepared_village_has_a_better_winter_than_a_careless_one() -> void:
	var prepared := _season(_play("planner", YEAR_MINUTES), 1, "winter")
	var careless := _season(_play("careless", YEAR_MINUTES), 1, "winter")
	var prepared_comfort: int = prepared["comfort_total"] / prepared["minutes"]
	var careless_comfort: int = careless["comfort_total"] / careless["minutes"]
	assert_true(prepared_comfort >= 940, "prepared comfort %d" % prepared_comfort)
	assert_true(prepared_comfort >= careless_comfort + 100, "preparation matters: %d vs %d" % [prepared_comfort, careless_comfort])


func test_sensible_pacing_on_the_first_seed() -> void:
	_assert_pacing(1)


func test_sensible_pacing_on_the_second_seed() -> void:
	_assert_pacing(2)


func test_sensible_pacing_on_the_third_seed() -> void:
	_assert_pacing(3)


func _assert_pacing(random_seed: int) -> void:
	var run := _play("sensible", YEAR_MINUTES, random_seed)
	var milestones := run.metrics.milestones
	assert_true(milestones.get("farm:1", INF) <= 5.0, "farm")
	assert_true(milestones.get("lumber_hut:1", INF) <= 5.0, "lumber hut")
	assert_true(milestones.get("house:1", INF) <= 10.0, "first house")
	assert_true(run.metrics.longest_quiet_minutes_first_hour <= 8.0, "quiet for %.1f minutes" % run.metrics.longest_quiet_minutes_first_hour)
	for building in catalog.buildings:
		assert_true(milestones.get("%s:2" % building.id, INF) <= YEAR_MINUTES, "level two of %s in the first year on seed %d" % [building.id, random_seed])
	for building in catalog.buildings:
		assert_true(milestones.get("%s:3" % building.id, INF) >= EARLIEST_LEVEL_THREE_MINUTE, "level three of %s is not rushed on seed %d" % [building.id, random_seed])


func test_one_textile_workshop_dresses_the_village_before_the_second_winter() -> void:
	var run := _play("sensible", 2 * YEAR_MINUTES)
	var winters := run.metrics.winter_clothing
	assert_equal(_count(run, &"textile_workshop"), 1, "one workshop")
	assert_true(winters[0]["unclothed"] * 2 <= winters[0]["population"], "half dressed in the first winter: %s" % winters[0])
	assert_true(winters[1]["unclothed"] <= 2, "dressed in the second winter: %s" % winters[1])


func test_attention_and_planning_pay_off() -> void:
	var planner := _play("planner", 2 * YEAR_MINUTES)
	var careless := _play("careless", YEAR_MINUTES)
	var sensible := _play("sensible", 2 * YEAR_MINUTES)
	assert_true(sensible.simulation.state.villagers.size() >= 3 * careless.simulation.state.villagers.size(), "attention pays off")
	assert_true(planner.metrics.idle_total < sensible.metrics.idle_total, "planning leaves fewer villagers idle")
	assert_true(planner.metrics.comfort_total >= sensible.metrics.comfort_total, "planning keeps the village more comfortable")
	assert_true(planner.simulation.state.villagers.size() < catalog.balance.max_population, "maximum is not reached in two years")
	assert_valid(planner.simulation, "planner village")


func test_food_only_village_can_be_recovered() -> void:
	_assert_recoverable(_play("only_food", YEAR_MINUTES))


func test_timber_only_village_can_be_recovered() -> void:
	_assert_recoverable(_play("only_timber", YEAR_MINUTES))


func test_firewood_only_village_can_be_recovered() -> void:
	_assert_recoverable(_play("only_firewood", YEAR_MINUTES))


func test_an_opening_that_spends_everything_can_be_recovered() -> void:
	var run := _play("spendthrift", YEAR_MINUTES / 2)
	assert_true(run.simulation.get_available(&"wood") < 30, "the wood is gone")
	assert_false(run.metrics.milestones.has("lumber_hut:1"), "nothing produces wood")
	_assert_recoverable(run)


func test_cancel_demolish_and_recipe_loops_yield_nothing() -> void:
	var run := _play("exploiter", YEAR_MINUTES / 2)
	assert_true(run.metrics.milestones.has("house:1"), "loops had buildings to act on")
	assert_equal(run.strategy.command_gain, 0, "net worth gained by looping commands")
	assert_valid(run.simulation, "after loops")


func test_map_has_room_for_the_maximum_population() -> void:
	var simulation := new_simulation()
	var housing: int = catalog.get_building(&"house").get_level(1).housing_capacity * HOUSES_FOR_MAXIMUM_POPULATION
	assert_true(housing + catalog.balance.camp_capacity >= catalog.balance.max_population, "enough houses planned")
	var wanted := {&"farm": 8, &"lumber_hut": 3, &"textile_workshop": 1, &"builder_workshop": 1, &"house": HOUSES_FOR_MAXIMUM_POPULATION}
	for definition_id: StringName in wanted:
		for index in int(wanted[definition_id]):
			if spawn(simulation, definition_id).cell == Vector2i(-1, -1):
				assert_true(false, "no room for %s number %d" % [definition_id, index + 1])
				return
	assert_valid(simulation, "full village")


func _play(strategy_id: String, minutes: int, random_seed: int = SEED) -> BalanceRun:
	var key := "%s:%d:%d" % [strategy_id, minutes, random_seed]
	if not _runs.has(key):
		var run := BalanceRun.start(catalog, strategy_id, random_seed)
		run.play(minutes)
		run.metrics.finish()
		_runs[key] = run
	return _runs[key]


func _assert_recoverable(run: BalanceRun) -> void:
	var recovery := run.take_over_worst_state("sensible")
	var minutes := recovery.play_until_recovered(YEAR_MINUTES)
	assert_true(minutes > 0, "%s recovers within a year" % run.strategy.get_id())


func _season(run: BalanceRun, year: int, season_id: String) -> Dictionary:
	for season in run.metrics.seasons:
		if season["year"] == year and season["season"] == season_id:
			return season
	assert_true(false, "season %s of year %d was played" % [season_id, year])
	return {"maximum_cold": 0, "maximum_hunger": 0, "minimum_firewood": 0, "comfort_total": 0, "minutes": 1}


func _count(run: BalanceRun, definition_id: StringName) -> int:
	var found := 0
	for building in run.simulation.state.buildings:
		found += int(building.definition_id == definition_id)
	return found
