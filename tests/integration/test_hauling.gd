extends SimulationTestCase

const FIXTURE := "res://tests/fixtures/village_v3.save"


func _splitting_village() -> VillageSimulation:
	var simulation := new_simulation()
	simulation.set_building_enabled(building_of(simulation, &"campfire").id, false)
	var hut := spawn(simulation, &"lumber_hut")
	simulation.select_recipe(hut.id, &"split_firewood")
	set_amount(simulation, &"firewood", 0)
	set_amount(simulation, &"wood", 1)
	assert_ok(simulation.set_profession_count(&"lumberjack", 3), "crew")
	return simulation


func _until_first_cargo(simulation: VillageSimulation) -> CargoState:
	for step in 600:
		if not simulation.state.cargo.is_empty():
			return simulation.state.cargo[0]
		simulation.advance(100)
	return null


func test_goods_enter_stock_only_when_they_arrive() -> void:
	var simulation := _splitting_village()
	var events := record_events(simulation)
	var cargo := _until_first_cargo(simulation)
	assert_true(cargo != null, "a cargo left the hut")
	assert_equal(cargo.resource_id, &"firewood", "goods")
	var produced := events.filter(func(event: SimulationEvent) -> bool: return event.kind == SimulationEvent.Kind.RESOURCE_PRODUCED and event.details["building_id"] == cargo.from_building_id)
	assert_equal(produced[0].details["cargo_ids"], [cargo.id] as Array[int], "the event names its cargo")
	assert_equal(cargo.to_building_id, building_of(simulation, &"stockyard").id, "taken to the stockyard")
	assert_equal(simulation.get_amount(&"firewood"), 0, "not in stock yet")
	assert_true(simulation.get_storage_report(building_of(simulation, &"stockyard").id)["resources"][&"firewood"]["incoming"] >= cargo.amount, "announced")
	assert_equal(simulation.get_cargo_in_transit()[0]["arrival_ms"], cargo.arrival_ms, "visible to the interface")
	var amount := cargo.amount
	simulation.advance(cargo.arrival_ms - simulation.state.elapsed_ms - 1)
	assert_equal(simulation.get_amount(&"firewood"), 0, "still walking")
	simulation.advance(1)
	assert_equal(simulation.get_amount(&"firewood"), amount, "delivered")
	assert_equal(count_events(events, SimulationEvent.Kind.CARGO_DELIVERED), 1, "announced once")
	assert_valid(simulation, "after delivery")


func test_room_is_kept_for_goods_on_the_way() -> void:
	var simulation := _splitting_village()
	set_amount(simulation, &"wood", 30)
	var room := 3
	set_amount(simulation, &"firewood", simulation.get_capacity(&"firewood") - room)
	sustain(simulation, 5 * MINUTE, [&"grain"])
	assert_equal(stock_of(simulation, &"firewood"), simulation.get_capacity(&"firewood"), "exactly full")
	assert_valid(simulation, "full stockyard")


func test_the_nearest_storage_is_chosen_and_roads_shorten_the_walk() -> void:
	var simulation := _splitting_village()
	var hut := building_of(simulation, &"lumber_hut")
	hut.cell = Vector2i(19, 29)
	var routes := RouteSystem.new(SimulationContext.new(catalog, simulation.state))
	routes.sync()
	var before := routes.find_delivery(hut, &"firewood")
	var paved: Array[Vector2i] = []
	for x in range(19, 40):
		for y in range(26, 39):
			if simulation.check_road(Vector2i(x, y), &"dirt").is_ok():
				paved.append(Vector2i(x, y))
	assert_ok(simulation.place_road(paved, &"dirt"), "paved")
	routes.sync()
	assert_true(routes.find_delivery(hut, &"firewood").y < before.y, "faster on roads")
	var second := spawn(simulation, &"stockyard")
	second.cell = hut.cell + Vector2i(0, -6)
	routes.sync()
	assert_equal(routes.find_delivery(hut, &"firewood").x, second.id, "the closer stockyard")


func test_a_walled_in_building_still_delivers() -> void:
	var simulation := _splitting_village()
	var hut := building_of(simulation, &"lumber_hut")
	var area := Rect2i(hut.cell, catalog.get_building(&"lumber_hut").footprint).grow(1)
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			var tree := TreeState.new()
			tree.id = simulation.state.trees.size() + 1
			tree.cell = Vector2i(x, y)
			tree.growth_required = 1
			tree.growth_done = 1
			if not Rect2i(hut.cell, catalog.get_building(&"lumber_hut").footprint).has_point(tree.cell):
				simulation.state.trees.append(tree)
	normalize(simulation)
	var cargo := _until_first_cargo(simulation)
	assert_true(cargo != null and cargo.arrival_ms > cargo.departure_ms, "slower, never stuck")


func test_demolishing_the_destination_does_not_lose_the_goods() -> void:
	var simulation := _splitting_village()
	var second := spawn(simulation, &"stockyard")
	var cargo := _until_first_cargo(simulation)
	var amount := cargo.amount
	var target := second.id if cargo.to_building_id == second.id else building_of(simulation, &"stockyard").id
	assert_ok(simulation.demolish_building(target), "demolished")
	simulation.advance(2 * MINUTE)
	assert_true(simulation.get_amount(&"firewood") >= amount, "arrived")
	assert_valid(simulation, "after demolition")


func test_a_version_three_village_starts_hauling_with_nothing_on_the_road() -> void:
	var sandbox := SaveSandbox.new()
	sandbox.write_bytes("village.save", FileAccess.get_file_as_bytes(FIXTURE))
	var result := sandbox.create_store(null, catalog).load()
	assert_true(result.is_ok(), "loads: %s" % [result.rejections])
	assert_equal([result.state.cargo.size(), result.state.roads.size(), result.state.next_cargo_id], [0, 0, 1], "empty")
	sandbox.remove()
