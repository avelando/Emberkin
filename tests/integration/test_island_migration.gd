extends SimulationTestCase

const FIXTURE := "res://tests/fixtures/village_v2.save"


func test_the_old_village_keeps_its_shape_around_the_campfire() -> void:
	var before := _load_payload()
	var moved := before.duplicate(true)
	assert_true(IslandMigration.new(catalog).apply(moved), "migrated")
	var offset := catalog.map.legacy_offset
	var unchanged := 0
	for index in before["buildings"].size():
		var old: Array = before["buildings"][index]["cell"]
		var new: Array = moved["buildings"][index]["cell"]
		unchanged += int(Vector2i(int(new[0]), int(new[1])) == Vector2i(int(old[0]), int(old[1])) + offset)
	assert_equal(moved["buildings"].size(), before["buildings"].size(), "no building lost")
	assert_true(unchanged >= 2, "buildings that fit keep their place")
	assert_equal(moved["buildings"][0]["cell"], [catalog.map.campfire_cell.x, catalog.map.campfire_cell.y], "campfire")
	assert_equal(moved["villagers"], before["villagers"], "villagers and their looks are untouched")
	assert_equal(moved["trees"].size(), catalog.map.tree_cells.size(), "island woods")
	var reserved_before: Array = before["trees"].filter(func(tree: Dictionary) -> bool: return int(tree["reserved_by"]) != -1)
	var reserved_after: Array = moved["trees"].filter(func(tree: Dictionary) -> bool: return int(tree["reserved_by"]) != -1)
	assert_equal(reserved_after.size(), reserved_before.size(), "reservations carried over")
	assert_equal(_spot_amounts(moved), _spot_amounts(before), "gathering spots keep what they held")


func test_a_broken_village_is_refused() -> void:
	assert_false(IslandMigration.new(catalog).apply({"buildings": []}), "refused")


func _load_payload() -> Dictionary:
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var payload: Variant = envelope["village"]
	return JSON.parse_string(payload) if payload is String else payload


func _spot_amounts(village: Dictionary) -> Array:
	var amounts: Array = village["spots"].map(func(spot: Dictionary) -> String: return "%s %d" % [spot["kind"], int(spot["amount"])])
	amounts.sort()
	return amounts
