extends SimulationTestCase

const MAP_SCENE := preload("res://src/presentation/map/village_map.tscn")

var _map: VillageMap


func before_each() -> void:
	_map = MAP_SCENE.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_map)
	_map.configure(catalog)


func after_each() -> void:
	_map.queue_free()


func test_map_agrees_with_the_simulation_about_free_cells() -> void:
	var simulation := new_simulation()
	_map.sync(simulation.state)
	var disagreements := 0
	for x in catalog.map.size.x - 1:
		for y in catalog.map.size.y - 1:
			var is_blocked := false
			for offset: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
				is_blocked = is_blocked or _map.is_cell_blocked(Vector2i(x, y) + offset)
			var is_refused := not simulation.check_placement(&"house", Vector2i(x, y)).is_ok()
			disagreements += int(is_blocked != is_refused)
	assert_equal(disagreements, 0, "cells where the map and the rules disagree")


func test_villagers_can_reach_every_initial_building() -> void:
	var simulation := new_simulation()
	var navigation := VillageNavigation.new(catalog.map, catalog)
	navigation.sync(simulation.state)
	for camp_cell in catalog.map.camp_cells:
		assert_true(navigation.is_walkable(camp_cell), "camp cell %s is walkable" % camp_cell)
		for building in simulation.state.buildings:
			var path := navigation.find_path_to_building(camp_cell, building.id)
			assert_true(not path.is_empty() and navigation.access_cells(building.id).has(path[-1]), "%s reaches %s" % [camp_cell, building.definition_id])
