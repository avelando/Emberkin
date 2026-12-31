extends TestCase

const TEXT_KEYS: Array[String] = [
	"given_name", "profession_id", "definition_id", "selected_recipe_id", "active_recipe_id", "tree_kind",
]


func _through_json(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data, "", false))


func _encoded() -> Dictionary:
	return _through_json(VillageStateCodec.encode(RichVillage.create()))


func _assert_rejected(data: Variant, message: String) -> void:
	var result := VillageStateCodec.decode(data)
	assert_false(result.is_ok(), message)
	assert_true(result.state == null and not result.errors.is_empty(), message + " reports errors")


func _script_fields(entity: RefCounted) -> PackedStringArray:
	var names: PackedStringArray = []
	for property: Dictionary in entity.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names.append(property["name"])
	names.sort()
	return names


func test_field_tables_cover_every_state_property() -> void:
	for entity: StringName in VillageStateSchema.FIELDS:
		var declared: PackedStringArray = []
		for field: StringName in VillageStateSchema.FIELDS[entity]:
			declared.append(field)
		declared.sort()
		var actual := _script_fields(VillageStateSchema.create_entity(entity))
		assert_equal(declared, actual, "%s field table" % entity)


func test_every_state_script_has_a_field_table() -> void:
	for file in DirAccess.get_files_at("res://src/simulation/state"):
		if not file.ends_with(".gd"):
			continue
		var script := load("res://src/simulation/state".path_join(file)) as GDScript
		assert_true(
			VillageStateSchema.FIELDS.has(script.get_global_name()), "%s has a field table" % file
		)


func test_rich_state_changes_every_default() -> void:
	var rich := RichVillage.create()
	var defaults := VillageState.new()
	for field: StringName in VillageStateSchema.FIELDS[VillageStateSchema.VILLAGE]:
		assert_true(str(rich.get(field)) != str(defaults.get(field)), "%s is exercised" % field)


func test_round_trip_preserves_every_field() -> void:
	var original := RichVillage.create()
	var result := VillageStateCodec.decode(_encoded())
	assert_true(result.is_ok(), "decodes: %s" % result.errors)
	var restored := result.state
	assert_equal(restored.random_seed, original.random_seed, "minimum 64-bit seed")
	assert_equal(restored.random_state, original.random_state, "maximum 64-bit state")
	assert_equal(restored.elapsed_ms, original.elapsed_ms, "elapsed time")
	assert_equal(restored.amounts, original.amounts, "amounts")
	assert_equal(restored.amounts.keys(), original.amounts.keys(), "amount order")
	assert_equal(typeof(restored.amounts.keys()[0]), TYPE_STRING_NAME, "keys are string names")
	assert_equal(typeof(restored.amounts.values()[0]), TYPE_INT, "values are integers")
	assert_equal(restored.villagers[0].given_name, original.villagers[0].given_name, "unicode name")
	assert_equal(restored.villagers[0].appearance, original.villagers[0].appearance, "appearance")
	assert_equal(restored.buildings[0].cell, Vector2i(4, 7), "cell")
	assert_equal(restored.buildings[0].block_reason, BuildingState.BlockReason.OUT_OF_SEASON, "reason")
	assert_true(restored.buildings[0].construction == null, "no construction stays null")
	assert_equal(restored.buildings[1].construction.cost, original.buildings[1].construction.cost, "cost")
	assert_equal(restored.trees[0].reserved_by, 2, "tree reservation")
	assert_equal(RichVillage.fingerprint(restored), RichVillage.fingerprint(original), "whole state")


func test_wide_integers_survive_json() -> void:
	for value: int in [0, -1, 9007199254740993, -9223372036854775807, 1234567890123456789]:
		var state := RichVillage.create()
		state.random_state = value
		var result := VillageStateCodec.decode(_through_json(VillageStateCodec.encode(state)))
		assert_true(result.is_ok() and result.state.random_state == value, "value %d" % value)


func test_one_hundred_cycles_are_stable() -> void:
	var expected := RichVillage.fingerprint(RichVillage.create())
	var text := expected
	for cycle in 100:
		var result := VillageStateCodec.decode(JSON.parse_string(text))
		if not result.is_ok():
			break
		text = RichVillage.fingerprint(result.state)
	assert_equal(text, expected, "encoding after 100 cycles")


func test_non_objects_are_rejected() -> void:
	for data: Variant in [null, 7, "village", [], [1, 2], true, {}]:
		_assert_rejected(data, "input %s" % str(data))


