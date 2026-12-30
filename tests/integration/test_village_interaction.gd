extends TestCase

var catalog: GameCatalog
var map: VillageMap
var camera: VillageCamera
var interaction: VillageInteraction
var driver: PointerDriver
var state: VillageState
var log_entries: Array[String]


func before_each() -> void:
	catalog = MapFixtures.create_catalog()
	map = MapFixtures.create_map(catalog)
	state = VillageState.new()
	state.buildings = [MapFixtures.building(3, &"farm", Vector2i(5, 5))]
	map.sync(state)
	driver = PointerDriver.new()
	camera = VillageCamera.new()
	camera.gesture.clock = driver.now
	MapFixtures.scene_root().add_child(camera)
	interaction = VillageInteraction.new()
	MapFixtures.scene_root().add_child(interaction)
	interaction.setup(map, camera)
	camera.focus_on(Vector2i(8, 8))
	log_entries = []
	interaction.building_selected.connect(func(id: int) -> void: log_entries.append("building %d" % id))
	interaction.villager_selected.connect(func(id: int) -> void: log_entries.append("villager %d" % id))
	interaction.ground_tapped.connect(func(cell: Vector2i) -> void: log_entries.append("ground %s" % cell))
	interaction.placement_confirmed.connect(
		func(id: StringName, cell: Vector2i) -> void: log_entries.append("confirmed %s %s" % [id, cell])
	)
	interaction.placement_cancelled.connect(func() -> void: log_entries.append("cancelled"))


func after_each() -> void:
	for node: Node in [interaction, camera, map]:
		node.get_parent().remove_child(node)
		node.free()


func _validate(definition_id: StringName, cell: Vector2i) -> CommandResult:
	var footprint := catalog.get_building(definition_id).footprint
	for x in footprint.x:
		for y in footprint.y:
			if map.is_cell_blocked(cell + Vector2i(x, y)):
				return CommandResult.failure(CommandResult.Code.BLOCKED_TERRAIN)
	return CommandResult.success()


func _screen(grid_position: Vector2) -> Vector2:
	return camera.world_to_screen(GridProjection.grid_to_screen(grid_position))


func test_taps_select_buildings_villagers_and_ground() -> void:
	var villager := Node2D.new()
	villager.position = GridProjection.cell_centre(Vector2i(10, 8))
	map.add_villager(7, villager)
	driver.tap(_screen(Vector2(6.5, 6.5)))
	driver.tap(camera.world_to_screen(villager.position + Vector2(0, -30)))
	driver.tap(_screen(Vector2(9.5, 11.5)))
	assert_equal(log_entries, ["building 3", "villager 7", "ground (9, 11)"] as Array[String], "selection")


func test_villager_behind_a_building_does_not_steal_its_tap() -> void:
	var villager := Node2D.new()
	villager.position = GridProjection.cell_centre(Vector2i(4, 4))
	map.add_villager(7, villager)
	driver.tap(camera.world_to_screen(villager.position + Vector2(0, -20)))
	driver.tap(camera.world_to_screen(GridProjection.cell_centre(Vector2i(5, 5))))
	assert_equal(log_entries, ["villager 7", "building 3"] as Array[String], "front object wins")


func test_placement_starts_snapped_and_reports_the_reason() -> void:
	assert_true(interaction.begin_placement(&"house", _validate), "started")
	assert_equal(interaction.get_placement_cell(), Vector2i(8, 8), "centred on the view")
	assert_true(interaction.get_placement_result().is_ok(), "valid")
	assert_false(interaction.begin_placement(&"castle", _validate), "unknown definition")
	driver.tap(_screen(Vector2(6.0, 6.0)))
	assert_equal(interaction.get_placement_result().code, CommandResult.Code.BLOCKED_TERRAIN, "reason")
	assert_false(interaction.get_ghost().invalid_cells.is_empty(), "cells are marked")
	assert_false(interaction.confirm_placement(), "invalid placement is refused")
	assert_true(interaction.is_placing(), "still placing")
	assert_equal(log_entries, [] as Array[String], "no selection while placing")


func test_resource_failures_tint_every_cell() -> void:
	var refuse := func(_id: StringName, _cell: Vector2i) -> CommandResult:
		return CommandResult.failure(CommandResult.Code.INSUFFICIENT_RESOURCES)
	interaction.begin_placement(&"house", refuse)
	assert_equal(interaction.get_ghost().invalid_cells.size(), 4, "whole footprint")


func test_dragging_the_ghost_moves_it_and_not_the_camera() -> void:
	interaction.begin_placement(&"house", _validate)
	var camera_position := camera.position
	var grab := _screen(Vector2(8.5, 8.5))
	driver.touch(0, grab, true)
	driver.drag(0, _screen(Vector2(11.5, 9.5)))
	driver.touch(0, _screen(Vector2(11.5, 9.5)), false)
	assert_equal(interaction.get_placement_cell(), Vector2i(11, 9), "moved by the same number of cells")
	assert_equal(camera.position, camera_position, "camera still")


func test_dragging_elsewhere_moves_the_camera_and_not_the_ghost() -> void:
	interaction.begin_placement(&"house", _validate)
	var camera_position := camera.position
	var start := _screen(Vector2(12.0, 12.0))
	driver.touch(0, start, true)
	driver.drag(0, start + Vector2(90, 0))
	driver.touch(0, start + Vector2(90, 0), false)
	assert_equal(interaction.get_placement_cell(), Vector2i(8, 8), "ghost still")
	assert_equal(camera.position, camera_position - Vector2(90, 0), "camera moved")


func test_confirm_by_tapping_the_ghost_and_cancel() -> void:
	interaction.begin_placement(&"house", _validate)
	var ghost := interaction.get_ghost()
	driver.tap(_screen(Vector2(9.0, 9.0)))
	assert_false(interaction.is_placing(), "confirmed")
	interaction.begin_placement(&"house", _validate)
	interaction.cancel_placement()
	interaction.cancel_placement()
	assert_equal(log_entries, ["confirmed house (8, 8)", "cancelled"] as Array[String], "signals")
	await (Engine.get_main_loop() as SceneTree).process_frame
	assert_false(is_instance_valid(ghost), "ghost freed")
