extends SimulationTestCase

var _village: VillagerVillage


func after_each() -> void:
	if _village != null:
		_village.free_village()
		_village = null


func test_every_initial_villager_appears_directly_on_legal_ground() -> void:
	_village = VillagerVillage.new(new_simulation())
	assert_equal(_village.director.get_actor_count(), _village.simulation.state.villagers.size(), "actors")
	for actor in _village.actors():
		assert_true(_village.map.get_villager_node(actor.villager_id) == actor, "actor is registered in the map")
		assert_true(actor.is_performing, "villager %d is already doing something" % actor.villager_id)
		assert_equal(actor.position, GridProjection.grid_to_screen(actor.motor.position), "screen position")
	assert_equal(_village.illegal_positions(), PackedStringArray(), "positions")
	assert_equal(_village.contradictions(), PackedStringArray(), "consistency")


func test_initial_villagers_do_not_share_a_standing_cell() -> void:
	_village = VillagerVillage.new(new_simulation())
	var cells := {}
	for actor in _village.actors():
		cells[actor.motor.cell()] = true
	assert_equal(cells.size(), _village.director.get_actor_count(), "distinct cells")


func test_a_newcomer_walks_in_from_the_beach() -> void:
	var simulation := new_simulation()
	_village = VillagerVillage.new(simulation)
	var before := simulation.state.villagers.size()
	_add_villager(simulation)
	_village.step(1, false)
	var newcomer := _village.director.get_actor(simulation.state.villagers[before].id)
	var cell := newcomer.motor.cell()
	assert_true(catalog.map.beach_cells.has(cell), "starts on the beach, got %s" % cell)
	_village.run(3.0, false)
	assert_true(newcomer.motor.is_moving(), "walks")
	assert_true([&"walk", &"carry"].has(newcomer.visual.animation), "walk animation")
	_village.run(40.0, false)
	assert_true(absi(newcomer.motor.cell().x - catalog.map.campfire_cell.x) < 12, "reached the village")
	assert_equal(_village.illegal_positions(), PackedStringArray(), "positions")


func test_a_time_jump_places_newcomers_directly() -> void:
	var simulation := new_simulation()
	_village = VillagerVillage.new(simulation)
	_add_villager(simulation)
	simulation.state.elapsed_ms += 10 * MINUTE
	_village.step(1, false)
	var newcomer := _village.director.get_actor(simulation.state.villagers[-1].id)
	assert_true(newcomer.is_performing, "placed without walking in")
	assert_equal(_village.contradictions(), PackedStringArray(), "consistency")


func test_removed_villagers_lose_their_actor_and_node() -> void:
	var simulation := new_simulation()
	_village = VillagerVillage.new(simulation)
	var villager := simulation.state.villagers[0]
	var actor := _village.director.get_actor(villager.id)
	simulation.state.villagers.erase(villager)
	_village.step(1, false)
	assert_true(_village.director.get_actor(villager.id) == null, "actor removed")
	assert_true(_village.map.get_villager_node(villager.id) == null, "node removed")
	assert_true(actor.is_queued_for_deletion(), "node is freed")


func test_teardown_frees_every_actor() -> void:
	_village = VillagerVillage.new(new_simulation())
	var actors := _village.actors()
	_village.director.teardown()
	assert_equal(_village.director.get_actor_count(), 0, "no actors")
	for actor in actors:
		assert_true(actor.is_queued_for_deletion(), "node is freed")


