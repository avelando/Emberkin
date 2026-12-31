extends SimulationTestCase

const CROWD := {
	&"house": 30, &"farm": 8, &"orchard": 4, &"fishing_house": 3, &"warehouse": 2, &"stockyard": 2,
	&"lumber_hut": 3, &"sawmill": 2, &"mine": 2, &"textile_workshop": 2, &"healer_hut": 2, &"bandstand": 2,
	&"builder_workshop": 1,
}
const SPARE := {&"farm": 3, &"house": 8}


func test_every_open_cell_can_be_reached_from_the_campfire() -> void:
	var map := catalog.map
	var blocked := _cells(map.get_impassable_cells() + map.tree_cells)
	var start := map.camp_cells[0]
	var seen: Dictionary[Vector2i, bool] = {start: true}
	var frontier: Array[Vector2i] = [start]
	var bounds := Rect2i(Vector2i.ZERO, map.size)
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			var next := cell + side
			if bounds.has_point(next) and not blocked.has(next) and not seen.has(next):
				seen[next] = true
				frontier.append(next)
	assert_equal(seen.size(), map.size.x * map.size.y - blocked.size(), "no open cell is cut off")


func test_the_island_is_surrounded_by_sea_with_beach_and_every_tree_kind() -> void:
	var map := catalog.map
	var sea := _cells(map.sea_cells)
	var fresh := _cells(map.water_cells)
	assert_equal(map.size, Vector2i(64, 64), "size")
	for index in map.size.x:
		for edge: Vector2i in [Vector2i(index, 0), Vector2i(index, 63), Vector2i(0, index), Vector2i(63, index)]:
			assert_true(sea.has(edge), "sea on the rim at %s" % edge)
	assert_false(map.beach_cells.is_empty(), "beach")
	assert_true(map.water_cells.any(func(cell: Vector2i) -> bool: return sea.has(cell + Vector2i.DOWN)), "the river reaches the sea")
	assert_false(fresh.is_empty(), "river and pond")
	var beach := _cells(map.beach_cells)
	for kind in MapDefinition.TREE_KINDS:
		assert_true(map.tree_kinds.has(kind), "%s grows somewhere" % kind)
	for index in map.tree_cells.size():
		if map.get_tree_kind(index) == &"palm":
			assert_true(beach.has(map.tree_cells[index]), "palms grow on the beach")


func test_the_sea_blocks_building_and_the_beach_does_not() -> void:
	var simulation := new_simulation()
	stock_up(simulation, [&"wood"])
	assert_code(simulation.check_placement(&"house", Vector2i(0, 0)), CommandResult.Code.BLOCKED_TERRAIN, "sea")
	var sand := _cells(catalog.map.beach_cells)
	var on_sand := cells_near_campfire(catalog.map).filter(func(cell: Vector2i) -> bool:
		return sand.has(cell) and simulation.check_placement(&"house", cell).is_ok())
	assert_false(on_sand.is_empty(), "houses fit on the beach")


func test_a_crowded_village_fits_with_room_for_roads() -> void:
	var simulation := new_simulation()
	stock_up(simulation, [&"wood", &"plank", &"stone", &"iron"])
	var taken: Array[Rect2i] = []
	for building in simulation.state.buildings:
		taken.append(Rect2i(building.cell, catalog.get_building(building.definition_id).footprint))
	var order: Array[StringName] = []
	for wanted: Dictionary in [CROWD, SPARE]:
		for definition_id: StringName in wanted:
			for index in wanted[definition_id]:
				order.append(definition_id)
	order.sort_custom(func(a: StringName, b: StringName) -> bool:
		var first := catalog.get_building(a)
		var second := catalog.get_building(b)
		if (first.required_terrain == &"") != (second.required_terrain == &""):
			return first.required_terrain != &""
		if first.footprint.x != second.footprint.x:
			return first.footprint.x > second.footprint.x
		return String(a) < String(b))
	var cells := cells_near_campfire(catalog.map)
	var validator := PlacementValidator.new(SimulationContext.new(catalog, simulation.state), ResourceLedger.new(SimulationContext.new(catalog, simulation.state)))
	var homeless: Array[StringName] = []
	for definition_id in order:
		var definition := catalog.get_building(definition_id).duplicate() as BuildingDefinition
		var found := false
		for cell in cells:
			var area := Rect2i(cell, definition.footprint)
			if taken.any(func(other: Rect2i) -> bool: return other.intersects(area.grow(1))):
				continue
			var code := validator.check_placement(definition_id, cell).code
			if code == CommandResult.Code.OK or code == CommandResult.Code.MAX_COUNT_REACHED:
				taken.append(area)
				found = true
				break
		if not found:
			homeless.append(definition_id)
	assert_equal(homeless, [] as Array[StringName], "everything has a place")
	assert_true(CROWD[&"house"] * catalog.get_building(&"house").get_level(1).housing_capacity >= 120, "homes for 120")


func _cells(cells: Array) -> Dictionary[Vector2i, bool]:
	var lookup: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in cells:
		lookup[cell] = true
	return lookup
