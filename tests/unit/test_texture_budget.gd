extends TestCase

const BUDGET_MB := 96.0
const LEVEL_BUDGET_MB := {1: 0.6, 2: 1.2, 3: 3.0, 4: 3.0, 6: 4.2}
const VILLAGE := {
	"campfire": 3, "house": 3, "fishing_house": 3, "healer_hut": 3, "optician": 3,
	"beauty_salon": 3, "boutique": 3, "warehouse": 4, "stockyard": 4, "lumber_hut": 4,
	"sawmill": 4, "mine": 4, "builder_workshop": 4, "textile_workshop": 4, "bandstand": 4,
	"farm": 6, "orchard": 6, "pasture": 6,
	"flower_bed": 1, "bench": 1, "lamp": 1, "fountain": 2,
}
const EXTRA_HOUSE_LEVELS := 3
const BYTES_PER_MB := 1048576.0
const ENGINE_COUNTER_FACTOR := 4.0 / 3.0
const CARD_WIDTH := 192
const RETIRED_WORLD_ART: Array[String] = [
	"snow_house.svg", "snow_house_level_3.svg", "tree_canopy_b.svg", "snow_tree_b.svg",
	"tree_trunk.svg", "tree_trunk_birch.svg", "tree_trunk_palm.svg", "tree_canopy.svg",
	"tree_canopy_birch.svg", "tree_canopy_c.svg", "tree_canopy_maple.svg", "tree_canopy_palm.svg",
	"tree_canopy_willow.svg", "snow_tree.svg", "snow_tree_birch.svg", "snow_tree_c.svg",
	"snow_tree_maple.svg", "snow_tree_palm.svg", "snow_tree_willow.svg", "sapling.svg",
	"sapling_birch.svg", "sapling_maple.svg", "sapling_oak.svg", "sapling_palm.svg",
	"sapling_pine.svg", "sapling_willow.svg", "stump.svg", "bush.svg",
]
const STYLE_FOLDER := "res://src/presentation/map/trees"
const SCENE_PATH := "res://src/presentation/village/village_scene.tscn"


func test_every_drawn_level_stays_within_its_footprint_budget() -> void:
	var measured := 0
	for id: String in VILLAGE:
		for number in range(1, 5):
			var size := _level_mb(id, number, VILLAGE[id])
			if size <= 0.0:
				continue
			measured += 1
			var budget: float = LEVEL_BUDGET_MB[VILLAGE[id]]
			assert_true(size <= budget, "%s %d uses %.2f MB of %.2f" % [id, number, size, budget])
	assert_true(measured > 0, "layered art found")


func test_a_typical_village_fits_the_budget() -> void:
	var total := _folder_mb("res://assets/world")
	for id: String in VILLAGE:
		var footprint: int = VILLAGE[id]
		var largest := 0.0
		for number in range(1, 5):
			largest = maxf(largest, _level_mb(id, number, footprint))
		total += largest if largest > 0.0 else float(LEVEL_BUDGET_MB[footprint])
	total += EXTRA_HOUSE_LEVELS * float(LEVEL_BUDGET_MB[3])
	total += float(LEVEL_BUDGET_MB[6])
	total += _cards_mb()
	print("PERF typical village textures: %.1f MB of %.0f" % [total, BUDGET_MB])
	assert_true(total <= BUDGET_MB, "%.1f MB" % total)


func test_every_layered_level_has_a_small_card() -> void:
	var cards := 0
	for id: String in VILLAGE:
		for number in range(1, 5):
			var base := BuildingArt.LEVEL_PATH % [id, number]
			if not ResourceLoader.exists(base + "_back.svg"):
				continue
			assert_true(ResourceLoader.exists(base + "_card.svg"), "%s %d has a card" % [id, number])
			var card: Texture2D = load(base + "_card.svg")
			cards += 1
			assert_equal(card.get_width(), CARD_WIDTH, "%s %d card width" % [id, number])
	print("PERF %d building cards: %.2f MB" % [cards, _cards_mb()])


func _cards_mb() -> float:
	var total := 0.0
	for id: String in VILLAGE:
		for number in range(1, 5):
			var path := BuildingArt.LEVEL_PATH % [id, number] + "_card.svg"
			if ResourceLoader.exists(path):
				total += _stored_mb(load(path))
	return total


func _level_mb(id: String, number: int, footprint: int) -> float:
	if not ResourceLoader.exists(BuildingArt.LEVEL_PATH % [id, number] + "_back.svg"):
		return 0.0
	var level := BuildingLevelDefinition.new()
	var art := BuildingArt.layers_of(level, StringName(id), number, Vector2i(footprint, footprint), "")
	if art == null:
		return 0.0
	return _stored_mb(art.back) + _stored_mb(art.front)


func _stored_mb(texture: Texture2D) -> float:
	var cropped := texture as AtlasTexture
	var stored: Texture2D = texture if cropped == null else cropped.atlas
	return stored.get_width() * stored.get_height() * 4 * ENGINE_COUNTER_FACTOR / BYTES_PER_MB


func _folder_mb(path: String) -> float:
	var total := 0.0
	for file in DirAccess.get_files_at(path):
		if file.ends_with(".svg.import") and not RETIRED_WORLD_ART.has(file.trim_suffix(".import")):
			total += _stored_mb(load(path.path_join(file.trim_suffix(".import"))))
	for folder in DirAccess.get_directories_at(path):
		total += _folder_mb(path.path_join(folder))
	return total


func test_map_art_is_imported_with_mipmaps() -> void:
	for folder: String in ["res://assets/buildings", "res://assets/world"]:
		_assert_mipmaps(folder)


func _assert_mipmaps(path: String) -> void:
	for file in DirAccess.get_files_at(path):
		if file.ends_with(".svg.import"):
			var settings := ConfigFile.new()
			settings.load(path.path_join(file))
			assert_true(settings.get_value("params", "mipmaps/generate", false), file + " has mipmaps")
	for folder in DirAccess.get_directories_at(path):
		_assert_mipmaps(path.path_join(folder))


func test_retired_world_art_is_not_loaded_by_the_village() -> void:
	var scene := FileAccess.get_file_as_string(SCENE_PATH)
	for style in DirAccess.get_files_at(STYLE_FOLDER):
		scene += FileAccess.get_file_as_string(STYLE_FOLDER.path_join(style))
	for file in RETIRED_WORLD_ART:
		assert_false(scene.contains("world/" + file), file + " stays unloaded")


func test_trees_share_one_atlas() -> void:
	for file in DirAccess.get_files_at(STYLE_FOLDER):
		var style: TreeStyle = load(STYLE_FOLDER.path_join(file))
		for texture: Texture2D in [style.trunk, style.canopy, style.snow, style.sapling]:
			assert_true(texture is AtlasTexture, file + " uses the atlas")
