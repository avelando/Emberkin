extends SimulationTestCase


func test_new_game_has_fifteen_unique_unassigned_villagers() -> void:
	var simulation := new_simulation()
	var ids := {}
	var names := {}
	var appearances := {}
	for villager in simulation.state.villagers:
		ids[villager.id] = true
		names[villager.given_name] = true
		appearances[villager.appearance] = true
		assert_equal(villager.profession_id, &"", "villagers start without profession")
	assert_equal(simulation.state.villagers.size(), 15, "population")
	assert_equal(ids.size(), 15, "unique ids")
	assert_equal(names.size(), 15, "unique names")
	assert_equal(appearances.size(), 15, "unique appearances")
	assert_valid(simulation, "new game invariants")


func test_new_game_resources_and_buildings() -> void:
	var simulation := new_simulation()
	assert_equal(simulation.get_amount(&"grain"), 120, "food")
	assert_equal(simulation.get_amount(&"wood"), 120, "wood")
	assert_equal(simulation.get_amount(&"firewood"), 40, "firewood")
	assert_equal(simulation.get_amount(&"fiber"), 10, "fiber")
	assert_equal(simulation.get_capacity(&"grain"), 200, "food capacity")
	assert_equal(simulation.state.buildings.size(), 3, "initial buildings")
	var summary := simulation.get_population_summary()
	assert_equal(summary["unassigned"], 15, "unassigned")
	assert_equal(summary["active"], 4, "campfire gatherers")
	assert_equal(summary["camping"], 15, "everyone camps")
	assert_equal(summary["housing_capacity"], 0, "no houses")


func test_same_seed_creates_the_same_village() -> void:
	assert_equal(dump_state(new_simulation(3).state), dump_state(new_simulation(3).state), "same seed")
	assert_true(dump_state(new_simulation(3).state) != dump_state(new_simulation(4).state), "different seed")


func test_map_has_trees_pond_and_free_camp_cells() -> void:
	var map := catalog.map
	assert_true(map.tree_cells.size() >= 55 and map.tree_cells.size() <= 65, "about sixty trees")
	assert_false(map.water_cells.is_empty(), "pond exists")
	assert_false(map.mountain_cells.is_empty(), "mountain exists")
	assert_equal(MapValidator.new(catalog).find_violations(), PackedStringArray(), "cells are inside the map and do not collide")


func test_catalog_defines_every_identifier() -> void:
	for id: StringName in [&"grain", &"fish", &"fruit", &"wood", &"firewood", &"fiber", &"cloth", &"winter_clothes", &"plank", &"stone", &"iron"]:
		assert_true(catalog.get_resource(id) != null, "resource %s" % id)
	for id: StringName in [&"farmer", &"lumberjack", &"builder", &"tailor", &"fisher", &"healer", &"entertainer", &"carpenter", &"miner"]:
		assert_true(catalog.get_profession(id) != null, "profession %s" % id)
	for id: StringName in [&"gather_supplies", &"grow_grain", &"grow_flax", &"fell_timber", &"split_firewood", &"weave_cloth", &"sew_winter_clothes", &"grow_fruit", &"catch_fish", &"saw_planks", &"quarry_stone", &"mine_iron"]:
		assert_true(catalog.get_recipe(id) != null, "recipe %s" % id)
	for id: StringName in [&"campfire", &"warehouse", &"house", &"farm", &"lumber_hut", &"builder_workshop", &"textile_workshop", &"orchard", &"fishing_house", &"healer_hut", &"bandstand", &"stockyard", &"sawmill", &"mine"]:
		assert_equal(catalog.get_building(id).get_max_level(), 3, "levels of %s" % id)
	assert_equal(catalog.seasons.size(), 4, "seasons")


func test_initial_buildings_cannot_be_duplicated_or_demolished() -> void:
	var simulation := new_simulation()
	for id: StringName in GameCatalog.STARTING_BUILDINGS:
		assert_code(simulation.place_building(id, Vector2i(7, 7)), CommandResult.Code.MAX_COUNT_REACHED, "duplicate %s" % id)
		assert_code(simulation.demolish_building(building_of(simulation, id).id), CommandResult.Code.NOT_ALLOWED, "demolish %s" % id)
