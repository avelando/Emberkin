extends SimulationTestCase

const FIXTURE := "res://tests/fixtures/village_v1.save"
const CURRENT := "village.save"
const PRESERVED := "village.save.v1"

var _sandbox: SaveSandbox


func before_each() -> void:
	_sandbox = SaveSandbox.new()
	_sandbox.write_bytes(CURRENT, FileAccess.get_file_as_bytes(FIXTURE))


func after_each() -> void:
	_sandbox.remove()


func _original() -> Dictionary:
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	return JSON.parse_string(envelope["village"])


func _load() -> LoadResult:
	return _sandbox.create_store(null, catalog).load()


func test_the_fixture_is_a_version_one_save_with_work_in_progress() -> void:
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var village := _original()
	assert_equal(int(envelope["schema_version"]), 1, "version")
	assert_true(village["amounts"]["food"] > 0, "stored food")
	assert_true(village["protected_stock"]["food"] > 0, "protected food")
	assert_true(village["buildings"].any(func(building: Dictionary) -> bool: return building["active_recipe_id"] == "grow_grain"), "growing")


func test_food_becomes_grain_and_nothing_is_lost() -> void:
	var village := _original()
	var result := _load()
	assert_true(result.is_ok(), "loads: %s" % [result.rejections])
	var state := result.state
	assert_equal(state.amounts[&"grain"], int(village["amounts"]["food"]), "stock")
	assert_equal(state.protected_stock[&"grain"], int(village["protected_stock"]["food"]), "protection")
	assert_equal(state.reserved[&"grain"], int(village["reserved"]["food"]), "reservation")
	assert_false(state.amounts.has(&"food"), "old resource gone")
	assert_equal([state.amounts[&"fish"], state.amounts[&"fruit"]], [0, 0], "new foods")
	assert_equal(state.villagers.size(), village["villagers"].size(), "villagers")
	assert_equal(state.buildings.size(), village["buildings"].size(), "buildings")
	for index in state.buildings.size():
		var building := state.buildings[index]
		assert_equal(building.level, int(village["buildings"][index]["level"]), "level kept")
		assert_equal(String(building.active_recipe_id), village["buildings"][index]["active_recipe_id"], "job kept")
		assert_equal(building.work_done, int(village["buildings"][index]["work_done"]), "work kept")
		assert_equal(building.evolution_ms, 0, "no progress yet")
	assert_valid(VillageSimulation.restore(catalog, state), "migrated village")


func test_new_appearance_keys_are_deterministic_and_old_ones_kept() -> void:
	var village := _original()
	var first := _load().state
	var second := _load().state
	var variants := catalog.balance.appearance_variants
	var distinct := {}
	for index in first.villagers.size():
		var appearance := first.villagers[index].appearance
		assert_equal(appearance, second.villagers[index].appearance, "same every time")
		for feature: String in village["villagers"][index]["appearance"]:
			assert_equal(appearance[StringName(feature)], int(village["villagers"][index]["appearance"][feature]), "kept")
		assert_equal(appearance.size(), variants.size(), "complete")
		for feature in variants:
			assert_true(appearance[feature] >= 0 and appearance[feature] < variants[feature], "in range")
		distinct[[appearance[&"eyes"], appearance[&"clothes"], appearance[&"accessory"]]] = true
	assert_true(distinct.size() > 5, "varied: %d" % distinct.size())


func test_the_old_save_is_preserved_through_later_saves() -> void:
	var store := _sandbox.create_store(null, catalog)
	var state := store.load().state
	assert_equal(_sandbox.files(), PackedStringArray([CURRENT]), "loading writes nothing")
	for attempt in 4:
		assert_true(store.save(state, 1_700_000_100 + attempt).is_ok(), "saved")
	assert_equal(_sandbox.read_bytes(PRESERVED), FileAccess.get_file_as_bytes(FIXTURE), "untouched copy")
	var envelope: Dictionary = JSON.parse_string(_sandbox.read(CURRENT))
	assert_equal(int(envelope["schema_version"]), SaveMigrations.CURRENT_SCHEMA_VERSION, "new version")
	assert_true(_load().is_ok(), "loads again")


func test_a_migrated_village_keeps_running_and_finishes_the_old_house_upgrade() -> void:
	var simulation := VillageSimulation.restore(catalog, _load().state)
	var whole := VillageSimulation.restore(catalog, _load().state)
	var upgrading := simulation.state.buildings.filter(func(building: BuildingState) -> bool: return building.definition_id == &"house" and building.is_under_construction())
	assert_equal(upgrading.size(), 1, "house upgrade paid before the change")
	for step in 60:
		simulation.advance(MINUTE / 2)
		assert_valid(simulation, "step %d" % step)
	whole.advance(30 * MINUTE)
	assert_equal(dump_state(simulation.state), dump_state(whole.state), "deterministic")
	assert_true((upgrading[0] as BuildingState).level >= 2, "finished")


func test_malformed_old_saves_are_set_aside_not_destroyed() -> void:
	var broken := SaveEnvelope.compose({"amounts": []}, 1, 1, 1)
	_sandbox.write(CURRENT, broken)
	var result := _load()
	assert_equal(result.status, LoadResult.Status.NO_VALID_SAVE, "refused")
	assert_equal(_sandbox.read(CURRENT + ".corrupt"), broken, "kept")
