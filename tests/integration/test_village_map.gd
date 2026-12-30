extends TestCase

var catalog: GameCatalog
var map: VillageMap
var state: VillageState


func before_each() -> void:
	catalog = MapFixtures.create_catalog()
	map = MapFixtures.create_map(catalog)
	state = VillageState.new()
	state.buildings = [MapFixtures.building(1, &"farm", Vector2i(5, 5))]
	state.trees = [MapFixtures.tree(1, Vector2i(12, 2), 10)]


func after_each() -> void:
	map.get_parent().remove_child(map)
	map.free()


func _entities() -> Node2D:
	return map.get_node("Entities")


func test_views_are_created_reused_and_updated_in_place() -> void:
	map.sync(state)
	var farm := map.get_building_view(1)
	var tree := map.get_tree_view(1)
	assert_equal(_entities().get_child_count(), 2, "one view each")
	assert_equal(farm.position, DepthOrder.sort_position(Vector2i(5, 5), Vector2i(3, 3)), "placed")
	assert_equal(tree.growth, TreeView.Growth.STUMP, "stump right after felling")
	state.trees[0].growth_done = 30
	map.sync(state)
	assert_equal(tree.growth, TreeView.Growth.SAPLING, "sapling")
	state.trees[0].growth_done = 60
	state.buildings[0].construction = MapFixtures.construction(2, 2)
	map.sync(state)
	assert_equal(map.get_building_view(1), farm, "same building node")
	assert_equal(map.get_tree_view(1), tree, "same tree node")
	assert_equal(tree.growth, TreeView.Growth.YOUNG, "young")
	assert_equal(farm.construction_stage, 2, "stage follows the state")
	state.trees[0].growth_done = 100
	state.buildings[0].construction = null
	state.buildings[0].level = 2
	map.sync(state)
	assert_equal(tree.growth, TreeView.Growth.MATURE, "mature")
	assert_equal(farm.level, 2, "level follows the state")
	assert_equal(farm.construction_stage, BuildingView.NO_CONSTRUCTION, "finished")


func test_textures_follow_level_and_growth() -> void:
	var first := MapFixtures.texture(8, 8)
	var second := MapFixtures.texture(8, 8)
	catalog.get_building(&"farm").levels[0].texture = first
	catalog.get_building(&"farm").levels[1].texture = second
	map.mature_tree_texture = first
	map.sapling_texture = second
	map.sync(state)
	assert_equal(map.get_building_view(1).texture, first, "level one art")
	assert_equal(map.get_tree_view(1).texture, second, "sapling art")
	state.buildings[0].level = 2
	state.trees[0].growth_done = 100
	map.sync(state)
	assert_equal(map.get_building_view(1).texture, second, "level two art")
	assert_equal(map.get_tree_view(1).texture, first, "mature art")


func test_removed_entries_are_freed_and_churn_does_not_leak() -> void:
	map.sync(state)
	await (Engine.get_main_loop() as SceneTree).process_frame
	var node_count := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var removed := map.get_building_view(1)
	for cycle in 50:
		state.buildings = [MapFixtures.building(cycle + 2, &"house", Vector2i(cycle % 10, 9))]
		state.trees = [MapFixtures.tree(cycle + 2, Vector2i(14, cycle % 14))]
		map.sync(state)
		map.sync(state)
	await (Engine.get_main_loop() as SceneTree).process_frame
	assert_false(is_instance_valid(removed), "old node is freed")
	assert_equal(_entities().get_child_count(), 2, "only current views remain")
	assert_equal(Performance.get_monitor(Performance.OBJECT_NODE_COUNT), node_count, "no leak")
	state.buildings = []
	state.trees = []
	map.sync(state)
	assert_equal(_entities().get_child_count(), 0, "everything removed")


