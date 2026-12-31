extends SimulationTestCase

const OPEN_GROUND := Vector2i(21, 28)


func test_building_without_resources_reports_missing() -> void:
	var simulation := new_simulation()
	set_amount(simulation, &"wood", 10)
	var cell := find_free_cell(simulation, &"farm")
	var result := simulation.place_building(&"farm", cell)
	assert_code(result, CommandResult.Code.INSUFFICIENT_RESOURCES, "farm")
	assert_equal(result.details["missing"], {&"wood": 20}, "missing wood")
	assert_equal(simulation.state.buildings.size(), 3, "nothing placed")


func test_placement_rules() -> void:
	var simulation := new_simulation()
	assert_code(simulation.check_placement(&"farm", Vector2i(60, 30)), CommandResult.Code.OUT_OF_BOUNDS, "bounds")
	assert_code(simulation.check_placement(&"farm", simulation.catalog.map.campfire_cell - Vector2i.ONE), CommandResult.Code.OVERLAPS_BUILDING, "overlap")
	assert_code(simulation.check_placement(&"house", simulation.catalog.map.water_cells[0]), CommandResult.Code.BLOCKED_TERRAIN, "water")
	assert_code(simulation.check_placement(&"house", simulation.catalog.map.tree_cells[0]), CommandResult.Code.BLOCKED_TERRAIN, "tree")
	assert_code(simulation.check_placement(&"castle", OPEN_GROUND), CommandResult.Code.UNKNOWN_TARGET, "unknown")
	assert_ok(simulation.check_placement(&"house", OPEN_GROUND), "free ground")


func test_construction_waits_for_builders_then_progresses() -> void:
	var simulation := new_simulation()
	var events := record_events(simulation)
	var result := simulation.place_building(&"farm", find_free_cell(simulation, &"farm"))
	assert_ok(result, "place")
	var id: int = result.details["building_id"]
	assert_equal(simulation.get_available(&"wood"), 90, "reserved")
	simulation.advance(2 * MINUTE)
	assert_equal(simulation.get_construction_progress(id), 0.0, "waiting")
	assert_ok(simulation.set_profession_count(&"builder", 2), "builders")
	assert_equal(simulation.get_workers(id).size(), 2, "builders on site")
	simulation.advance(30_000)
	assert_equal(simulation.get_construction_progress(id), 0.5, "half built")
	simulation.advance(30_000)
	var farm := simulation.state.find_building(id)
	assert_equal(farm.level, 1, "completed")
	assert_false(farm.is_under_construction(), "no construction")
	assert_equal(count_events(events, SimulationEvent.Kind.CONSTRUCTION_STARTED), 1, "started once")
	assert_equal(count_events(events, SimulationEvent.Kind.CONSTRUCTION_COMPLETED), 1, "completed once")
	assert_equal(simulation.state.reserved[&"wood"], 0, "nothing reserved")
	assert_valid(simulation, "built")


func test_cancel_before_any_stage_returns_everything() -> void:
	var simulation := new_simulation()
	var id: int = simulation.place_building(&"farm", find_free_cell(simulation, &"farm")).details["building_id"]
	assert_ok(simulation.cancel_construction(id), "cancel")
	assert_equal(simulation.get_available(&"wood"), 120, "full refund")
	assert_equal(simulation.state.find_building(id), null, "removed")
	assert_code(simulation.cancel_construction(id), CommandResult.Code.UNKNOWN_TARGET, "twice")
	assert_valid(simulation, "cancelled")


func test_cancel_after_stages_returns_a_fraction() -> void:
	var simulation := new_simulation()
	simulation.set_building_enabled(building_of(simulation, &"campfire").id, false)
	simulation.set_profession_count(&"builder", 2)
	var id: int = simulation.place_building(&"farm", find_free_cell(simulation, &"farm")).details["building_id"]
	simulation.advance(20_000)
	assert_equal(simulation.state.find_building(id).construction.stages_consumed, 2, "two stages")
	assert_equal(simulation.get_amount(&"wood"), 105, "consumed half")
	assert_ok(simulation.cancel_construction(id), "cancel")
	assert_equal(simulation.get_amount(&"wood"), 112, "half of consumed returned")
	assert_equal(simulation.state.reserved[&"wood"], 0, "released")
	assert_valid(simulation, "cancelled")


