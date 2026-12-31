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


func _path(texture: Texture2D) -> String:
	var cropped := texture as AtlasTexture
	return texture.resource_path if cropped == null else cropped.atlas.resource_path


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
	assert_equal(_path(view.get_back_texture()), HOUSE + "_back.svg", "back")
	assert_equal(_path(view.get_front_texture()), HOUSE + "_front.svg", "front")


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
	var expected: Array[String] = ["lot", "foundation", "frame"]
	for stage in expected.size():
		var view := _sync(0, stage)
		assert_equal(view.get_stage(), expected[stage], "stage")
		assert_true(view.get_stage_parts().size() > 4, "built from parts")
	var walls := _sync(0, 3)
	assert_true(_path(walls.get_front_texture()).ends_with("level_1_walls.svg"), "walls without roof")
	assert_true(walls.get_stage_parts().is_empty(), "parts removed")
	var done := _sync(1)
	assert_true(_path(done.get_front_texture()).ends_with("level_1_front.svg"), "finished")


func test_the_six_wide_stage_repeats_the_same_few_textures() -> void:
	var textures: Dictionary[Texture2D, bool] = {}
	for stage: String in ["lot", "foundation", "frame", "scaffold"]:
		for plan in StagePlan.compose(stage, Vector2i(6, 6), false):
			textures[plan.texture] = true
	var bytes := 0
	for texture in textures:
		var stored: Texture2D = (texture as AtlasTexture).atlas
		bytes += stored.get_width() * stored.get_height() * 4
	assert_true(bytes < 1024 * 1024, "all stages of every size under 1 MB: %d" % bytes)


func test_an_upgrade_adds_scaffolding_over_the_current_building() -> void:
	var view := _sync(1, 1)
	assert_true(not view.get_scaffold_parts().is_empty(), "scaffold")
	assert_true(_path(view.get_back_texture()).ends_with("level_1_back.svg"), "building stays")
	assert_true(_sync(1).get_scaffold_parts().is_empty(), "removed when done")


func test_a_level_without_a_texture_is_found_by_name() -> void:
	catalog.buildings[0].levels[0].texture = null
	var view := _sync(1)
	assert_true(view.is_layered(), "art found from the building id")


func test_winter_swaps_the_layers() -> void:
	var view := _sync(1)
	var winter := SeasonDefinition.new()
	winter.id = &"winter"
	winter.requires_winter_clothes = true
	map.set_season(winter, true)
	assert_true(_path(view.get_front_texture()).ends_with("_front_winter.svg"), "snowy roof")


func test_farm_layers_change_with_the_season() -> void:
	var level := BuildingLevelDefinition.new()
	level.texture = load("res://assets/buildings/farm/level_1.svg")
	var spring := BuildingArt.layers_of(level, &"farm", 1, Vector2i(6, 6), "_spring")
	assert_true(_path(spring.back).ends_with("back_spring.svg"), "sprouts")
	assert_true(_path(spring.front).ends_with("front.svg"), "barn does not change")
	assert_true(spring.front_rect.size.x < 3.0, "only the barn hides villagers")


func test_the_exported_door_point_lies_on_the_drawn_door() -> void:
	var view := _sync(1)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BuildingArt.DATA_PATH))
	var door: Array = data["house"]["1"]["door_point"]
	var rect := view.get_art_rect()
	var front := view.get_front_texture() as AtlasTexture
	var image := front.atlas.get_image()
	var spot := GridProjection.grid_to_screen(Vector2(CELL) + Vector2(door[0], door[1]))
	var local := spot - view.position - Vector2(0.0, 40.0) - rect.position
	var pixel := Vector2i(local / rect.size * front.get_size() - front.margin.position)
	var colour := image.get_pixelv(pixel)
	assert_true(colour.r - colour.g > 0.15, "door wood rather than plaster: %s" % colour)


func test_the_farm_front_fence_stands_before_the_field() -> void:
	var runs := BuildingArt.fences_of(&"farm", 1, Vector2i(6, 6))
	assert_equal(runs.size(), 3, "two sides and a gate gap")
	var parts := StagePlan.fence(runs, false)
	assert_true(parts.size() >= 8, "repeated panels")
	for part in parts:
		assert_true(part.is_front, "in front of villagers")


func test_every_drawn_level_has_layers_a_door_and_its_places() -> void:
	var places := {
		"house": [3, [4, 6, 8, 10]], "campfire": [3, [4, 5, 6]], "fishing_house": [3, [3, 4, 5]],
		"warehouse": [4, [0, 0, 0]], "stockyard": [4, [0, 0, 0]], "lumber_hut": [4, [3, 4, 5]],
		"sawmill": [4, [2, 3, 4]], "mine": [4, [2, 3, 4]], "builder_workshop": [4, [3, 4, 5]],
		"orchard": [6, [4, 5, 6]], "healer_hut": [3, [1, 2, 3]], "bandstand": [4, [1, 2, 3]],
		"textile_workshop": [4, [2, 3, 4]], "farm": [6, [6, 6, 8]], "optician": [3, [1, 2, 3]],
		"beauty_salon": [3, [1, 2, 3]], "boutique": [3, [1, 2, 3]], "pasture": [6, [2, 3, 4]],
		"flower_bed": [1, [0]], "bench": [1, [0]], "lamp": [1, [0]], "fountain": [2, [0]],
	}
	var interiors: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BuildingArt.DATA_PATH))
	for id: String in places:
		var footprint := Vector2i(places[id][0], places[id][0])
		var counts: Array = places[id][1]
		for index in counts.size():
			var number := index + 1
			var label := "%s %d" % [id, number]
			var art := BuildingArt.layers_of(BuildingLevelDefinition.new(), StringName(id), number, footprint, "")
			assert_true(art != null, label + " has layers")
			var entry: Dictionary = interiors[id][str(number)]
			var key := "rest_points" if id == "house" else "work_points"
			var listed: Array = entry.get(key, [])
			assert_equal(listed.size(), counts[index], label + " " + key)
			assert_true(entry.has("door_point"), label + " door")


func test_an_upgrade_uses_its_own_layers_even_with_an_older_texture() -> void:
	var level := BuildingLevelDefinition.new()
	level.texture = load(HOUSE + ".svg")
	var base := BuildingArt.base_path(level, &"house", 2)
	assert_equal(base, BuildingArt.LEVEL_PATH % ["house", 2], "level 2 layers")


func test_a_pasture_shows_the_animals_of_its_level() -> void:
	var animals := BuildingArt.animals_of(&"pasture", 3, Vector2i(6, 6))
	assert_true(animals.size() > 3, "a herd is listed")
	var view := _sync(1)
	view.show_animals(animals)
	assert_equal(view.get_animals().size(), animals.size(), "one sprite each")
	view.show_animals([])
	assert_equal(view.get_animals().size(), 0, "gone again")


func test_a_distant_view_draws_each_layer_as_one_piece_and_splits_it_again() -> void:
	var view := _sync(1)
	var sliced := view.get_front_strips().size()
	assert_true(sliced > 1, "sliced up close")
	map.set_view_zoom(map.merge_layers_zoom / 2.0)
	assert_equal(view.get_front_strips().size(), 1, "front in one piece")
	assert_equal(view.get_back_strips().size(), 1, "back in one piece")
	map.set_view_zoom(map.merge_layers_zoom)
	assert_equal(view.get_front_strips().size(), sliced, "sliced again")


func test_a_building_raised_in_a_distant_view_is_already_one_piece() -> void:
	map.set_view_zoom(map.merge_layers_zoom / 2.0)
	assert_equal(_sync(1).get_front_strips().size(), 1, "front in one piece")