func test_sync_does_not_mutate_the_state() -> void:
	var before := var_to_str([
		state.buildings[0].cell, state.buildings[0].level, state.trees[0].growth_done, state.buildings.size()
	])
	map.sync(state)
	var after := var_to_str([
		state.buildings[0].cell, state.buildings[0].level, state.trees[0].growth_done, state.buildings.size()
	])
	assert_equal(after, before, "read only")


func test_blocked_cells() -> void:
	map.sync(state)
	for cell: Vector2i in [Vector2i(1, 1), Vector2i(12, 2), Vector2i(7, 7), Vector2i(-1, 0), Vector2i(16, 0)]:
		assert_true(map.is_cell_blocked(cell), "blocked %s" % cell)
	assert_false(map.is_cell_blocked(Vector2i(8, 8)), "open ground")


func test_season_tints_blend() -> void:
	map.sync(state)
	var spring := SeasonDefinition.new()
	spring.ground_tint = Color(0.2, 0.4, 0.6)
	var winter := SeasonDefinition.new()
	winter.ground_tint = Color(1.0, 1.0, 1.0)
	winter.foliage_tint = Color(0.5, 0.5, 0.5)
	winter.ambient_tint = Color(0.8, 0.8, 1.0)
	map.set_season(spring)
	var ground: Node2D = map.get_node("Ground")
	assert_true(ground.self_modulate.is_equal_approx(spring.ground_tint), "first season is immediate")
	map.set_season(winter)
	map.advance_season_blend(map.season_blend_seconds / 2.0)
	assert_true(ground.self_modulate.is_equal_approx(Color(0.6, 0.7, 0.8)), "half way")
	map.advance_season_blend(map.season_blend_seconds)
	assert_true(ground.self_modulate.is_equal_approx(winter.ground_tint), "finished")
	assert_equal(map.modulate, winter.ambient_tint, "ambient")
	assert_equal(map.get_tree_view(1).self_modulate, winter.foliage_tint, "foliage")
	state.trees.append(MapFixtures.tree(2, Vector2i(3, 12)))
	map.sync(state)
	assert_equal(map.get_tree_view(2).self_modulate, winter.foliage_tint, "new trees are tinted")


func test_unknown_definitions_and_missing_textures_do_not_crash() -> void:
	state.buildings.append(MapFixtures.building(9, &"castle", Vector2i(10, 10), 4))
	map.sync(state)
	await (Engine.get_main_loop() as SceneTree).process_frame
	assert_equal(map.get_building_view(9).footprint, Vector2i.ONE, "drawn as a single diamond")
	assert_equal(map.get_building_view(1).texture, null, "no texture")


func test_villagers_share_the_sorted_layer() -> void:
	map.sync(state)
	var villager := Node2D.new()
	villager.position = GridProjection.cell_centre(Vector2i(8, 6))
	map.add_villager(4, villager)
	assert_equal(villager.get_parent(), _entities(), "sorted with buildings")
	assert_true(villager.position.y > map.get_building_view(1).position.y, "east side is in front")
	assert_equal(map.find_villager_at(villager.position + Vector2(0, -40)), 4, "picked by its body")
	map.remove_villager(4)
	assert_equal(map.find_villager_at(villager.position), VillageMap.NOTHING, "removed")
	await (Engine.get_main_loop() as SceneTree).process_frame
	assert_false(is_instance_valid(villager), "freed")


func test_buildings_are_picked_by_footprint_and_opaque_art() -> void:
	var image := Image.create_empty(100, 300, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 0, 50, 300), Color.WHITE)
	catalog.get_building(&"farm").levels[0].texture = ImageTexture.create_from_image(image)
	map.sync(state)
	var view := map.get_building_view(1)
	var rect := view.get_art_rect()
	var top := view.position + rect.position
	assert_equal(map.find_building_at(view.position), 1, "footprint")
	assert_equal(map.find_building_at(top + Vector2(10, 10)), 1, "opaque roof")
	assert_equal(map.find_building_at(top + Vector2(90, 10)), VillageMap.NOTHING, "transparent pixels")
