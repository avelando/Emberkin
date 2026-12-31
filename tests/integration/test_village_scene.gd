extends SessionTestCase

const SCENE := preload("res://src/presentation/village/village_scene.tscn")

var _scene: VillageScene


func after_each() -> void:
	if _scene != null:
		_scene.free()
		_scene = null
	super()


func _open(session: VillageSession) -> void:
	_scene = SCENE.instantiate()
	_scene.session = session
	(Engine.get_main_loop() as SceneTree).root.add_child(_scene)


func test_new_village_is_shown() -> void:
	_open(new_session())
	var state := _scene.session.simulation.state
	assert_equal(_scene.session.status, VillageSession.Status.RUNNING, "session is started by the scene")
	assert_equal(_scene.director.get_actor_count(), 15, "every villager is on the map")
	for building in state.buildings:
		assert_true(_scene.map.get_building_view(building.id).is_layered(), "%s has art" % building.definition_id)
	for tree in state.trees:
		assert_true(_scene.map.get_tree_view(tree.id).uses_layers(), "tree %d has art" % tree.id)


func test_building_is_placed_from_the_interface() -> void:
	_open(new_session())
	var simulation := _scene.session.simulation
	_scene.interface.begin_placement(&"house")
	assert_true(_scene.interaction.is_placing(), "ghost follows the request")
	assert_true(_scene.interface.placement_bar.confirm_button.disabled, "occupied centre cannot be confirmed")
	_scene.interface.placement_bar.confirm_button.pressed.emit()
	assert_equal(simulation.state.buildings.size(), 3, "invalid place is refused")
	_scene.interaction._move_ghost(find_free_cell(simulation, &"house"))
	assert_false(_scene.interface.placement_bar.confirm_button.disabled, "free place can be confirmed")
	_scene.interface.placement_bar.confirm_button.pressed.emit()
	assert_equal(simulation.state.buildings.size(), 4, "site is created once")
	assert_true(_scene.map.get_building_view(simulation.state.buildings[-1].id) != null, "site is visible at once")
	assert_false(_scene.interaction.is_placing() or _scene.interface.is_placing(), "both sides leave placement")


func test_cancelling_works_from_both_sides() -> void:
	_open(new_session())
	_scene.interface.begin_placement(&"farm")
	_scene.interface.cancel_placement()
	assert_false(_scene.interaction.is_placing(), "interface cancels the ghost")
	_scene.interface.begin_placement(&"farm")
	_scene.interaction.cancel_placement()
	assert_false(_scene.interface.is_placing(), "map cancels the bar")


func test_every_catalog_icon_and_building_has_art() -> void:
	for resource in catalog.resources:
		assert_true(resource.icon != null, "%s has an icon" % resource.id)
	for building in catalog.buildings:
		for number in range(1, building.levels.size() + 1):
			var art := BuildingArt.layers_of(building.get_level(number), building.id, number, building.footprint, "")
			assert_true(art != null, "%s level %d has art" % [building.id, number])


func test_time_played_with_a_late_clock_is_not_paid_again() -> void:
	start_session()
	clock.sleep(-2000)
	var late := start_session()
	pass_time(late, 600_000)
	late.save_now()
	assert_equal(late.simulation.state.elapsed_ms, 600_000, "played time counts once")
	clock.sleep(2000)
	var restored := start_session()
	run_catch_up(restored)
	assert_equal(restored.simulation.state.elapsed_ms, 600_000, "restoring the clock pays nothing for played time")
	clock.sleep(60)
	var later := start_session()
	run_catch_up(later)
	assert_equal(later.simulation.state.elapsed_ms, 660_000, "real absence still counts")


func test_tapping_a_spot_collects_its_material() -> void:
	_open(new_session())
	var simulation := _scene.session.simulation
	var spot: Dictionary = simulation.get_gathering_spots()[0]
	var stock := simulation.get_amount(spot["resource_id"])
	var expected := mini(spot["amount"], simulation.get_capacity(spot["resource_id"]) - stock)
	assert_true(expected > 0, "the spot starts with something to collect")
	_scene.interaction.ground_tapped.emit(spot["cell"])
	assert_equal(simulation.get_amount(spot["resource_id"]), stock + expected, "the tap moves the material to storage")
	_scene.interaction.ground_tapped.emit(spot["cell"])
	assert_equal(simulation.get_amount(spot["resource_id"]), stock + expected, "an empty spot gives nothing")
