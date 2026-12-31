extends SimulationTestCase

const FIXTURE := "res://tests/fixtures/village_v3.save"
const CURRENT := "village.save"

var _sandbox: SaveSandbox


func before_each() -> void:
	_sandbox = SaveSandbox.new()
	_sandbox.write_bytes(CURRENT, FileAccess.get_file_as_bytes(FIXTURE))


func after_each() -> void:
	_sandbox.remove()


func test_a_version_three_save_loads_with_nothing_moved_or_lost() -> void:
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var village: Dictionary = JSON.parse_string(envelope["village"])
	assert_equal(int(envelope["schema_version"]), 3, "version")
	var result := _sandbox.create_store(null, catalog).load()
	assert_true(result.is_ok(), "loads: %s" % [result.rejections])
	var state := result.state
	for resource_id: String in village["amounts"]:
		assert_equal(state.amounts[StringName(resource_id)], int(village["amounts"][resource_id]), resource_id)
	assert_equal(state.villagers.size(), village["villagers"].size(), "villagers")
	assert_equal(state.buildings.size(), village["buildings"].size(), "buildings")
	for index in state.buildings.size():
		var saved: Dictionary = village["buildings"][index]
		var building := state.buildings[index]
		assert_equal([building.definition_id, building.level, building.cell], [StringName(saved["definition_id"]), int(saved["level"]), Vector2i(int(saved["cell"][0]), int(saved["cell"][1]))], "building %d" % index)
	assert_true(state.buildings.any(func(building: BuildingState) -> bool: return building.construction != null), "building site")
	assert_true(state.trees.any(func(tree: TreeState) -> bool: return tree.tree_kind == &"palm"), "tree kinds")
	var simulation := VillageSimulation.restore(catalog, state)
	assert_valid(simulation, "restored village")
	for step in 40:
		simulation.advance(MINUTE / 2)
		assert_valid(simulation, "step %d" % step)
