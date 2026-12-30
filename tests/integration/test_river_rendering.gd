extends TestCase

const ATLAS_PATH := "res://assets/world/river.svg"
const RIVER: Array[Vector2i] = [Vector2i(4, 4), Vector2i(4, 5), Vector2i(4, 6), Vector2i(5, 6)]

var catalog: GameCatalog
var map: VillageMap


func before_each() -> void:
	catalog = MapFixtures.create_catalog()
	catalog.map.water_cells = []
	map = MapFixtures.create_map(catalog)
	map.river_atlas_texture = MapFixtures.texture(48, 32)
	map.water_ripple_texture = MapFixtures.texture(16, 8)


func after_each() -> void:
	map.get_parent().remove_child(map)
	map.free()


func _banks() -> BankLayer:
	return map.get_node("Banks")


func _ripples() -> Array[RippleLayer]:
	return [map.get_node("Ripples") as RippleLayer, map.get_node("LateRipples") as RippleLayer]


func test_a_map_without_water_draws_no_river() -> void:
	map.set_water_cells([])
	assert_equal(_banks().placements.size(), 0, "no banks")
	for layer in _ripples():
		assert_equal(layer.cells.size(), 0, "no ripples")
		assert_false(layer.is_processing(), "nothing to animate")
	assert_false(map.is_cell_blocked(RIVER[0]), "open ground")


func test_water_cells_get_banks_and_block_building() -> void:
	map.set_water_cells(RIVER)
	var banked: Dictionary[Vector2i, bool] = {}
	for placement in _banks().placements:
		banked[Vector2i(placement.x, placement.y)] = true
	assert_equal(banked.size(), RIVER.size(), "every river cell has a bank")
	assert_equal((map.get_node("BankGrass") as BankLayer).placements, _banks().placements, "grass follows the earth")
	assert_equal(_ripples()[0].cells.size() + _ripples()[1].cells.size(), RIVER.size(), "ripples are split")
	assert_true(map.is_cell_blocked(RIVER[0]), "water blocks")


func test_the_river_can_be_replaced() -> void:
	map.set_water_cells(RIVER)
	map.set_water_cells([Vector2i(9, 9), Vector2i(9, 9), Vector2i(99, 99)])
	assert_false(map.is_cell_blocked(RIVER[0]), "old water is gone")
	assert_equal(_banks().placements.size(), 8, "one lone pond, duplicates and outside cells ignored")


func test_the_map_border_has_no_bank() -> void:
	map.set_water_cells([Vector2i(0, 5)])
	for placement in _banks().placements:
		assert_true(placement.z != 3, "no west bank on the border")


func test_ripples_move_without_redrawing_cells() -> void:
	map.set_water_cells(RIVER)
	var layer := _ripples()[0]
	var cells := layer.cells.duplicate()
	var before := layer.position
	layer.advance(layer.period_seconds / 8.0)
	assert_true(layer.position != before, "drifts")
	assert_equal(layer.cells, cells, "same cells")


func test_seasons_tint_grass_and_hide_flowers() -> void:
	map.set_water_cells(RIVER)
	var winter := SeasonDefinition.new()
	winter.ground_tint = Color(0.9, 0.95, 1.0)
	winter.requires_winter_clothes = true
	map.set_season(winter, true)
	for path: String in ["Ground", "Patches", "BankGrass"]:
		assert_true((map.get_node(path) as Node2D).self_modulate.is_equal_approx(winter.ground_tint), path)
	assert_true((map.get_node("Banks") as Node2D).self_modulate.is_equal_approx(Color.WHITE), "earth keeps its colour")
	assert_false((map.get_node("Decor") as Node2D).visible, "no flowers in winter")
	map.set_season(SeasonDefinition.new(), true)
	assert_true((map.get_node("Decor") as Node2D).visible, "flowers return")


func test_the_river_atlas_matches_the_layer_layout() -> void:
	var atlas: Texture2D = load(ATLAS_PATH)
	var cell := atlas.get_size() / Vector2(BankLayer.ATLAS_COLUMNS, BankLayer.ATLAS_ROWS)
	assert_true(cell.is_equal_approx(BankLayer.PIECE_SIZE * cell.x / BankLayer.PIECE_SIZE.x), "piece proportions")
