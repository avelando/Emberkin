extends SimulationTestCase

const STEPS := 700
const BUILDINGS: Array[StringName] = [&"campfire", &"warehouse", &"house", &"farm", &"lumber_hut", &"builder_workshop", &"textile_workshop", &"orchard", &"fishing_house", &"healer_hut", &"bandstand", &"stockyard", &"sawmill", &"mine"]

var _random := RandomNumberGenerator.new()
var _successes := {}


func test_random_commands_never_break_invariants_seed_one() -> void:
	_fuzz(101)


func test_random_commands_never_break_invariants_seed_two() -> void:
	_fuzz(202)


func test_random_commands_never_break_invariants_seed_three() -> void:
	_fuzz(303)


func _fuzz(fuzz_seed: int) -> void:
	_random.seed = fuzz_seed
	var simulation := new_simulation(fuzz_seed)
	for index in 3:
		spawn(simulation, &"house")
	for step in STEPS:
		var action := _random.randi_range(0, 14)
		var result := _act(simulation, action)
		if result != null and result.is_ok():
			_successes[action] = true
		for building in simulation.state.buildings:
			var report := simulation.get_household_report(building.id)
			if not report.is_empty() and (report["residents"] > report["capacity"] or report["progress"] > 1.0):
				assert_true(false, "seed %d step %d household %d: %s" % [fuzz_seed, step, building.id, report])
		var violations := simulation.find_invariant_violations()
		if not violations.is_empty():
			assert_equal(violations, PackedStringArray(), "seed %d step %d action %d" % [fuzz_seed, step, action])
			return
	assert_valid(simulation, "final state")
	assert_equal(_successes.size(), 11, "every command succeeded at least once: %s" % [_successes.keys()])


func _act(simulation: VillageSimulation, action: int) -> CommandResult:
	match action:
		0:
			var cell := Vector2i(_random.randi_range(20, 42), _random.randi_range(20, 42))
			return simulation.place_building(_pick(BUILDINGS), cell)
		1:
			return simulation.upgrade_building(_pick_building(simulation))
		2:
			if _random.randi_range(0, 2) == 0:
				return simulation.cancel_construction(_pick_site(simulation))
		3:
			return simulation.demolish_building(_pick_building(simulation))
		4:
			return simulation.set_building_enabled(_pick_building(simulation), _random.randi_range(0, 3) > 0)
		5:
			var recipes := catalog.recipes.map(func(recipe: RecipeDefinition) -> StringName: return recipe.id)
			recipes.append(&"")
			return simulation.select_recipe(_pick_building(simulation), _pick(recipes))
		6:
			var profession: ProfessionDefinition = _pick(catalog.professions)
			return simulation.set_profession_count(profession.id, _random.randi_range(0, 9))
		7:
			var resource: ResourceDefinition = _pick(catalog.resources)
			return simulation.set_protected_stock(resource.id, _random.randi_range(0, 30))
		8:
			stock_up(simulation, [&"wood", &"cloth", &"grain", &"fish", &"fruit", &"plank", &"stone", &"iron"])
		9:
			var drained: StringName = _pick([&"grain", &"fish", &"fruit", &"firewood", &"wood", &"plank", &"stone", &"iron"])
			set_amount(simulation, drained, simulation.state.reserved[drained])
		10:
			return simulation.collect_spot(_random.randi_range(1, simulation.state.spots.size()))
		13:
			var road: RoadDefinition = _pick(catalog.roads)
			return simulation.place_road(_line(), road.id)
		14:
			return simulation.remove_road(_line())
		_:
			simulation.advance(_random.randi_range(1, 400_000))
	return null


func _line() -> Array[Vector2i]:
	var cell := Vector2i(_random.randi_range(24, 34), _random.randi_range(24, 38))
	var step := Vector2i.RIGHT if _random.randi_range(0, 1) == 0 else Vector2i.DOWN
	var cells: Array[Vector2i] = []
	for index in _random.randi_range(1, 6):
		cells.append(cell + step * index)
	return cells


func _pick(options: Array) -> Variant:
	return options[_random.randi_range(0, options.size() - 1)]


func _pick_site(simulation: VillageSimulation) -> int:
	var sites := simulation.state.buildings.filter(func(building: BuildingState) -> bool: return building.is_under_construction())
	return (_pick(sites) as BuildingState).id if not sites.is_empty() else _pick_building(simulation)


func _pick_building(simulation: VillageSimulation) -> int:
	return (_pick(simulation.state.buildings) as BuildingState).id
