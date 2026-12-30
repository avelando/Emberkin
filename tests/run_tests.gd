extends SceneTree

const ROOT := "res://tests"
const SLOW_TEST_MS := 5000


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var filter := _read_option("--filter=")
	var shard := _read_option("--shard=").split("/")
	var executed := 0
	var assertions := 0
	var failed := 0
	var paths := _select_scripts(filter)
	var position := 0
	for path in paths:
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate():
			printerr("FAIL %s could not be loaded" % path)
			failed += 1
			continue
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var is_selected := shard.size() != 2 or position % int(shard[1]) == int(shard[0])
			position += 1
			if not is_selected:
				continue
			var test_case := script.new() as TestCase
			var started_ms := Time.get_ticks_msec()
			await test_case.before_each()
			await test_case.call(method_name)
			await test_case.after_each()
			var elapsed_ms := Time.get_ticks_msec() - started_ms
			if elapsed_ms >= SLOW_TEST_MS:
				print("SLOW %d ms %s::%s" % [elapsed_ms, path.get_file(), method_name])
			executed += 1
			assertions += test_case.assertions
			if test_case.assertions == 0:
				test_case.failures.append("no assertion was executed")
			if test_case.failures.is_empty():
				print("PASS %s::%s" % [path.get_file(), method_name])
			else:
				failed += 1
				for failure in test_case.failures:
					printerr("FAIL %s::%s %s" % [path.get_file(), method_name, failure])
	print("%d tests, %d assertions, %d failed" % [executed, assertions, failed])
	quit(1 if failed > 0 or executed == 0 else 0)


func _read_option(prefix: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.trim_prefix(prefix)
	return ""


func _select_scripts(filter: String) -> PackedStringArray:
	var selected: PackedStringArray = []
	for path in _find_test_scripts(ROOT):
		if filter.is_empty() or path.contains(filter):
			selected.append(path)
	return selected


func _find_test_scripts(directory: String) -> PackedStringArray:
	var paths: PackedStringArray = []
	for file in DirAccess.get_files_at(directory):
		if file.begins_with("test_") and file.ends_with(".gd") and file != "test_case.gd":
			paths.append(directory.path_join(file))
	for child in DirAccess.get_directories_at(directory):
		paths.append_array(_find_test_scripts(directory.path_join(child)))
	paths.sort()
	return paths
