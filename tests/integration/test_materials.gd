extends SimulationTestCase


func _idle_village() -> VillageSimulation:
	var simulation := new_simulation()
	var campfire := building_of(simulation, &"campfire")
	simulation.set_building_enabled(campfire.id, false)
	campfire.active_recipe_id = &""
	campfire.work_done = 0
	return simulation


func _spot(simulation: VillageSimulation, kind: StringName) -> Dictionary:
	for spot in simulation.get_gathering_spots():
		if spot["kind"] == kind:
			return spot
	return {}


func test_collecting_gives_what_is_there_and_it_grows_back() -> void:
	var simulation := _idle_village()
	var spot := _spot(simulation, &"branches")
	var wood := simulation.get_amount(&"wood")
	var result := simulation.collect_spot(spot["id"])
	assert_ok(result, "collect")
	assert_equal(result.details, {"resource_id": &"wood", "amount": 12}, "received")
	assert_equal(simulation.get_amount(&"wood"), wood + 12, "stored")
	assert_code(simulation.collect_spot(spot["id"]), CommandResult.Code.SPOT_EMPTY, "empty")
	assert_code(simulation.collect_spot(999), CommandResult.Code.UNKNOWN_TARGET, "unknown")
	simulation.advance(44_999)
	assert_equal(_spot(simulation, &"branches")["amount"], 0, "not yet")
	simulation.advance(1)
	assert_equal(_spot(simulation, &"branches")["amount"], 1, "one unit")
	assert_equal(_spot(simulation, &"branches")["minutes_to_full"], 9, "time left")
	simulation.advance(catalog.balance.offline_limit_seconds * 1000)
	assert_equal([_spot(simulation, &"branches")["amount"], _spot(simulation, &"branches")["minutes_to_full"]], [12, 0], "stops at the maximum")
	assert_valid(simulation, "regrown")


func test_tapping_often_yields_nothing_extra() -> void:
	var simulation := _idle_village()
	var id: int = _spot(simulation, &"branches")["id"]
	var collected := 0
	for second in 600:
		simulation.advance(1000)
		set_amount(simulation, &"wood", 0)
		var result := simulation.collect_spot(id)
		if result.is_ok():
			collected += int(result.details["amount"])
	assert_equal(collected, 12 + 599 / 45, "one unit per interval after the first harvest")


func test_what_does_not_fit_stays_in_the_spot() -> void:
	var simulation := _idle_village()
	var id: int = _spot(simulation, &"branches")["id"]
	set_amount(simulation, &"wood", simulation.get_capacity(&"wood") - 5)
	assert_equal(simulation.collect_spot(id).details["amount"], 5, "partial")
	assert_equal(_spot(simulation, &"branches")["amount"], 7, "rest stays")
	assert_code(simulation.collect_spot(id), CommandResult.Code.STORAGE_FULL, "full")
	assert_equal(_spot(simulation, &"branches")["amount"], 7, "untouched")


func test_gathering_occupies_no_villager_and_spots_cannot_be_built_on() -> void:
	var simulation := _idle_village()
	var summary := simulation.get_population_summary()
	simulation.collect_spot(_spot(simulation, &"branches")["id"])
	assert_equal(simulation.get_population_summary(), summary, "nobody works")
	var refused := simulation.check_placement(&"house", _spot(simulation, &"branches")["cell"])
	assert_code(refused, CommandResult.Code.BLOCKED_TERRAIN, "spot")
	assert_equal(refused.details["reason"], "gathering_spot", "explained")


func test_gathering_alone_brings_a_ruined_village_back() -> void:
	var simulation := _idle_village()
	for resource in catalog.resources:
		if resource.category == &"material":
			set_amount(simulation, resource.id, 0)
	for minute in 10:
		simulation.advance(MINUTE)
		for spot in simulation.get_gathering_spots():
			simulation.collect_spot(spot["id"])
	for definition_id: StringName in [&"lumber_hut", &"farm"]:
		assert_ok(simulation.place_building(definition_id, find_free_cell(simulation, definition_id)), String(definition_id))


func test_gathering_is_far_weaker_than_working_buildings() -> void:
	var per_minute := {}
	for cell in catalog.map.spot_cells:
		var spot := catalog.get_spot(catalog.map.spot_cells[cell])
		per_minute[spot.resource_id] = per_minute.get(spot.resource_id, 0.0) + 60.0 / spot.regeneration_seconds
	var producers := {&"wood": [&"lumber_hut", &"fell_timber", 1], &"stone": [&"mine", &"quarry_stone", 1], &"iron": [&"mine", &"mine_iron", 2]}
	for resource_id: StringName in producers:
		var recipe := catalog.get_recipe(producers[resource_id][1])
		var level := catalog.get_building(producers[resource_id][0]).get_level(producers[resource_id][2])
		var building: float = level.worker_slots * recipe.outputs[resource_id] * 60.0 / recipe.work_seconds
		assert_true(per_minute[resource_id] < building, "%s: spots %s, one building %s" % [resource_id, per_minute[resource_id], building])


func test_the_starting_stock_pays_for_the_first_buildings() -> void:
	var simulation := new_simulation()
	for definition_id: StringName in [&"farm", &"lumber_hut", &"house", &"house"]:
		assert_ok(simulation.place_building(definition_id, find_free_cell(simulation, definition_id)), String(definition_id))
	assert_true(simulation.get_amount(&"plank") > 0 and simulation.get_amount(&"stone") > 0, "a little processed material")
	assert_equal(simulation.get_amount(&"iron"), 0, "no iron")