func test_cancelling_an_upgrade_keeps_the_level() -> void:
	var simulation := new_simulation()
	var farm := spawn(simulation, &"farm")
	stock_up(simulation, [&"plank", &"stone"])
	assert_ok(simulation.upgrade_building(farm.id), "upgrade")
	assert_code(simulation.upgrade_building(farm.id), CommandResult.Code.ALREADY_UNDER_CONSTRUCTION, "twice")
	assert_code(simulation.demolish_building(farm.id), CommandResult.Code.ALREADY_UNDER_CONSTRUCTION, "demolish")
	assert_ok(simulation.cancel_construction(farm.id), "cancel")
	assert_equal(farm.level, 1, "level kept")
	assert_code(simulation.cancel_construction(farm.id), CommandResult.Code.NOT_UNDER_CONSTRUCTION, "nothing to cancel")


func test_two_builds_compete_for_the_same_resources() -> void:
	var simulation := new_simulation()
	set_amount(simulation, &"wood", 40)
	assert_ok(simulation.place_building(&"farm", find_free_cell(simulation, &"farm")), "first")
	var result := simulation.place_building(&"farm", find_free_cell(simulation, &"farm"))
	assert_code(result, CommandResult.Code.INSUFFICIENT_RESOURCES, "second")
	assert_equal(result.details["missing"], {&"wood": 20}, "missing")
	assert_valid(simulation, "reservation")


func test_protected_stock_blocks_construction() -> void:
	var simulation := new_simulation()
	assert_ok(simulation.set_protected_stock(&"wood", 100), "protect")
	assert_code(simulation.place_building(&"farm", find_free_cell(simulation, &"farm")), CommandResult.Code.INSUFFICIENT_RESOURCES, "protected")
	assert_code(simulation.set_protected_stock(&"wood", -1), CommandResult.Code.INVALID_VALUE, "negative")


func test_only_the_first_sites_are_active_and_the_workshop_adds_one() -> void:
	var simulation := new_simulation()
	simulation.set_profession_count(&"builder", 4)
	var first: int = simulation.place_building(&"house", find_free_cell(simulation, &"house")).details["building_id"]
	var second: int = simulation.place_building(&"house", find_free_cell(simulation, &"house")).details["building_id"]
	assert_equal(simulation.get_workers(first).size(), 2, "first site manned")
	assert_equal(simulation.get_workers(second).size(), 0, "second site queued")
	spawn(simulation, &"builder_workshop")
	assert_equal(simulation.get_workers(second).size(), 2, "workshop opens a second site")
	assert_valid(simulation, "two sites")


func test_requirements_and_max_level() -> void:
	var simulation := new_simulation()
	var farm := spawn(simulation, &"farm", 2)
	stock_up(simulation, [&"wood", &"cloth"])
	var result := simulation.upgrade_building(farm.id)
	assert_code(result, CommandResult.Code.REQUIREMENT_NOT_MET, "needs warehouse")
	assert_equal(result.details["required"], {&"warehouse": 2}, "required")
	var top := spawn(simulation, &"farm", 3)
	assert_code(simulation.check_upgrade(top.id), CommandResult.Code.MAX_LEVEL_REACHED, "maximum")


func test_demolition_refunds_and_respects_residents() -> void:
	var simulation := new_simulation()
	var house := spawn(simulation, &"house")
	for index in 4:
		_add_villager(simulation)
	normalize(simulation)
	assert_code(simulation.demolish_building(house.id), CommandResult.Code.NOT_ALLOWED, "residents have nowhere to go")
	simulation.state.villagers.resize(15)
	normalize(simulation)
	var wood := simulation.get_amount(&"wood")
	assert_ok(simulation.demolish_building(house.id), "demolish")
	assert_equal(simulation.get_amount(&"wood"), wood + 12, "partial refund")
	assert_valid(simulation, "demolished")


func test_losing_capacity_keeps_the_surplus_valid() -> void:
	var custom := catalog.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as GameCatalog
	custom.get_building(&"warehouse").keeps_one = false
	var simulation := VillageSimulation.create_new(custom, 1)
	stock_up(simulation, [&"grain"])
	assert_ok(simulation.demolish_building(building_of(simulation, &"warehouse").id), "demolish storage")
	assert_equal(simulation.get_amount(&"grain"), 200, "surplus kept")
	assert_equal(simulation.get_capacity(&"grain"), 100, "capacity dropped")
	assert_valid(simulation, "surplus allowed")
	simulation.advance(2 * MINUTE)
	assert_valid(simulation, "surplus shrinking")


func _add_villager(simulation: VillageSimulation) -> void:
	var context := SimulationContext.new(catalog, simulation.state)
	PopulationSystem.new(context, ResourceLedger.new(context)).add_villager()
