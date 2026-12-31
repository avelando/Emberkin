extends SimulationTestCase


func _open_cells(simulation: VillageSimulation, count: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in cells_near_campfire(catalog.map):
		if cells.size() < count and simulation.check_road(cell, &"dirt").is_ok():
			cells.append(cell)
	return cells


func test_dirt_is_free_and_removable() -> void:
	var simulation := new_simulation()
	var cells := _open_cells(simulation, 5)
	var wood := simulation.get_amount(&"wood")
	assert_ok(simulation.place_road(cells, &"dirt"), "placed")
	assert_equal(simulation.get_roads().size(), 5, "cells")
	assert_equal(simulation.get_amount(&"wood"), wood, "free")
	var lonely: Array[Vector2i] = [Vector2i(21, 28)]
	assert_ok(simulation.place_road(lonely, &"dirt"), "one more")
	assert_code(simulation.check_placement(&"house", lonely[0]), CommandResult.Code.BLOCKED_TERRAIN, "nothing is built on a road")
	assert_ok(simulation.remove_road(lonely), "taken up")
	assert_ok(simulation.remove_road(cells), "removed")
	assert_equal(simulation.get_roads(), [] as Array[Dictionary], "gone")
	assert_code(simulation.remove_road(cells), CommandResult.Code.UNKNOWN_TARGET, "nothing left")


func test_roads_refuse_bad_ground_and_unmet_requirements() -> void:
	var simulation := new_simulation()
	var campfire := building_of(simulation, &"campfire")
	assert_code(simulation.check_road(campfire.cell, &"dirt"), CommandResult.Code.OVERLAPS_BUILDING, "building")
	assert_code(simulation.check_road(Vector2i.ZERO, &"dirt"), CommandResult.Code.BLOCKED_TERRAIN, "sea")
	assert_code(simulation.check_road(catalog.map.tree_cells[0], &"dirt"), CommandResult.Code.BLOCKED_TERRAIN, "tree")
	assert_code(simulation.check_road(Vector2i(-1, 0), &"dirt"), CommandResult.Code.OUT_OF_BOUNDS, "outside")
	assert_code(simulation.check_road(_open_cells(simulation, 1)[0], &"stone"), CommandResult.Code.REQUIREMENT_NOT_MET, "needs a workshop")
	var mixed: Array[Vector2i] = _open_cells(simulation, 2)
	mixed.append(campfire.cell)
	assert_code(simulation.place_road(mixed, &"dirt"), CommandResult.Code.OVERLAPS_BUILDING, "all or nothing")
	assert_equal(simulation.get_roads().size(), 0, "none placed")


func test_stone_and_asphalt_are_paid_in_batches() -> void:
	var simulation := new_simulation()
	spawn(simulation, &"builder_workshop", 3)
	stock_up(simulation, [&"stone", &"iron"])
	var cells := _open_cells(simulation, 10)
	var stone := simulation.get_amount(&"stone")
	var iron := simulation.get_amount(&"iron")
	assert_ok(simulation.place_road(cells.slice(0, 3), &"stone"), "stone")
	assert_equal(simulation.get_amount(&"stone"), stone - 3, "one per cell")
	assert_ok(simulation.place_road(cells.slice(3, 4), &"asphalt"), "first cell")
	assert_equal([simulation.get_amount(&"stone"), simulation.get_amount(&"iron")], [stone - 5, iron - 1], "one batch")
	assert_ok(simulation.place_road(cells.slice(4, 7), &"asphalt"), "three more")
	assert_equal([simulation.get_amount(&"stone"), simulation.get_amount(&"iron")], [stone - 5, iron - 1], "already paid")
	assert_ok(simulation.place_road(cells.slice(3, 7), &"asphalt"), "again")
	assert_equal(simulation.get_amount(&"iron"), iron - 1, "nothing charged twice")
	var types := simulation.get_road_types()
	assert_equal(types.map(func(type: Dictionary) -> StringName: return type["id"]), [&"dirt", &"stone", &"asphalt"], "types")
	assert_true(types[2]["is_unlocked"], "unlocked")
	assert_valid(simulation, "paved")


func test_services_reach_only_so_far_and_roads_extend_it() -> void:
	var short_sighted := catalog.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as GameCatalog
	short_sighted.get_building(&"bandstand").get_level(1).service_reach_cells = 14
	var state := new_simulation().state
	var bandstand := _place(state, &"bandstand", Vector2i(16, 28))
	var house := _place(state, &"house", Vector2i(39, 28))
	state.trees.clear()
	var routes := RouteSystem.new(SimulationContext.new(short_sighted, state))
	routes.sync()
	assert_false(routes.is_within_reach(bandstand, house), "too far on grass")
	for x in range(20, 39):
		var road := RoadState.new()
		road.cell = Vector2i(x, 28)
		road.road_id = &"asphalt"
		state.roads.append(road)
	routes.sync()
	assert_true(routes.is_within_reach(bandstand, house), "near by asphalt")


func test_a_home_boxed_in_by_neighbours_is_still_served() -> void:
	var state := new_simulation().state
	state.trees.clear()
	var bandstand := _place(state, &"bandstand", Vector2i(14, 26))
	var house := _place(state, &"house", Vector2i(24, 27))
	for offset: Vector2i in [Vector2i(-3, -3), Vector2i(0, -3), Vector2i(3, -3), Vector2i(-3, 0), Vector2i(3, 0), Vector2i(-3, 3), Vector2i(0, 3), Vector2i(3, 3)]:
		_place(state, &"house", house.cell + offset)
	var routes := RouteSystem.new(SimulationContext.new(catalog, state))
	routes.sync()
	assert_true(routes.is_within_reach(bandstand, house), "through the neighbours")


func _place(state: VillageState, definition_id: StringName, cell: Vector2i) -> BuildingState:
	var building := BuildingState.new()
	building.id = state.next_building_id
	state.next_building_id += 1
	building.definition_id = definition_id
	building.cell = cell
	building.level = 1
	state.buildings.append(building)
	return building


func test_the_reach_preview_lists_the_homes_it_would_serve() -> void:
	var simulation := new_simulation()
	var house := spawn(simulation, &"house")
	var cell := find_free_cell(simulation, &"bandstand")
	var preview := simulation.get_reach_preview(&"bandstand", cell)
	assert_false(preview["cells"].is_empty(), "cells")
	assert_true(preview["household_ids"].has(house.id), "nearby home")
	assert_equal(simulation.get_reach_preview(&"farm", cell), {}, "not a service")