func test_materials_live_in_the_stockyard_and_full_stock_halts_production() -> void:
	var simulation := _idle_village()
	assert_equal([simulation.get_capacity(&"wood"), simulation.get_capacity(&"plank"), simulation.get_capacity(&"stone"), simulation.get_capacity(&"iron")], [200, 80, 80, 50], "stockyard level one")
	assert_false(catalog.get_building(&"warehouse").get_level(1).storage_bonus.has(&"wood"), "the warehouse holds no wood")
	spawn(simulation, &"sawmill")
	set_amount(simulation, &"plank", 79)
	assert_ok(simulation.set_profession_count(&"carpenter", 2), "carpenters")
	var wood := simulation.get_amount(&"wood")
	simulation.advance(10 * MINUTE)
	assert_equal([simulation.get_amount(&"plank"), simulation.get_amount(&"wood")], [79, wood], "no batch is wasted")
	set_amount(simulation, &"plank", 70)
	simulation.advance(20 * MINUTE)
	assert_equal([simulation.get_amount(&"plank"), simulation.get_amount(&"wood")], [79, wood - 12], "three whole batches and no more")


func test_every_resource_names_the_storage_that_holds_it() -> void:
	for resource in catalog.resources:
		var expected := &"stockyard" if [&"wood", &"firewood", &"plank", &"stone", &"iron"].has(resource.id) else &"warehouse"
		assert_equal(resource.storage_id, expected, String(resource.id))
	var broken := catalog.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as GameCatalog
	broken.get_building(&"warehouse").get_level(1).storage_bonus[&"wood"] = 1
	assert_true(ProgressionValidator.new(broken).find_violations().has("warehouse level 1 holds wood, which belongs elsewhere"), "misplaced")


func test_several_storages_add_their_limits_and_the_extra_one_may_go() -> void:
	var simulation := _idle_village()
	var capacity := simulation.get_capacity(&"firewood")
	var first := building_of(simulation, &"stockyard")
	var second := spawn(simulation, &"stockyard")
	assert_equal(simulation.get_capacity(&"firewood"), capacity + 100, "limits add up")
	var report := simulation.get_storage_report(second.id)
	assert_equal([report["storage_id"], report["level"], report["resources"].keys()], [&"stockyard", 1, [&"wood", &"firewood", &"plank", &"stone", &"iron"]], "report")
	assert_equal([report["resources"][&"wood"]["capacity"], report["resources"][&"wood"]["own_capacity"]], [350, 150], "shared pool")
	assert_equal(simulation.get_storage_report(building_of(simulation, &"campfire").id), {}, "stores nothing")
	assert_ok(simulation.demolish_building(first.id), "extra storage")
	assert_code(simulation.demolish_building(second.id), CommandResult.Code.NOT_ALLOWED, "the last one stays")


func test_the_village_overview_sums_the_village() -> void:
	var overview := new_simulation().get_village_overview()
	assert_equal([overview["population"], overview["households_by_level"], overview["comfort"]], [15, {}, 1000], "overview")
	assert_equal(overview["foods"].keys(), [&"grain", &"fish", &"fruit"], "foods")


func test_the_mine_needs_the_mountain() -> void:
	var simulation := new_simulation()
	assert_code(simulation.check_placement(&"mine", Vector2i(5, 9)), CommandResult.Code.NEEDS_MOUNTAIN, "open ground")
	assert_code(simulation.check_placement(&"house", Vector2i(15, 2)), CommandResult.Code.BLOCKED_TERRAIN, "on the mountain")
	assert_equal(simulation.get_mountain_cells(), catalog.map.mountain_cells, "exposed")
	for cell: Vector2i in [Vector2i(14, 5), Vector2i(17, 5)]:
		assert_ok(simulation.place_building(&"mine", cell) if simulation.check_placement(&"mine", cell).is_ok() else simulation.check_placement(&"mine", cell), "room at %s" % cell)
		set_amount(simulation, &"wood", 200)


func test_no_terrain_or_tree_leaves_ground_unreachable() -> void:
	var map := catalog.map
	var blocked := {}
	for cell in map.get_impassable_cells() + map.tree_cells:
		blocked[cell] = true
	var reached := {map.campfire_cell: true}
	var frontier: Array[Vector2i] = [map.campfire_cell]
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if Rect2i(Vector2i.ZERO, map.size).has_point(next) and not blocked.has(next) and not reached.has(next):
				reached[next] = true
				frontier.append(next)
	assert_equal(reached.size(), map.size.x * map.size.y - blocked.size(), "every open cell is reachable")


func test_every_cost_can_be_paid_in_order() -> void:
	assert_equal(ProgressionValidator.new(catalog).find_violations(), PackedStringArray(), "catalog")
	var cramped := catalog.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as GameCatalog
	cramped.get_building(&"house").get_level(2).cost[&"plank"] = 100_000
	assert_true(ProgressionValidator.new(cramped).find_violations().has("house level 2 can never be paid for"), "beyond capacity")
	var circular := catalog.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as GameCatalog
	circular.get_building(&"mine").get_level(2).cost[&"iron"] = 1
	assert_true(ProgressionValidator.new(circular).find_violations().has("mine level 2 can never be paid for"), "needs itself")


func test_the_map_is_refused_when_cells_leave_it_or_repeat() -> void:
	var broken := catalog.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as GameCatalog
	broken.map.mountain_cells.append(Vector2i(40, 0))
	broken.map.water_cells.append(broken.map.mountain_cells[0])
	assert_equal(MapValidator.new(broken).find_violations().size(), 2, "outside and repeated")
