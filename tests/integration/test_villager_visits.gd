extends SimulationTestCase

const BUILDINGS: Array[StringName] = [
	&"farm", &"orchard", &"fishing_house", &"mine", &"sawmill", &"textile_workshop", &"lumber_hut", &"builder_workshop",
]

var _village: VillagerVillage


func after_each() -> void:
	if _village != null:
		_village.free_village()
		_village = null


func _add_building(simulation: VillageSimulation, id: StringName, cell: Vector2i) -> BuildingState:
	var building := BuildingState.new()
	building.id = simulation.state.next_building_id
	simulation.state.next_building_id += 1
	building.definition_id = id
	building.level = 1
	building.cell = cell
	simulation.state.buildings.append(building)
	return building


func _open(simulation: VillageSimulation) -> VillagerVisits:
	_village = VillagerVillage.new(simulation)
	var world := VillagerWorld.new(catalog)
	world.refresh(simulation.state, simulation.get_season())
	var random := RandomNumberGenerator.new()
	var places := VillagerPlaces.new(_village.director.navigation, catalog.map.size, random)
	return VillagerVisits.new(world, places, random)


func test_every_station_is_reached_through_the_open_side() -> void:
	var simulation := new_simulation()
	simulation.state.trees.clear()
	simulation.state.spots.clear()
	var cell := Vector2i(12, 42)
	for id in BUILDINGS:
		_add_building(simulation, id, cell)
		cell.x += 8
		if cell.x > 40:
			cell = Vector2i(12, cell.y - 24)
	var visits := _open(simulation)
	for building in simulation.state.buildings:
		var definition := catalog.get_building(building.definition_id)
		if not BUILDINGS.has(definition.id):
			continue
		var rect := Rect2(building.cell, definition.footprint)
		for point in definition.get_level(1).work_points:
			var visit := visits.pick_work(building, 1)
			assert_true(visit != null, "%s offers a station" % definition.id)
			if visit == null:
				break
			assert_true(rect.grow(0.01).has_point(visit.entrance), "%s entrance %s" % [definition.id, visit.entrance])
			assert_true(rect.has_point(visit.point), "%s station %s" % [definition.id, visit.point])
			assert_false(Rect2i(rect).has_point(visit.outside), "%s waits outside" % definition.id)
			assert_true(visit.outside.x >= rect.end.x or visit.outside.y >= rect.end.y, "%s is entered from the front" % definition.id)


func test_every_resident_has_a_bed() -> void:
	var simulation := new_simulation()
	var home := simulation.state.buildings.filter(func(entry: BuildingState) -> bool: return entry.definition_id == &"house")
	if home.is_empty():
		simulation.state.trees.clear()
		home = [_add_building(simulation, &"house", Vector2i(23, 27))]
	var visits := _open(simulation)
	var house: BuildingState = home[0]
	var definition := catalog.get_building(&"house")
	for number in range(1, definition.levels.size() + 1):
		house.level = number
		var level := definition.get_level(number)
		assert_equal(level.rest_points.size(), level.housing_capacity, "beds at level %d" % number)
		var bed := visits.pick_bed(house, 1)
		assert_true(bed != null and bed.height > 0.0 and bed.feet != Vector2.ZERO, "bed at level %d" % number)


func test_roads_are_faster_and_preferred() -> void:
	var simulation := new_simulation()
	simulation.state.trees.clear()
	simulation.state.spots.clear()
	for x in range(20, 40):
		var road := RoadState.new()
		road.cell = Vector2i(x, 45)
		road.road_id = &"asphalt"
		simulation.state.roads.append(road)
	var world := VillagerWorld.new(catalog)
	world.refresh(simulation.state, simulation.get_season())
	assert_equal(world.pace_at(Vector2i(25, 45)), 2.0, "asphalt pace")
	assert_equal(world.pace_at(Vector2i(25, 46)), 1.0, "grass pace")
	var navigation := VillageNavigation.new(catalog.map, catalog)
	navigation.sync(simulation.state)
	var path := navigation.direct_path(Vector2i(20, 46), Vector2i(39, 46))
	var paved := path.filter(func(cell: Vector2i) -> bool: return cell.y == 45).size()
	assert_true(paved > 15, "the route follows the road, %d cells" % paved)


func test_fields_are_entered_through_the_gate() -> void:
	for id: StringName in [&"farm", &"orchard"]:
		var gate := BuildingArt.gate_of(id, 1, catalog.get_building(id).footprint)
		assert_true(gate.is_equal_approx(Vector2(2.95, 5.8)), "%s gate at %s" % [id, gate])


func test_workers_go_in_work_apart_and_come_out() -> void:
	var simulation := new_simulation()
	var farm := simulation.state.buildings.filter(func(entry: BuildingState) -> bool: return entry.definition_id == &"farm")
	if farm.is_empty():
		simulation.state.trees.clear()
		farm = [_add_building(simulation, &"farm", Vector2i(23, 34))]
	simulation.set_profession_count(&"farmer", 3)
	_open(simulation)
	_village.run(60.0)
	var points: Dictionary[Vector2, bool] = {}
	for actor in _village.actors():
		if actor.profession_id == &"farmer" and actor.is_performing and actor.visit != null:
			points[actor.motor.position] = true
	assert_true(points.size() >= 2, "farmers work inside at different places, got %d" % points.size())
	assert_equal(_village.illegal_positions(), PackedStringArray(), "positions")
	simulation.set_profession_count(&"farmer", 0)
	_village.run(60.0)
	for actor in _village.actors():
		assert_true(actor.visit == null, "villager %d left" % actor.villager_id)
	assert_equal(_village.illegal_positions(), PackedStringArray(), "positions afterwards")
