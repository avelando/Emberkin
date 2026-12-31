extends SimulationTestCase


func _quiet_simulation() -> VillageSimulation:
	var simulation := new_simulation()
	simulation.set_building_enabled(building_of(simulation, &"campfire").id, false)
	return simulation


func test_full_storage_blocks_and_overflow_is_discarded() -> void:
	var simulation := _quiet_simulation()
	var farm := spawn(simulation, &"farm")
	simulation.select_recipe(farm.id, &"grow_grain")
	set_amount(simulation, &"grain", 200)
	var events := record_events(simulation)
	simulation.set_profession_count(&"farmer", 4)
	assert_equal(farm.block_reason, BuildingState.BlockReason.STORAGE_FULL, "blocked")
	assert_equal(farm.active_recipe_id, &"", "no cycle")
	assert_equal(count_events(events, SimulationEvent.Kind.STORAGE_FULL), 1, "one event")
	set_amount(simulation, &"grain", 199)
	simulation.advance(MINUTE - 1)
	assert_equal(farm.active_recipe_id, &"grow_grain", "cycle runs")
	set_amount(simulation, &"grain", 199)
	simulation.advance(1)
	assert_true(simulation.get_amount(&"grain") <= 200, "never above capacity")
	assert_valid(simulation, "full storage")


func test_exhausted_inputs_block_until_restocked() -> void:
	var simulation := _quiet_simulation()
	var hut := spawn(simulation, &"lumber_hut")
	simulation.select_recipe(hut.id, &"split_firewood")
	set_amount(simulation, &"wood", 1)
	simulation.set_profession_count(&"lumberjack", 3)
	simulation.advance(MINUTE)
	assert_equal(simulation.get_amount(&"firewood"), 43, "one log gives three")
	assert_equal(simulation.get_amount(&"wood"), 0, "wood exhausted")
	assert_equal(hut.block_reason, BuildingState.BlockReason.MISSING_INPUTS, "blocked")
	simulation.set_protected_stock(&"wood", 5)
	set_amount(simulation, &"wood", 5)
	assert_equal(hut.active_recipe_id, &"", "protected stock respected")
	simulation.set_protected_stock(&"wood", 0)
	assert_equal(hut.active_recipe_id, &"split_firewood", "resumes")


func test_recipe_selection_is_validated_and_aborts_the_cycle() -> void:
	var simulation := _quiet_simulation()
	var hut := spawn(simulation, &"lumber_hut")
	simulation.select_recipe(hut.id, &"split_firewood")
	simulation.set_profession_count(&"lumberjack", 1)
	assert_equal(simulation.get_amount(&"wood"), 119, "input consumed")
	assert_code(simulation.select_recipe(hut.id, &"grow_grain"), CommandResult.Code.NOT_ALLOWED, "wrong recipe")
	assert_code(simulation.select_recipe(hut.id, &"nothing"), CommandResult.Code.UNKNOWN_TARGET, "unknown recipe")
	assert_ok(simulation.select_recipe(hut.id, &"fell_timber"), "switch")
	assert_equal(simulation.get_amount(&"wood"), 120, "input returned")
	assert_equal(hut.active_recipe_id, &"fell_timber", "new cycle")
	assert_valid(simulation, "switched")


func test_automatic_mode_prefers_the_scarcest_output() -> void:
	var simulation := _quiet_simulation()
	var farm := spawn(simulation, &"farm")
	simulation.set_profession_count(&"farmer", 1)
	assert_equal(farm.active_recipe_id, &"grow_flax", "fiber is scarce")


func test_felled_trees_regrow() -> void:
	var simulation := _quiet_simulation()
	var hut := spawn(simulation, &"lumber_hut")
	simulation.select_recipe(hut.id, &"fell_timber")
	simulation.set_profession_count(&"lumberjack", 3)
	var target := hut.target_tree_id
	var tree: TreeState = simulation.state.trees[target - 1]
	assert_equal(tree.reserved_by, hut.id, "reserved")
	simulation.advance(MINUTE)
	assert_false(tree.is_mature(), "felled")
	assert_equal(tree.reserved_by, -1, "released")
	assert_equal(stock_of(simulation, &"wood"), 130, "timber on its way")
	simulation.advance(399_999)
	assert_false(tree.is_mature(), "still growing")
	simulation.advance(1)
	assert_true(tree.is_mature(), "regrown")


func test_no_mature_trees_blocks_felling() -> void:
	var simulation := _quiet_simulation()
	var hut := spawn(simulation, &"lumber_hut")
	simulation.select_recipe(hut.id, &"fell_timber")
	for tree in simulation.state.trees:
		tree.growth_done = 0
	simulation.set_profession_count(&"lumberjack", 3)
	assert_equal(hut.block_reason, BuildingState.BlockReason.NO_MATURE_TREES, "blocked")
	simulation.advance(7 * MINUTE)
	assert_true(hut.active_recipe_id == &"fell_timber" or simulation.get_amount(&"wood") > 120, "resumes")


func test_four_farmers_feed_about_fourteen_villagers_in_spring() -> void:
	var simulation := _quiet_simulation()
	var farm := spawn(simulation, &"farm")
	simulation.select_recipe(farm.id, &"grow_grain")
	simulation.set_profession_count(&"farmer", 4)
	set_amount(simulation, &"grain", 60)
	simulation.advance(10 * MINUTE)
	assert_true(simulation.get_amount(&"grain") >= 50, "food holds up")
	assert_equal(simulation.state.hunger_permille, 0, "nobody is hungry")


func test_winter_cuts_farm_output() -> void:
	var produced: Array[int] = []
	for season in [0, 3]:
		var simulation := _quiet_simulation()
		simulation.state.season_index = season
		var farm := spawn(simulation, &"farm")
		simulation.select_recipe(farm.id, &"grow_grain")
		set_amount(simulation, &"grain", 100)
		set_amount(simulation, &"winter_clothes", 15)
		var events := record_events(simulation)
		simulation.set_profession_count(&"farmer", 4)
		simulation.advance(10 * MINUTE)
		produced.append(count_events(events, SimulationEvent.Kind.RESOURCE_PRODUCED))
	assert_true(produced[1] * 3 < produced[0], "winter is clearly worse: %s" % [produced])
