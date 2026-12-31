class_name VillagerVillage
extends RefCounted

const STEP := 0.1
const STEP_MS := 100

var catalog: GameCatalog
var simulation: VillageSimulation
var map: VillageMap
var director := VillagerDirector.new()


func _init(village_simulation: VillageSimulation, random_seed: int = 11) -> void:
	simulation = village_simulation
	catalog = simulation.catalog
	map = MapFixtures.create_map(catalog)
	map.sync(simulation.state)
	MapFixtures.scene_root().add_child(director)
	director.setup(simulation, map, random_seed)
	director.set_process(false)


func step(times: int = 1, advance_simulation: bool = true) -> void:
	for index in times:
		if advance_simulation:
			simulation.advance(STEP_MS)
		map.sync(simulation.state)
		director.update(STEP)


func run(seconds: float, advance_simulation: bool = true) -> void:
	step(roundi(seconds / STEP), advance_simulation)


func actors() -> Array[VillagerActor]:
	var result: Array[VillagerActor] = []
	for villager in simulation.state.villagers:
		var actor := director.get_actor(villager.id)
		if actor != null:
			result.append(actor)
	return result


func free_village() -> void:
	director.teardown()
	director.free()
	map.free()


func illegal_positions() -> PackedStringArray:
	var problems: PackedStringArray = []
	var solid: Dictionary[Vector2i, String] = {}
	for cell in catalog.map.water_cells:
		solid[cell] = "water"
	for tree in simulation.state.trees:
		solid[tree.cell] = "tree"
	for building in simulation.state.buildings:
		var footprint := catalog.get_building(building.definition_id).footprint
		for x in footprint.x:
			for y in footprint.y:
				solid[building.cell + Vector2i(x, y)] = str(building.definition_id)
	for actor in actors():
		var cell := actor.motor.cell()
		if actor.visit != null:
			var visited := simulation.state.find_building(actor.visit.building_id)
			var footprint := catalog.get_building(visited.definition_id).footprint
			if not Rect2i(visited.cell, footprint).grow(1).has_point(cell):
				problems.append("villager %d visits %s from %s" % [actor.villager_id, visited.definition_id, cell])
			continue
		if not Rect2i(Vector2i.ZERO, catalog.map.size).has_point(cell):
			problems.append("villager %d is outside the map at %s" % [actor.villager_id, cell])
		elif solid.has(cell):
			problems.append("villager %d stands in %s at %s" % [actor.villager_id, solid[cell], actor.motor.position])
	return problems


func contradictions() -> PackedStringArray:
	var problems: PackedStringArray = []
	for villager in simulation.state.villagers:
		var actor := director.get_actor(villager.id)
		if actor == null:
			problems.append("villager %d has no actor" % villager.id)
			continue
		var producing := is_producing(villager)
		var task := actor.task
		if actor.visual.animation == &"work":
			if not producing:
				problems.append("villager %d works without a producing post" % villager.id)
			elif task == null or task.kind != VillagerTask.Kind.WORK or not actor.is_performing:
				problems.append("villager %d plays work outside a work task" % villager.id)
		elif actor.visual.get_tool() != &"":
			problems.append("villager %d holds a tool while not working" % villager.id)
		if producing and task != null and task.is_leisure() and task.kind != VillagerTask.Kind.STAND:
			problems.append("villager %d has a producing post but spends time on %s" % [villager.id, VillagerTask.Kind.keys()[task.kind]])
		var expected_outfit: StringName = director.appearance.clothes_of(villager.appearance, villager.id)
		if villager.profession_id != &"":
			expected_outfit = catalog.get_profession(villager.profession_id).outfit_id
		if actor.visual.get_outfit() != expected_outfit:
			problems.append("villager %d wears %s instead of %s" % [villager.id, actor.visual.get_outfit(), expected_outfit])
		var winter := villager.has_winter_clothes and simulation.get_season().requires_winter_clothes
		if actor.visual.is_winter_layer_shown() != winter:
			problems.append("villager %d has the wrong winter layer" % villager.id)
	return problems


func is_producing(villager: VillagerState) -> bool:
	var post := simulation.state.find_building(villager.workplace_id)
	if post == null:
		return false
	if villager.profession_id == &"builder":
		return post.construction != null and post.construction.is_active
	return post.active_recipe_id != &"" and post.block_reason == BuildingState.BlockReason.NONE
