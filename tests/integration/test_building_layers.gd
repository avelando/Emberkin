extends TestCase

const HOUSE := "res://assets/buildings/house/level_1"
const CELL := Vector2i(4, 4)

var catalog: GameCatalog
var map: VillageMap


func before_each() -> void:
	catalog = MapFixtures.create_catalog()
	catalog.buildings[0].footprint = Vector2i(3, 3)
	var level := catalog.buildings[0].levels[0]
	level.texture = load(HOUSE + ".svg")
	map = MapFixtures.create_map(catalog)


func after_each() -> void:
	map.get_parent().remove_child(map)
	map.free()


func _sync(level: int, stages: int = -1) -> BuildingView:
	var state := VillageState.new()
	var building := MapFixtures.building(1, &"house", CELL, level)
	if stages >= 0:
		building.construction = MapFixtures.construction(stages, level + 1)
	state.buildings = [building]
	map.sync(state)
	return map.get_building_view(1)


func test_a_finished_building_shows_both_layers() -> void:
	var view := _sync(1)
	assert_true(view.is_layered(), "layers found beside the level texture")
	assert_equal(view.get_back_texture().resource_path, HOUSE + "_back.svg", "back")
	assert_equal(view.get_front_texture().resource_path, HOUSE + "_front.svg", "front")


func test_art_of_another_footprint_keeps_the_single_texture() -> void:
	catalog.buildings[0].footprint = Vector2i(2, 2)
	var view := _sync(1)
	assert_false(view.is_layered(), "a 2x2 building ignores 3x3 layers")


func test_villagers_sort_between_the_layers() -> void:
	var view := _sync(1)
	var inside := GridProjection.grid_to_screen(Vector2(CELL) + Vector2(1.5, 1.5))
	var outside := GridProjection.grid_to_screen(Vector2(CELL) + Vector2(1.5, 3.3))
	var front: Array[Sprite2D] = view.get_front_strips()
	for spot: Vector2 in [inside, outside]:
		var strip: Sprite2D = null
		var half := view.get_art_rect().size.x / front.size() / 2.0
		for candidate in front:
			var left := candidate.offset.x * candidate.scale.x
			if absf(view.position.x + left + half - spot.x) <= half:
				strip = candidate
		var depth := view.position.y + strip.position.y
		assert_equal(spot.y < depth, spot == inside, "inside is behind the front, outside is not")


func test_selecting_or_zooming_in_fades_the_front() -> void:
	var view := _sync(1)
	map.set_selected_building(1)
	view.advance_fade(1.0)
	assert_true(is_equal_approx(view.front_opacity, BuildingView.REVEALED_OPACITY), "faded")
	assert_true(view.get_front_strips()[0].modulate.a < 0.5, "strips follow")
	map.set_selected_building(VillageMap.NOTHING)
	view.advance_fade(1.0)
	assert_true(is_equal_approx(view.front_opacity, 1.0), "solid again")
	map.set_view_zoom(map.reveal_zoom + 0.1)
	view.advance_fade(1.0)
	assert_true(view.is_revealed, "close zoom")


func test_construction_walks_through_the_stages() -> void:
	var expected: Array[String] = ["stage_3_lot", "stage_3_foundation", "stage_3_frame_back"]
	for stage in expected.size():
		var view := _sync(0, stage)
		assert_true(view.get_back_texture().resource_path.contains(expected[stage]), expected[stage])
	var walls := _sync(0, 3)
	assert_true(walls.get_front_texture().resource_path.ends_with("level_1_walls.svg"), "walls without roof")
	var done := _sync(1)
	assert_true(done.get_front_texture().resource_path.ends_with("level_1_front.svg"), "finished")


func test_an_upgrade_adds_scaffolding_over_the_current_building() -> void:
	var view := _sync(1, 1)
	assert_true(view.get_scaffold_layer() != null, "scaffold")
	assert_true(view.get_back_texture().resource_path.ends_with("level_1_back.svg"), "building stays")
	assert_equal(_sync(1).get_scaffold_layer(), null, "removed when done")


func test_winter_swaps_the_layers() -> void:
	var view := _sync(1)
	var winter := SeasonDefinition.new()
	winter.id = &"winter"
	winter.requires_winter_clothes = true
	map.set_season(winter, true)
	assert_true(view.get_front_texture().resource_path.ends_with("_front_winter.svg"), "snowy roof")


func test_farm_layers_change_with_the_season() -> void:
	var level := BuildingLevelDefinition.new()
	level.texture = load("res://assets/buildings/farm/level_1.svg")
	var spring := BuildingArt.layers_of(level, &"farm", 1, Vector2i(6, 6), "_spring")
	assert_true(spring.back.resource_path.ends_with("back_spring.svg"), "sprouts")
	assert_true(spring.front.resource_path.ends_with("front.svg"), "barn does not change")
	assert_true(spring.front_rect.size.x < 3.0, "only the barn hides villagers")


func test_the_exported_door_point_lies_on_the_drawn_door() -> void:
	var view := _sync(1)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BuildingArt.DATA_PATH))
	var door: Array = data["house"]["1"]["door_point"]
	var rect := view.get_art_rect()
	var image := view.get_front_texture().get_image()
	var spot := GridProjection.grid_to_screen(Vector2(CELL) + Vector2(door[0], door[1]))
	var local := spot - view.position - Vector2(0.0, 40.0) - rect.position
	var pixel := Vector2i(local / rect.size * Vector2(image.get_size()))
	var colour := image.get_pixelv(pixel)
	assert_true(colour.r - colour.g > 0.15, "door wood rather than plaster: %s" % colour)