func test_missing_and_unknown_fields_are_rejected() -> void:
	for field: StringName in VillageStateSchema.FIELDS[VillageStateSchema.VILLAGE]:
		var data := _encoded()
		data.erase(String(field))
		_assert_rejected(data, "missing %s" % field)
	var extra := _encoded()
	extra["surprise"] = 1
	_assert_rejected(extra, "unknown field")


func test_wrong_types_are_rejected_everywhere() -> void:
	var bad_values: Array = [null, {"a": "b"}, [[]], "x", 1.5, -7.0, 1e300]
	var paths: Array = [["villagers", 0], ["buildings", 1], ["buildings", 1, "construction"], ["trees", 0], []]
	for path: Array in paths:
		var keys: Array = _node_at(_encoded(), path).keys()
		for key: String in keys:
			for bad: Variant in bad_values:
				var data := _encoded()
				_node_at(data, path)[key] = bad
				var result := VillageStateCodec.decode(data)
				var is_allowed_text := bad is String and key in TEXT_KEYS
				var is_allowed_absence := typeof(bad) == TYPE_NIL and key == "construction"
				if not is_allowed_text and not is_allowed_absence:
					assert_false(result.is_ok(), "%s.%s = %s" % [path, key, str(bad)])


func _node_at(data: Dictionary, path: Array) -> Dictionary:
	var node: Variant = data
	for step: Variant in path:
		node = node[step]
	return node


func test_out_of_range_values_are_rejected() -> void:
	var cases := {
		"hunger_permille": 1001,
		"cold_permille": -1,
		"year": 0,
		"elapsed_ms": -5,
		"random_seed": "9223372036854775808",
		"random_state": "-9223372036854775809",
		"amounts": {"wood": -1},
	}
	for field: String in cases:
		var data := _encoded()
		data[field] = cases[field]
		_assert_rejected(data, field)
	var reason := _encoded()
	reason["buildings"][0]["block_reason"] = 8
	_assert_rejected(reason, "block reason")


func test_duplicate_ids_are_rejected() -> void:
	for list: String in ["villagers", "buildings", "trees"]:
		var data := _encoded()
		data[list].append(data[list][0].duplicate(true))
		_assert_rejected(data, "duplicate in %s" % list)
	var sequence := _encoded()
	sequence["buildings"][0]["construction"] = sequence["buildings"][1]["construction"].duplicate(true)
	_assert_rejected(sequence, "duplicate construction sequence")


func test_dangling_references_are_rejected() -> void:
	var edits: Array = [
		["villagers", 0, "workplace_id", 8],
		["villagers", 0, "home_id", 8],
		["buildings", 0, "target_tree_id", 5],
		["trees", 0, "reserved_by", 8],
	]
	for edit: Array in edits:
		var data := _encoded()
		data[edit[0]][edit[1]][edit[2]] = edit[3]
		_assert_rejected(data, "%s %s" % [edit[0], edit[2]])


func test_stale_counters_and_over_reservation_are_rejected() -> void:
	for field: String in ["next_villager_id", "next_building_id", "next_construction_sequence"]:
		var data := _encoded()
		data[field] = 2
		_assert_rejected(data, field)
	var reserved := _encoded()
	reserved["reserved"]["wood"] = 41
	_assert_rejected(reserved, "reserved above amount")


func test_catalog_accepts_known_content() -> void:
	var result := VillageStateCodec.decode(_encoded(), RichVillage.create_catalog())
	assert_true(result.is_ok(), "known content: %s" % result.errors)


func test_catalog_rejects_unknown_content() -> void:
	var edits: Array = [
		["villagers", 0, "profession_id", "wizard"],
		["buildings", 0, "definition_id", "castle"],
		["buildings", 0, "selected_recipe_id", "alchemy"],
		["buildings", 0, "level", 2],
		["buildings", 0, "cell", [28, 0]],
		["trees", 0, "cell", [-1, 0]],
	]
	for edit: Array in edits:
		var data := _encoded()
		data[edit[0]][edit[1]][edit[2]] = edit[3]
		var result := VillageStateCodec.decode(data, RichVillage.create_catalog())
		assert_false(result.is_ok(), "%s %s" % [edit[0], edit[2]])
	var resource := _encoded()
	resource["amounts"]["gold"] = 1
	assert_false(VillageStateCodec.decode(resource, RichVillage.create_catalog()).is_ok(), "resource")
	var season := _encoded()
	season["season_index"] = 4
	assert_false(VillageStateCodec.decode(season, RichVillage.create_catalog()).is_ok(), "season")
