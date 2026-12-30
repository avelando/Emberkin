extends TestCase

var catalog: GameCatalog
var navigation: VillageNavigation
var state: VillageState


func before_each() -> void:
	catalog = MapFixtures.create_catalog()
	navigation = VillageNavigation.new(catalog.map, catalog)
	state = VillageState.new()
	state.trees = [MapFixtures.tree(1, Vector2i(12, 2))]
	state.buildings = [
		MapFixtures.building(1, &"farm", Vector2i(5, 5)),
		MapFixtures.building(2, &"house", Vector2i(9, 5)),
	]
	navigation.sync(state)


func _blocked_cells() -> Dictionary[Vector2i, bool]:
	var blocked: Dictionary[Vector2i, bool] = {}
	for cell in catalog.map.water_cells:
		blocked[cell] = true
	for tree in state.trees:
		blocked[tree.cell] = true
	for building in state.buildings:
		var footprint := catalog.get_building(building.definition_id).footprint
		for x in footprint.x:
			for y in footprint.y:
				blocked[building.cell + Vector2i(x, y)] = true
	return blocked


func _is_valid_path(path: Array[Vector2i], blocked: Dictionary[Vector2i, bool]) -> bool:
	for index in path.size():
		if blocked.has(path[index]):
			return false
		if index == 0:
			continue
		var previous := path[index - 1]
		var step := path[index] - previous
		if maxi(absi(step.x), absi(step.y)) != 1:
			return false
		if step.x != 0 and step.y != 0:
			if blocked.has(previous + Vector2i(step.x, 0)) or blocked.has(previous + Vector2i(0, step.y)):
				return false
	return true


func test_paths_never_cross_obstacles_or_cut_corners() -> void:
	var generator := RandomNumberGenerator.new()
	generator.seed = 7
	var blocked := _blocked_cells()
	var invalid := 0
	var wrong_ends := 0
	for attempt in 400:
		var from := Vector2i(generator.randi_range(0, 15), generator.randi_range(0, 15))
		var to := Vector2i(generator.randi_range(0, 15), generator.randi_range(0, 15))
		var path := navigation.find_path(from, to)
		if path.is_empty() or not _is_valid_path(path, blocked):
			invalid += 1
		elif not blocked.has(from) and not blocked.has(to):
			if path[0] != from or path[-1] != to:
				wrong_ends += 1
	assert_equal(invalid, 0, "every path is valid")
	assert_equal(wrong_ends, 0, "open endpoints are honoured")


func test_access_cells_surround_the_footprint() -> void:
	var cells := navigation.access_cells(1)
	assert_equal(cells.size(), 12, "three cells on each side")
	assert_false(cells.has(Vector2i(4, 4)), "diagonal corners are not access points")
	assert_equal(navigation.access_cells(99), [] as Array[Vector2i], "unknown building")


func test_path_to_building_ends_at_the_nearest_access_cell() -> void:
	var path := navigation.find_path_to_building(Vector2i(6, 12), 1)
	assert_equal(path[-1], Vector2i(6, 8), "south side is closest")
	assert_true(_is_valid_path(path, _blocked_cells()), "path is valid")


func test_blocked_target_and_start_fall_back_to_nearest_cell() -> void:
	var into_building := navigation.find_path(Vector2i(6, 12), Vector2i(6, 6))
	assert_equal((into_building[-1] - Vector2i(6, 6)).length_squared(), 4, "stops beside the farm")
	var out_of_building := navigation.find_path(Vector2i(6, 6), Vector2i(6, 12))
	assert_true(navigation.is_walkable(out_of_building[0]), "starts on open ground")
	assert_equal(out_of_building[-1], Vector2i(6, 12), "reaches the target")
	var outside := navigation.find_path(Vector2i(-4, -4), Vector2i(40, 40))
	assert_equal(outside[0], Vector2i(0, 0), "start is brought inside")
	assert_equal(outside[-1], Vector2i(15, 15), "target is brought inside")


func test_enclosed_target_uses_the_nearest_reachable_cell() -> void:
	state.trees = [
		MapFixtures.tree(1, Vector2i(13, 12)),
		MapFixtures.tree(2, Vector2i(14, 13)),
		MapFixtures.tree(3, Vector2i(13, 14)),
		MapFixtures.tree(4, Vector2i(12, 13)),
	]
	navigation.sync(state)
	var path := navigation.find_path(Vector2i(3, 13), Vector2i(13, 13))
	assert_equal((path[-1] - Vector2i(13, 13)).length_squared(), 2, "stops at a ring diagonal")
	assert_true(_is_valid_path(path, _blocked_cells()), "path stays outside the ring")


func test_fully_blocked_map_returns_no_path() -> void:
	var map := MapDefinition.new()
	map.size = Vector2i(2, 1)
	map.water_cells = [Vector2i(0, 0), Vector2i(1, 0)]
	var flooded := VillageNavigation.new(map, catalog)
	assert_equal(flooded.find_path(Vector2i.ZERO, Vector2i(1, 0)), [] as Array[Vector2i], "nowhere to go")


func test_changes_are_applied_incrementally() -> void:
	var emissions: Array[bool] = []
	navigation.changed.connect(func() -> void: emissions.append(true))
	assert_false(navigation.sync(state), "same state changes nothing")
	state.buildings.remove_at(0)
	assert_true(navigation.sync(state), "demolition is applied")
	assert_true(navigation.is_walkable(Vector2i(6, 6)), "cells are freed")
	assert_false(navigation.is_walkable(Vector2i(9, 5)), "other building stays")
	state.buildings[0] = MapFixtures.building(2, &"house", Vector2i(2, 9))
	assert_true(navigation.sync_buildings(state.buildings), "moved building is applied")
	assert_true(navigation.is_walkable(Vector2i(9, 5)), "old cells are freed")
	assert_false(navigation.is_walkable(Vector2i(2, 9)), "new cells are blocked")
	assert_equal(emissions.size(), 2, "one signal per change")


func test_overlapping_blockers_are_counted() -> void:
	state.buildings.append(MapFixtures.building(3, &"house", Vector2i(12, 2)))
	navigation.sync(state)
	state.buildings.pop_back()
	navigation.sync(state)
	assert_false(navigation.is_walkable(Vector2i(12, 2)), "tree still blocks")
	assert_true(navigation.is_walkable(Vector2i(13, 2)), "rest of the footprint is free")
