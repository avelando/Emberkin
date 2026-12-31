extends SimulationTestCase

const POPULATION := 120
const FRAME := 1.0 / 60.0
const WARMUP_FRAMES := 600
const MEASURED_FRAMES := 1800
const AVERAGE_LIMIT_MS := 8.0
const VILLAGE_MEMORY_LIMIT := 18350080
const VISUAL_SCENE := preload("res://src/presentation/villagers/villager_visual.tscn")
const APPEARANCE: VillagerAppearance = preload("res://src/presentation/villagers/villager_appearance.tres")
const PROFESSION_OUTFITS: Array[StringName] = [&"farmer", &"lumberjack", &"builder", &"tailor", &"fisher", &"healer", &"entertainer", &"carpenter", &"miner", &"herder", &"optometrist", &"hairdresser", &"stylist"]

var _village: VillagerVillage


func after_each() -> void:
	if _village != null:
		_village.free_village()
		_village = null


func test_the_director_stays_cheap_with_a_full_village() -> void:
	var simulation := new_simulation()
	for index in 6:
		spawn(simulation, &"farm")
	for definition_id: StringName in [&"lumber_hut", &"lumber_hut", &"textile_workshop", &"builder_workshop"]:
		spawn(simulation, definition_id)
	var context := SimulationContext.new(catalog, simulation.state)
	var population := PopulationSystem.new(context, ResourceLedger.new(context))
	while simulation.state.villagers.size() < POPULATION:
		population.add_villager()
	stock_up(simulation, [&"grain", &"firewood"])
	for entry: Array in [[&"farmer", 24], [&"lumberjack", 4], [&"tailor", 2]]:
		assert_ok(simulation.set_profession_count(entry[0], entry[1]), "assign %s" % entry[0])
	var started := Time.get_ticks_usec()
	_village = VillagerVillage.new(simulation)
	var setup_ms := (Time.get_ticks_usec() - started) / 1000.0
	_run_frames(WARMUP_FRAMES)
	var samples := _run_frames(MEASURED_FRAMES)
	samples.sort()
	var total := 0.0
	for sample in samples:
		total += sample
	var average := total / samples.size()
	print("PERF director with %d villagers: average %.3f ms, p99 %.3f ms, worst %.3f ms per frame, setup %.0f ms" % [
		POPULATION, average, samples[samples.size() * 99 / 100], samples[-1], setup_ms,
	])
	print("PERF pose update of %d villagers: %.3f ms per full pass" % [POPULATION, _measure_poses()])
	assert_equal(_village.director.get_actor_count(), POPULATION, "actors")
	assert_true(average < AVERAGE_LIMIT_MS, "average frame cost %.3f ms" % average)
	assert_equal(_village.illegal_positions(), PackedStringArray(), "positions")


func test_texture_memory_of_a_full_random_village() -> void:
	VillagerPartLibrary.clear()
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var visuals: Array[VillagerVisual] = []
	var outfits: Array[StringName] = APPEARANCE.clothes + PROFESSION_OUTFITS
	for index in POPULATION:
		var values: Dictionary[StringName, int] = {}
		for key: StringName in [&"skin", &"hair", &"hair_color", &"eyes", &"eye_color", &"mouth", &"accessory"]:
			values[key] = random.randi() % 1000
		var visual := VISUAL_SCENE.instantiate() as VillagerVisual
		visual.set_look(APPEARANCE.look_of(values))
		visual.set_outfit(outfits[random.randi() % outfits.size()])
		visuals.append(visual)
	var summer := _bytes_after_showing(visuals)
	for visual in visuals:
		visual.set_winter_layer(true)
	var winter := _bytes_after_showing(visuals)
	for visual in visuals:
		visual.free()
	print("PERF texture memory of %d random villagers: %.1f MB in summer, %.1f MB after winter" % [POPULATION, summer / 1048576.0, winter / 1048576.0])
	assert_true(summer > 0 and winter >= summer, "textures were loaded")
	assert_true(winter < VILLAGE_MEMORY_LIMIT, "village textures stay small")


func _bytes_after_showing(visuals: Array[VillagerVisual]) -> int:
	for visual in visuals:
		for facing: VillagerVisual.Facing in [VillagerVisual.Facing.FRONT, VillagerVisual.Facing.BACK]:
			visual.set_facing(facing)
			for mood: StringName in [&"neutral", &"closed", &"happy", &"sleeping"]:
				visual.set_expression(mood)
	return VillagerPartLibrary.cropped_bytes()


func test_cropping_reduces_character_texture_memory() -> void:
	VillagerPartLibrary.clear()
	for path in _part_paths("res://assets/characters"):
		VillagerPartLibrary.fetch(path)
	var before := VillagerPartLibrary.uncropped_bytes()
	var after := VillagerPartLibrary.cropped_bytes()
	print("PERF character textures: %.1f MB uncropped, %.1f MB cropped" % [before / 1048576.0, after / 1048576.0])
	assert_true(before > 0 and after * 2 < before, "cropping saves at least half")
	VillagerPartLibrary.clear()


func test_cropped_parts_keep_their_place_on_the_canvas() -> void:
	var path := "res://assets/characters/front/torso.svg"
	var original := (load(path) as Texture2D).get_image()
	var part := VillagerPartLibrary.fetch(path)
	VillagerPartLibrary.flush()
	var cropped := part.view.get_image()
	var used := original.get_used_rect()
	assert_equal(Rect2i(cropped.get_used_rect().position + Vector2i(part.offset), cropped.get_used_rect().size), used, "opaque area")


func _run_frames(count: int) -> Array[float]:
	var samples: Array[float] = []
	for index in count:
		_village.simulation.advance(16)
		_village.map.sync(_village.simulation.state)
		var started := Time.get_ticks_usec()
		_village.director.update(FRAME)
		samples.append((Time.get_ticks_usec() - started) / 1000.0)
	return samples


func _measure_poses() -> float:
	var actors := _village.actors()
	var started := Time.get_ticks_usec()
	for pass_index in 20:
		for actor in actors:
			actor.visual.set_phase(pass_index * 0.05)
	return (Time.get_ticks_usec() - started) / 20000.0


func _part_paths(directory: String) -> PackedStringArray:
	var paths: PackedStringArray = []
	for file in DirAccess.get_files_at(directory):
		if file.ends_with(".svg.import"):
			paths.append(directory.path_join(file.trim_suffix(".import")))
	for child in DirAccess.get_directories_at(directory):
		paths.append_array(_part_paths(directory.path_join(child)))
	return paths
