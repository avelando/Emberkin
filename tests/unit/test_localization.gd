extends SimulationTestCase

const CSV_PATH := "res://localization/strings.csv"
const SOURCE_ROOT := "res://src"
const PREFIXED_KEYS: PackedStringArray = ["problem.corrupt", "problem.version"]


func test_every_row_has_both_languages() -> void:
	var rows := _read_rows()
	assert_true(rows.size() > 100, "rows: %d" % rows.size())
	for key: String in rows:
		var values: PackedStringArray = rows[key]
		assert_true(values.size() == 2 and not values[0].strip_edges().is_empty() and not values[1].strip_edges().is_empty(), key)
		assert_equal(_placeholders(values[0]), _placeholders(values[1]), "%s placeholders" % key)


func test_every_required_key_exists_and_loads() -> void:
	var rows := _read_rows()
	var required := _required_keys()
	required.append_array(_source_keys(rows))
	for key in required:
		assert_true(rows.has(key), "missing %s" % key)
	for locale in SettingsStore.LOCALES:
		TranslationServer.set_locale(locale)
		for key in required:
			if rows.has(key):
				var expected: String = rows[key][SettingsStore.LOCALES.find(locale)]
				assert_equal(UiText.translate(key), expected, "%s %s" % [locale, key])
	TranslationServer.set_locale("en")


func _required_keys() -> PackedStringArray:
	var keys: PackedStringArray = []
	for definitions: Array in [catalog.resources, catalog.professions, catalog.buildings, catalog.recipes, catalog.seasons, catalog.spots]:
		for definition: Resource in definitions:
			keys.append(definition.get(&"name_key"))
	for resource in catalog.resources:
		keys.append(resource.name_key + ".short")
	for code: int in CommandResult.Code.values():
		keys.append(UiText.result_key(CommandResult.failure(code)))
	for reason: String in ["protected_building", "residents_without_shelter", "automatic_evolution", VillageSession.BUSY_REASON]:
		keys.append(UiText.result_key(CommandResult.failure(CommandResult.Code.NOT_ALLOWED, {"reason": reason})))
	keys.append(UiText.result_key(CommandResult.failure(CommandResult.Code.BLOCKED_TERRAIN, {"reason": "camp"})))
	keys.append(UiText.result_key(CommandResult.failure(CommandResult.Code.BLOCKED_TERRAIN, {"reason": "gathering_spot"})))
	for reason: int in BuildingState.BlockReason.values():
		keys.append(UiText.block_reason_key(reason))
	for need: String in ["food", "food.critical", "food.hungry", "firewood", "firewood.critical", "firewood.cold", "winter_clothes", "housing", "builders", "storage", "season", "none"]:
		keys.append("need." + need)
	for stat in PopulationPanel.STATS:
		keys.append("population." + String(stat))
	for stat in ResourcePanel.STATS:
		keys.append("resource.detail." + String(stat))
	for part: String in ["released", "recovered", "lost"]:
		keys.append("confirm." + part)
	for locale in SettingsStore.LOCALES:
		keys.append("settings.language." + locale)
	for prefix in PREFIXED_KEYS:
		keys.append(prefix + ".title")
		keys.append(prefix + ".body")
	return keys


func _source_keys(rows: Dictionary) -> PackedStringArray:
	var namespaces := {}
	for key: String in rows:
		namespaces[key.get_slice(".", 0)] = true
	var expression := RegEx.create_from_string("\"((?:%s)\\.[a-z0-9_.]*[a-z0-9_])\"" % "|".join(namespaces.keys()))
	var keys: PackedStringArray = []
	for path in _find_scripts(SOURCE_ROOT):
		for found in expression.search_all(FileAccess.get_file_as_string(path)):
			var key := found.get_string(1)
			if not PREFIXED_KEYS.has(key) and not keys.has(key):
				keys.append(key)
	return keys


func _find_scripts(directory: String) -> PackedStringArray:
	var paths: PackedStringArray = []
	for file in DirAccess.get_files_at(directory):
		if file.ends_with(".gd"):
			paths.append(directory.path_join(file))
	for child in DirAccess.get_directories_at(directory):
		paths.append_array(_find_scripts(directory.path_join(child)))
	return paths


func _read_rows() -> Dictionary:
	var rows := {}
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() > 1:
			assert_false(rows.has(line[0]), "duplicated %s" % line[0])
			rows[line[0]] = line.slice(1)
	return rows


func _placeholders(text: String) -> PackedStringArray:
	var names: PackedStringArray = []
	for found in RegEx.create_from_string("\\{[a-z_]+\\}").search_all(text):
		names.append(found.get_string())
	names.sort()
	return names
