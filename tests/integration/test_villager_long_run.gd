extends SimulationTestCase

const STEPS_PER_SECOND := 10
const IDLE_WORKER_SECONDS := 15.0
const STUCK_SECONDS := 20.0
const STOCK: Array = [&"grain", &"firewood", &"wood", &"cloth", &"fiber"]

var _village: VillagerVillage
var _travel_until: Dictionary[int, float] = {}
var _travel_task: Dictionary[int, VillagerTask] = {}
var _problems: Dictionary[String, int] = {}
var _standing_workers: Dictionary[int, float] = {}
var _worked: Dictionary[StringName, int] = {}
var _producing_samples := 0
var _working_samples := 0


func after_each() -> void:
	if _village != null:
		_village.free_village()
		_village = null


func test_many_minutes_of_village_life_stay_legal_consistent_and_unstuck() -> void:
	var simulation := new_simulation()
	spawn(simulation, &"farm")
	spawn(simulation, &"lumber_hut")
	spawn(simulation, &"builder_workshop")
	spawn(simulation, &"textile_workshop")
	spawn(simulation, &"house")
	_village = VillagerVillage.new(simulation)
	var script := {
		10: func() -> void: assert_ok(simulation.set_profession_count(&"farmer", 4), "farmers"),
		20: func() -> void: assert_ok(simulation.set_profession_count(&"lumberjack", 2), "lumberjacks"),
		30: func() -> void: assert_ok(simulation.set_profession_count(&"builder", 3), "builders"),
		40: func() -> void: assert_ok(simulation.set_profession_count(&"tailor", 2), "tailors"),
		60: func() -> void: _build(simulation, &"house"),
		200: func() -> void: _build(simulation, &"farm"),
		420: func() -> void: assert_ok(simulation.set_profession_count(&"farmer", 1), "fewer farmers"),
		500: func() -> void: _build(simulation, &"house"),
		620: func() -> void: assert_ok(simulation.set_profession_count(&"farmer", 6), "more farmers"),
	}
	for second in 900:
		if script.has(second):
			script[second].call()
		for resource_id: StringName in STOCK:
			simulation.state.amounts[resource_id] = simulation.get_capacity(resource_id) / 2
		if second % 120 == 60:
			_add_villager(simulation)
		_live_one_second()
		_sample(float(second))
	assert_equal(_problems, {} as Dictionary[String, int], "problems")
	for profession_id: StringName in [&"farmer", &"lumberjack", &"builder", &"tailor", &""]:
		assert_true(_worked.get(profession_id, 0) > 0, "seen working: '%s'" % profession_id)
	assert_true(_working_samples * 2 > _producing_samples, "producing villagers mostly work, %d of %d" % [_working_samples, _producing_samples])
	var relocations := 0
	for actor in _village.actors():
		relocations += actor.relocations
	assert_true(relocations < 10, "villagers rarely need relocating, got %d" % relocations)
	assert_equal(_village.director.get_actor_count(), simulation.state.villagers.size(), "actors")


func test_villagers_cope_with_buildings_placed_all_over_the_village() -> void:
	var simulation := new_simulation()
	_village = VillagerVillage.new(simulation)
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var placed := 0
	for second in 300:
		simulation.state.amounts[&"wood"] = 10_000
		var cell := catalog.map.campfire_cell + Vector2i(random.randi_range(-10, 10), random.randi_range(-10, 10))
		if simulation.check_placement(&"house", cell).is_ok():
			placed += int(simulation.place_building(&"house", cell).is_ok())
		_live_one_second()
		_sample(float(second))
	assert_true(placed >= 10, "houses placed, got %d" % placed)
	assert_equal(_problems, {} as Dictionary[String, int], "problems")


func _live_one_second() -> void:
	for index in STEPS_PER_SECOND:
		_village.step()
		for problem in _village.illegal_positions():
			_problems[problem] = _problems.get(problem, 0) + 1


func _observe_work(actor: VillagerActor) -> void:
	var id := actor.villager_id
	if actor.visual.animation == &"work":
		_worked[actor.profession_id] = _worked.get(actor.profession_id, 0) + 1
	if not actor.is_producing:
		_standing_workers.erase(id)
		return
	_producing_samples += 1
	_working_samples += int(actor.visual.animation == &"work")
	if actor.task != null and actor.task.kind != VillagerTask.Kind.STAND:
		_standing_workers.erase(id)
		return
	_standing_workers[id] = _standing_workers.get(id, 0.0) + 1.0
	if _standing_workers[id] > IDLE_WORKER_SECONDS:
		_problems["villager %d has a producing post and does nothing" % id] = 1


func _sample(now: float) -> void:
	for problem in _village.contradictions():
		_problems[problem] = _problems.get(problem, 0) + 1
	var standing := {}
	for actor in _village.actors():
		var id := actor.villager_id
		_observe_work(actor)
		if actor.is_performing:
			var place: Variant = actor.motor.cell()
			if actor.visit != null:
				place = [actor.visit.building_id, actor.visit.spot]
			if standing.has(place):
				_problems["villagers %d and %d share %s" % [standing[place], id, place]] = 1
			standing[place] = id
		if actor.is_performing or actor.task == null:
			_travel_task.erase(id)
		elif _travel_task.get(id) != actor.task:
			_travel_task[id] = actor.task
			var steps := Vector2(actor.task.goal - actor.motor.cell()).length()
			_travel_until[id] = now + STUCK_SECONDS * 2.0 + steps / _village.director.settings.walk_speed
		elif now > _travel_until[id]:
			_problems["villager %d is stuck travelling to %s" % [id, actor.task.goal]] = 1


func _build(simulation: VillageSimulation, definition_id: StringName) -> void:
	assert_ok(simulation.place_building(definition_id, find_free_cell(simulation, definition_id)), "place %s" % definition_id)


func _add_villager(simulation: VillageSimulation) -> void:
	var context := SimulationContext.new(catalog, simulation.state)
	PopulationSystem.new(context, ResourceLedger.new(context)).add_villager()
