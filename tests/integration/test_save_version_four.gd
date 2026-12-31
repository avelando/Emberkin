extends SimulationTestCase

const FIXTURE := "res://tests/fixtures/village_v4.save"
const CURRENT := "village.save"

var _sandbox: SaveSandbox


func before_each() -> void:
	_sandbox = SaveSandbox.new()
	_sandbox.write_bytes(CURRENT, FileAccess.get_file_as_bytes(FIXTURE))


func after_each() -> void:
	_sandbox.remove()


func test_a_version_four_save_keeps_its_cargo_and_roads() -> void:
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var village: Dictionary = JSON.parse_string(envelope["village"])
	assert_equal(int(envelope["schema_version"]), 4, "version")
	var result := _sandbox.create_store(null, catalog).load()
	assert_true(result.is_ok(), "loads: %s" % [result.rejections])
	var state := result.state
	assert_false(state.cargo.is_empty(), "goods on the way")
	assert_equal(state.cargo.size(), village["cargo"].size(), "cargo")
	assert_equal(state.roads.size(), village["roads"].size(), "roads")
	assert_true(state.roads.any(func(road: RoadState) -> bool: return road.road_id == &"stone"), "stone road")
	for resource_id: String in village["amounts"]:
		assert_equal(state.amounts[StringName(resource_id)], int(village["amounts"][resource_id]), resource_id)
	assert_equal(state.buildings.size(), village["buildings"].size(), "buildings")
	var simulation := VillageSimulation.restore(catalog, state)
	assert_valid(simulation, "restored village")
	for step in 40:
		simulation.advance(MINUTE / 2)
		assert_valid(simulation, "step %d" % step)
