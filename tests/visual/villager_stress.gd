extends SceneTree

const VISUAL_SCENE := preload("res://src/presentation/villagers/villager_visual.tscn")
const DATA := preload("res://src/presentation/villagers/villager_appearance.tres")
const POPULATION := 120
const COLUMNS := 15
const CELL := Vector2(82.0, 88.0)
const VILLAGER_SCALE := 0.7
const ZOOMS: Array[float] = [1.0, 0.5, 0.156]
const ANIMATIONS: Array[StringName] = [&"idle", &"walk", &"work", &"sit", &"carry"]
const OUTFITS: Array[StringName] = [&"farmer", &"lumberjack", &"builder", &"tailor", &"fisher", &"healer", &"entertainer", &"carpenter", &"miner"]
const TOOLS: Array[StringName] = [&"hoe", &"axe", &"hammer", &"scissors", &"rod", &"herbs", &"lute", &"saw", &"pickaxe"]
const LOADS: Array[StringName] = [&"crate", &"sack", &"basket", &"log", &"fish", &"planks", &"stone"]
const TIMED_FRAMES := 120
const POSE_PASSES := 60


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var output := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if not output.is_empty():
		DirAccess.make_dir_recursive_absolute(output)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#a8d58a")
	backdrop.size = Vector2(4000, 4000)
	root.add_child(backdrop)
	var crowd := Node2D.new()
	root.add_child(crowd)
	var visuals := _build(crowd)
	for winter in [false, true]:
		for visual in visuals:
			visual.set_winter_layer(winter)
		var season := "winter" if winter else "summer"
		for zoom: float in ZOOMS:
			crowd.scale = Vector2.ONE * zoom
			for frame in 6:
				await process_frame
			var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME) - 1
			var started := Time.get_ticks_usec()
			for frame in TIMED_FRAMES:
				await process_frame
			var frame_ms := (Time.get_ticks_usec() - started) / 1000.0 / TIMED_FRAMES
			print("STRESS %s zoom %.3f: %d draw calls, %.2f per villager, %.2f ms per frame" % [season, zoom, draws, float(draws) / POPULATION, frame_ms])
			if not output.is_empty():
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(output.path_join("stress_%s_%d.png" % [season, roundi(zoom * 1000.0)]))
	var best := INF
	for attempt in 5:
		var started := Time.get_ticks_usec()
		for step in POSE_PASSES:
			for index in visuals.size():
				visuals[index].set_phase(step / 30.0 + index * 0.37)
		best = minf(best, (Time.get_ticks_usec() - started) / 1000.0 / POSE_PASSES)
	print("STRESS pose pass of %d: %.2f ms" % [POPULATION, best])
	print("STRESS texture memory %.1f MB" % (VillagerPartLibrary.cropped_bytes() / 1048576.0))
	quit()


func _build(crowd: Node2D) -> Array[VillagerVisual]:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var outfits: Array[StringName] = DATA.clothes + OUTFITS
	var visuals: Array[VillagerVisual] = []
	for index in POPULATION:
		var values: Dictionary[StringName, int] = {}
		for key: StringName in [&"skin", &"hair", &"hair_color", &"eyes", &"eye_color", &"mouth", &"accessory"]:
			values[key] = random.randi() % 1000
		var visual := VISUAL_SCENE.instantiate() as VillagerVisual
		crowd.add_child(visual)
		visual.set_look(DATA.look_of(values))
		var outfit := random.randi() % outfits.size()
		visual.set_outfit(outfits[outfit])
		var animation := ANIMATIONS[index % ANIMATIONS.size()]
		if animation == &"work":
			visual.set_tool(TOOLS[index % TOOLS.size()])
		if animation == &"carry":
			visual.set_load(LOADS[index % LOADS.size()])
		if index % 6 == 0:
			visual.set_facing(VillagerVisual.Facing.BACK)
		visual.scale = Vector2.ONE * VILLAGER_SCALE
		visual.position = Vector2(50.0 + (index % COLUMNS) * CELL.x, 80.0 + (index / COLUMNS) * CELL.y)
		visual.pose(animation, index * 0.37)
		visuals.append(visual)
	return visuals
