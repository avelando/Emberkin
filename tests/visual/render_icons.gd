extends SceneTree

const ROOT_DIRECTORY := "res://assets/icons"
const FOLDERS: PackedStringArray = ["", "ui", "professions"]
const SIZES: Array[int] = [96, 32]
const COLUMNS := 10
const CELL := 148
const BACKGROUND := Color("fff3dc")


func _initialize() -> void:
	var output := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if output.is_empty():
		printerr("pass -- --output=<directory>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	var paths: PackedStringArray = []
	for folder in FOLDERS:
		var directory := ROOT_DIRECTORY.path_join(folder) if not folder.is_empty() else ROOT_DIRECTORY
		for file in DirAccess.get_files_at(directory):
			if file.ends_with(".svg"):
				paths.append(directory.path_join(file))
	var sheet := Image.create_empty(COLUMNS * CELL, ceili(paths.size() / float(COLUMNS)) * CELL, false, Image.FORMAT_RGBA8)
	sheet.fill(BACKGROUND)
	for index in paths.size():
		var source := FileAccess.get_file_as_string(paths[index])
		var origin := Vector2i(index % COLUMNS, index / COLUMNS) * CELL
		var offset := 4
		for side in SIZES:
			var image := Image.new()
			image.load_svg_from_string(source, side / 128.0)
			sheet.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), origin + Vector2i(offset, 8))
			offset += side + 8
	sheet.save_png(output.path_join("icons.png"))
	print("icons: %d" % paths.size())
	quit()
