extends SimulationTestCase

const LIMIT_SECONDS := 28_800
const SAVED_AT := 1_000_000

var _sandbox: SaveSandbox


func before_each() -> void:
	_sandbox = SaveSandbox.new()


func after_each() -> void:
	_sandbox.remove()


func _busy_village(random_seed: int) -> VillageSimulation:
	var simulation := new_simulation(random_seed)
	assert_ok(simulation.set_profession_count(&"farmer", 4), "farmers")
	assert_ok(simulation.set_profession_count(&"lumberjack", 3), "lumberjacks")
	assert_ok(simulation.set_profession_count(&"builder", 3), "builders")
	assert_ok(simulation.place_building(&"farm", find_free_cell(simulation, &"farm")), "farm")
	assert_ok(simulation.place_building(&"lumber_hut", find_free_cell(simulation, &"lumber_hut")), "hut")
	return simulation


func _reload(simulation: VillageSimulation, now_unix: int) -> LoadResult:
	var saved := _sandbox.create_store(null, catalog).save(simulation.state, now_unix)
	assert_true(saved.is_ok(), "village is saved: %s" % saved.errors)
	var loaded := _sandbox.create_store(null, catalog).load()
	assert_true(loaded.is_ok(), "village is loaded: %s" % [loaded.rejections])
	return loaded


func test_new_village_survives_a_reload() -> void:
	var simulation := new_simulation()
	var loaded := _reload(simulation, SAVED_AT)
	assert_equal(dump_state(loaded.state), dump_state(simulation.state), "identical state")
	assert_equal(loaded.state.villagers.size(), 15, "population")


func test_repeated_reloads_do_not_change_the_outcome() -> void:
	var continuous := _busy_village(11)
	var interrupted := _busy_village(11)
	for cycle in 20:
		continuous.advance(7 * MINUTE + 137)
		interrupted.advance(7 * MINUTE + 137)
		var loaded := _reload(interrupted, SAVED_AT + cycle)
		interrupted = VillageSimulation.restore(catalog, loaded.state)
		assert_equal(dump_state(interrupted.state), dump_state(continuous.state), "cycle %d" % cycle)
	assert_valid(interrupted, "invariants after reloads")


func test_absence_matches_continuous_play() -> void:
	var played := _busy_village(5)
	var absent := _busy_village(5)
	var loaded := _reload(absent, SAVED_AT)
	var now := SAVED_AT + 9_000
	var window := OfflineClock.compute(loaded.saved_at_unix, now, LIMIT_SECONDS, loaded.last_trusted_unix)
	assert_equal(window.elapsed_ms, 9_000_000, "absence duration")
	absent = VillageSimulation.restore(catalog, loaded.state)
	var before := absent.state.amounts.duplicate()
	var summary := OfflineProgress.new().run(absent, window.elapsed_ms)
	played.advance(9_000_000)
	assert_equal(dump_state(absent.state), dump_state(played.state), "offline equals online")
	assert_valid(absent, "invariants after absence")
	assert_equal(summary.constructions_completed.size(), 2, "both constructions finished")
	assert_equal(summary.seasons_passed, 5, "every season change is reported")
	assert_equal(summary.arrivals.size(), absent.state.villagers.size() - 15, "arrivals")
	for resource_id: StringName in before:
		var expected: int = absent.get_amount(resource_id) - int(before[resource_id])
		assert_equal(summary.resource_differences.get(resource_id, 0), expected, "difference of %s" % resource_id)


func test_absence_is_not_rewarded_twice() -> void:
	var first := _reload(_busy_village(3), SAVED_AT)
	var later := SAVED_AT + 3_600
	var earned := OfflineClock.compute(first.saved_at_unix, later, LIMIT_SECONDS, first.last_trusted_unix)
	assert_equal(earned.elapsed_ms, 3_600_000, "first return is rewarded")
	var simulation := VillageSimulation.restore(catalog, first.state)
	simulation.advance(earned.elapsed_ms)
	_reload(simulation, later)
	var rewound := _reload(simulation, SAVED_AT)
	var repeated := OfflineClock.compute(rewound.saved_at_unix, later, LIMIT_SECONDS, rewound.last_trusted_unix)
	assert_equal(repeated.elapsed_ms, 0, "rewinding the clock gives nothing")


func test_workshop_stops_when_materials_run_out_offline() -> void:
	var simulation := new_simulation()
	spawn(simulation, &"textile_workshop")
	simulation.set_profession_count(&"tailor", 2)
	set_amount(simulation, &"fiber", 0)
	set_amount(simulation, &"cloth", 6)
	assert_ok(simulation.select_recipe(building_of(simulation, &"textile_workshop").id, &"sew_winter_clothes"), "recipe")
	var recipe := catalog.get_recipe(&"sew_winter_clothes")
	var events := record_events(simulation)
	OfflineProgress.new().run(simulation, 1_500_000)
	var made := 0
	for event in events:
		if event.kind == SimulationEvent.Kind.RESOURCE_PRODUCED:
			made += int(event.details["resources"].get(&"winter_clothes", 0))
	assert_equal(made, 6 / recipe.inputs[&"cloth"] * recipe.outputs[&"winter_clothes"], "only the available cloth is used")
	assert_equal(building_of(simulation, &"textile_workshop").block_reason, BuildingState.BlockReason.MISSING_INPUTS, "reason is shown")


func test_automatic_farm_starts_with_food() -> void:
	var simulation := new_simulation()
	var farm := spawn(simulation, &"farm")
	set_amount(simulation, &"grain", 60)
	set_amount(simulation, &"fiber", 40)
	simulation.set_profession_count(&"farmer", 4)
	assert_equal(farm.active_recipe_id, &"grow_grain", "food comes first when it is short")


func test_camp_cells_cannot_be_built_on() -> void:
	var simulation := new_simulation()
	var result := simulation.check_placement(&"house", Vector2i(10, 13))
	assert_code(result, CommandResult.Code.BLOCKED_TERRAIN, "camp is protected")
