extends SceneTree

const SCENE := preload("res://src/presentation/village/village_scene.tscn")
const CATALOG := preload("res://data/catalog.tres")
const SHOTS := 4
const FRAMES_BETWEEN := 45
const VIEWS: Array[Array] = [["coast", Vector2i(6, 32), 0.75], ["surf", Vector2i(4, 30), 1.6], ["river", Vector2i(52, 30), 0.75], ["island", Vector2i(32, 32), 0.156]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var output := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(output)
	var session := VillageSession.new()
	session.configure(SessionClock.new(), SaveStore.new(output.path_join("saves"), null, CATALOG), CATALOG, SettingsStore.new(output.path_join("settings.cfg")))
	root.add_child(session)
	var scene := SCENE.instantiate() as VillageScene
	scene.session = session
	root.add_child(scene)
	scene.interface.visible = false
	for view: Array in VIEWS:
		scene.camera.focus_on(view[1])
		scene.camera.zoom = Vector2.ONE * view[2]
		for shot in SHOTS:
			for frame in FRAMES_BETWEEN:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output.path_join("%s_%d.png" % [view[0], shot]))
	quit()