func test_changing_profession_changes_clothes_but_keeps_identity() -> void:
	var simulation := new_simulation()
	spawn(simulation, &"farm")
	_village = VillagerVillage.new(simulation)
	var actors := _village.actors()
	var looks := actors.map(func(actor: VillagerActor) -> Vector2: return actor.visual.scale)
	assert_ok(simulation.set_profession_count(&"farmer", 4), "assign")
	_village.step(1, false)
	assert_equal(_village.actors(), actors, "same actors")
	assert_equal(actors.map(func(actor: VillagerActor) -> Vector2: return actor.visual.scale), looks, "same bodies")
	var farmers := 0
	for actor in actors:
		farmers += int(actor.visual.get_outfit() == &"farmer")
	assert_equal(farmers, 4, "farmer outfits")
	_village.run(40.0, false)
	var working := 0
	for actor in actors:
		if actor.profession_id == &"farmer" and actor.visual.animation == &"work":
			assert_equal(actor.visual.get_tool(), &"hoe", "tool")
			working += 1
	assert_true(working >= 2, "farmers reach the farm and work, got %d" % working)
	assert_ok(simulation.set_profession_count(&"farmer", 0), "release")
	_village.step(1, false)
	assert_equal(_village.contradictions(), PackedStringArray(), "consistency")


func test_demolishing_and_upgrading_keep_one_consistent_actor_per_villager() -> void:
	var simulation := new_simulation()
	var farm := spawn(simulation, &"farm")
	var hut := spawn(simulation, &"lumber_hut")
	stock_up(simulation, [&"wood", &"grain", &"firewood", &"cloth", &"plank", &"stone"])
	_village = VillagerVillage.new(simulation)
	assert_ok(simulation.set_profession_count(&"farmer", 3), "farmers")
	assert_ok(simulation.set_profession_count(&"builder", 2), "builders")
	_village.run(20.0)
	assert_ok(simulation.upgrade_building(hut.id), "upgrade")
	_village.run(30.0)
	var builders_working := 0
	for actor in _village.actors():
		builders_working += int(actor.profession_id == &"builder" and actor.visual.animation == &"work")
	assert_true(builders_working > 0, "builders hammer at the site")
	assert_equal(_village.contradictions(), PackedStringArray(), "after upgrade")
	assert_ok(simulation.demolish_building(farm.id), "demolish")
	_village.step(1)
	assert_equal(_village.director.get_actor_count(), simulation.state.villagers.size(), "actors")
	assert_equal(_village.contradictions(), PackedStringArray(), "after demolition")
	assert_equal(_village.illegal_positions(), PackedStringArray(), "positions")


func test_a_building_appearing_on_a_villager_moves_it_to_free_ground() -> void:
	var simulation := new_simulation()
	_village = VillagerVillage.new(simulation)
	var actor := _village.actors()[0]
	var building := BuildingState.new()
	building.id = simulation.state.next_building_id
	simulation.state.next_building_id += 1
	building.definition_id = &"house"
	building.cell = actor.motor.cell()
	building.level = 1
	simulation.state.buildings.append(building)
	_village.step(1, false)
	assert_equal(_village.illegal_positions(), PackedStringArray(), "moved out of the footprint")
	assert_true(actor.relocations > 0, "relocated")
	assert_true((actor.motor.cell() - building.cell).length() < 4.0, "stays close")


func test_lumberjacks_chop_the_target_tree_and_carry_wood() -> void:
	var simulation := new_simulation()
	spawn(simulation, &"lumber_hut")
	_village = VillagerVillage.new(simulation)
	assert_ok(simulation.set_profession_count(&"lumberjack", 2), "assign")
	var chopped := false
	var carried := false
	for second in 240:
		stock_up(simulation, [&"grain", &"firewood"])
		simulation.state.amounts[&"wood"] = 0
		_village.run(1.0)
		for actor in _village.actors():
			if actor.profession_id != &"lumberjack":
				continue
			if actor.visual.animation == &"work" and actor.task.tree_id != -1:
				var tree := _tree(simulation, actor.task.tree_id)
				assert_true(maxi(absi(tree.cell.x - actor.motor.cell().x), absi(tree.cell.y - actor.motor.cell().y)) <= 2, "chops next to the tree")
				chopped = true
			carried = carried or (actor.visual.animation == &"carry" and actor.visual.get_carried() != null)
	assert_true(chopped, "chopped")
	assert_true(carried, "carried wood")


