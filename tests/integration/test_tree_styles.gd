extends TestCase

const KINDS: Array[StringName] = [&"oak", &"pine", &"birch", &"maple", &"willow", &"palm"]
const STYLE_PATH := "res://src/presentation/map/trees/%s.tres"


class KindTree:
	extends TreeState

	var tree_kind: StringName


var map: VillageMap


func before_each() -> void:
	map = MapFixtures.create_map(MapFixtures.create_catalog())
	var styles: Array[TreeStyle] = []
	for kind in KINDS:
		styles.append(load(STYLE_PATH % kind))
	map.tree_styles = styles
	map.tree_trunk_texture = styles[0].trunk
	map.tree_canopy_texture = styles[0].canopy


func after_each() -> void:
	map.get_parent().remove_child(map)
	map.free()


func _grow(kind: StringName, done: int) -> TreeView:
	var tree := KindTree.new()
	tree.id = KINDS.find(kind) + 1
	tree.cell = Vector2i(tree.id, 1)
	tree.growth_done = done
	tree.growth_required = 10
	tree.tree_kind = kind
	var state := VillageState.new()
	state.trees = [tree]
	map.sync(state)
	return map.get_tree_view(tree.id)


func test_every_kind_has_complete_art() -> void:
	for kind in KINDS:
		var style: TreeStyle = load(STYLE_PATH % kind)
		assert_equal(style.id, kind, "id")
		for texture: Texture2D in [style.trunk, style.canopy, style.snow, style.sapling]:
			assert_true(texture != null, "%s art" % kind)


func test_a_tree_wears_the_art_of_its_kind() -> void:
	for kind in KINDS:
		var view := _grow(kind, 10)
		assert_equal(view.canopy_texture, view.style.canopy, "%s canopy" % kind)
		assert_true(view.uses_layers(), "trunk and canopy")


func test_a_sapling_is_already_recognisable() -> void:
	var view := _grow(&"palm", 3)
	assert_equal(view.texture, view.style.sapling, "palm sapling")


func test_autumn_colours_differ_between_kinds() -> void:
	var autumn: SeasonDefinition = load("res://data/seasons/autumn.tres")
	var maple := _grow(&"maple", 10)
	map.set_season(autumn, true)
	assert_true(maple.foliage.is_equal_approx(maple.style.season_tints["autumn"]), "red maple")
	var pine := _grow(&"pine", 10)
	assert_true(pine.foliage.is_equal_approx(pine.style.season_tints["autumn"]), "evergreen")


func test_a_tree_without_a_kind_gets_one_from_the_mix() -> void:
	var tree := TreeState.new()
	tree.id = 1
	tree.growth_done = 10
	tree.growth_required = 10
	var state := VillageState.new()
	state.trees = [tree]
	map.sync(state)
	assert_true(map.get_tree_view(1).style.id in map.mixed_tree_kinds, "mixed woodland")


func test_surrounding_evergreens_stay_green_in_autumn() -> void:
	map.mixed_tree_kinds = [&"pine"]
	map.surround_cells = 10
	map.bush_texture = load("res://assets/world/bush.svg")
	map.set_water_cells([])
	map.set_season(load("res://data/seasons/autumn.tres"), true)
	var pine: TreeStyle = load(STYLE_PATH % "pine")
	var layer: SurroundLayer = map.get_node("%SurroundBack")
	assert_false(layer.get_foliage().is_empty(), "trees around the map")
	for sprite in layer.get_foliage():
		assert_true(sprite.self_modulate.is_equal_approx(pine.season_tints["autumn"]), "green")
