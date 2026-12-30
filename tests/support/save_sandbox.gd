class_name SaveSandbox
extends RefCounted

const ROOT := "user://test_saves"

var directory: String


func _init() -> void:
	directory = ROOT.path_join(
		"%d_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec(), randi()]
	)


func create_store(migrations: SaveMigrations = null, catalog: GameCatalog = null) -> SaveStore:
	return SaveStore.new(directory, migrations, catalog)


func write(file_name: String, text: String) -> void:
	write_bytes(file_name, text.to_utf8_buffer())


func write_bytes(file_name: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(directory)
	var file := FileAccess.open(directory.path_join(file_name), FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func read(file_name: String) -> String:
	return FileAccess.get_file_as_string(directory.path_join(file_name))


func read_bytes(file_name: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(directory.path_join(file_name))


func has(file_name: String) -> bool:
	return FileAccess.file_exists(directory.path_join(file_name))


func files() -> PackedStringArray:
	if not DirAccess.dir_exists_absolute(directory):
		return []
	return DirAccess.get_files_at(directory)


func remove() -> void:
	if not DirAccess.dir_exists_absolute(directory):
		return
	for file_name in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file_name))
	for child in DirAccess.get_directories_at(directory):
		DirAccess.remove_absolute(directory.path_join(child))
	DirAccess.remove_absolute(directory)
