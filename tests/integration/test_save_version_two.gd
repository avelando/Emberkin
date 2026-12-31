extends SimulationTestCase

const FIXTURE := "res://tests/fixtures/village_v2.save"
const CURRENT := "village.save"
const PRESERVED := "village.save.v2"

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


func test_the_fixture_is_a_version_two_save_with_work_in_progress() -> void:
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var village := _original()
	assert_equal(int(envelope["schema_version"]), 2, "version")
	assert_true(village["buildings"].any(func(building: Dictionary) -> bool: return building["construction"] != null), "building site")
	assert_true(village["trees"].any(func(tree: Dictionary) -> bool: return int(tree["reserved_by"]) != -1), "tree being felled")
	assert_true(village["buildings"].any(func(building: Dictionary) -> bool: return int(building["evolution_ms"]) > 0), "household progress")
	assert_equal(int(village["amounts"]["firewood"]), 190, "firewood")


func test_nothing_is_lost_on_the_way_to_the_current_version() -> void:
	var village := _original()
	var result := _load()
	assert_true(result.is_ok(), "loads: %s" % [result.rejections])
	var state := result.state
	for resource_id: String in village["amounts"]:
		assert_equal(state.amounts[StringName(resource_id)], int(village["amounts"][resource_id]), resource_id)
	assert_equal(state.villagers.size(), village["villagers"].size(), "villagers")
	for index in state.villagers.size():
		for feature: String in village["villagers"][index]["appearance"]:
			assert_equal(state.villagers[index].appearance[StringName(feature)], int(village["villagers"][index]["appearance"][feature]), "appearance kept")
	assert_equal(state.buildings.size(), village["buildings"].size(), "buildings")
	for index in state.buildings.size():
		var saved: Dictionary = village["buildings"][index]
		var building := state.buildings[index]
		assert_equal([building.definition_id, building.level, building.work_done, building.evolution_ms], [StringName(saved["definition_id"]), int(saved["level"]), int(saved["work_done"]), int(saved["evolution_ms"])], "building %d" % index)
	var simulation := VillageSimulation.restore(catalog, state)
	assert_valid(simulation, "migrated village")
	for step in 40:
		simulation.advance(MINUTE / 2)
		assert_valid(simulation, "step %d" % step)


func test_the_old_save_is_preserved_and_loading_is_deterministic() -> void:
	var store := _sandbox.create_store(null, catalog)
	var state := store.load().state
	assert_equal(dump_state(_load().state), dump_state(state), "same every time")
	assert_true(store.save(state, 1_700_000_100).is_ok(), "saved")
	assert_equal(_sandbox.read_bytes(PRESERVED), FileAccess.get_file_as_bytes(FIXTURE), "untouched copy")
	var envelope: Dictionary = JSON.parse_string(_sandbox.read(CURRENT))
	assert_equal(int(envelope["schema_version"]), SaveMigrations.CURRENT_SCHEMA_VERSION, "new version")
	assert_equal(dump_state(_load().state), dump_state(state), "loads again unchanged")