func test_production_sends_a_worker_to_the_warehouse() -> void:
	var simulation := new_simulation()
	var farm := spawn(simulation, &"farm")
	_village = VillagerVillage.new(simulation)
	assert_ok(simulation.set_profession_count(&"farmer", 4), "assign")
	_village.run(20.0, false)
	var warehouse := simulation.state.buildings.filter(func(entry: BuildingState) -> bool: return entry.definition_id == &"warehouse")
	var cargo := CargoState.new()
	cargo.id = 900
	cargo.from_building_id = farm.id
	cargo.to_building_id = warehouse[0].id
	cargo.resource_id = &"grain"
	cargo.amount = 5
	cargo.arrival_ms = 60_000
	simulation.state.cargo.append(cargo)
	simulation.event_raised.emit(SimulationEvent.create(SimulationEvent.Kind.RESOURCE_PRODUCED, 0, {"building_id": farm.id, "resources": {&"grain": 5}, "cargo_ids": [900]}))
	_village.run(1.0, false)
	var haulers := _village.actors().filter(func(actor: VillagerActor) -> bool: return actor.task != null and actor.task.kind == VillagerTask.Kind.HAUL)
	assert_equal(haulers.size(), 1, "one carrier for each load")
	for hauler: VillagerActor in haulers:
		assert_equal(hauler.task.cargo, &"sack", "carries a load")
		assert_equal(hauler.task.visit.building_id, warehouse[0].id, "goes to the storage of the cargo")
	_village.run(30.0, false)
	assert_equal(_village.actors().filter(func(actor: VillagerActor) -> bool: return actor.visual.get_carried() != null).size(), 0, "delivered")


func test_tapping_a_villager_finds_it_and_greeting_makes_it_wave() -> void:
	_village = VillagerVillage.new(new_simulation())
	var idle: VillagerActor = null
	for actor in _village.actors():
		if not actor.is_producing:
			idle = actor
	assert_true(idle != null, "an idle villager exists")
	_village.director.greet(idle.villager_id)
	_village.step(2, false)
	assert_equal(idle.visual.animation, &"wave", "waves")
	assert_true(_village.map.find_villager_at(idle.position + Vector2(0.0, -30.0)) != VillageMap.NOTHING, "can be tapped")


func test_villagers_pose_less_often_when_the_camera_is_far() -> void:
	var director := VillagerDirector.new()
	director.settings = VillagerSettings.new()
	assert_equal(director.pose_interval_for(0.156), director.settings.far_pose_interval, "island view")
	assert_equal(director.pose_interval_for(0.5), VillagerVisual.POSE_INTERVAL, "close view")
	director.free()


func test_appearance_tolerates_more_variants_than_art() -> void:
	var appearance := load(VillagerDirector.DEFAULT_APPEARANCE) as VillagerAppearance
	var look: Dictionary[StringName, int] = {&"skin": 97, &"hair": 41, &"hair_color": 23, &"body": 12}
	assert_true(appearance.hair_styles.has(appearance.hair_style_of(look)), "hair style")
	assert_true(appearance.skin_tones.has(appearance.skin_of(look)), "skin")
	assert_true(appearance.hair_colors.has(appearance.hair_color_of(look)), "hair colour")
	assert_true(appearance.body_scale_of(look) > 0.0, "body")
	for profession in catalog.professions:
		var tool_path := "res://assets/characters/tools/%s.svg" % appearance.tool_art_of(profession.tool_id)
		assert_true(ResourceLoader.exists(tool_path), "tool art for %s" % profession.id)


func _add_villager(simulation: VillageSimulation) -> void:
	var context := SimulationContext.new(catalog, simulation.state)
	PopulationSystem.new(context, ResourceLedger.new(context)).add_villager()


func _tree(simulation: VillageSimulation, tree_id: int) -> TreeState:
	for tree in simulation.state.trees:
		if tree.id == tree_id:
			return tree
	return null
