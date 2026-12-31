extends TestCase

const SIZE := Vector2i(12, 12)
const SCENE := preload("res://src/presentation/village/village_scene.tscn")
const KINDS: Array[StringName] = [&"dirt", &"stone", &"asphalt"]

var catalog: GameCatalog
var map: VillageMap


func before_each() -> void:
	catalog = MapFixtures.create_catalog()
	catalog.map.size = SIZE
	map = MapFixtures.create_map(catalog)
	map.road_styles = _declared_styles()


func after_each() -> void:
	map.get_parent().remove_child(map)
	map.free()


func _declared_styles() -> Array[RoadStyle]:
	var scene := SCENE.instantiate()
	var declared: Array[RoadStyle] = (scene.get_node("VillageMap") as VillageMap).road_styles
	scene.free()
	return declared


func _street() -> Dictionary[Vector2i, StringName]:
	var cells: Dictionary[Vector2i, StringName] = {}
	for x in range(1, 10):
		cells[Vector2i(x, 4)] = KINDS[(x - 1) / 3]
	return cells


func _roads() -> RoadLayer:
	return map.get_node("%Roads")


func _covers(kind: StringName, point: Vector2) -> bool:
	for body in _roads().shape_of(kind).bodies:
		if Geometry2D.is_point_in_polygon(point, body):
			return true
	return false


func test_the_village_declares_every_road_with_its_winter_art() -> void:
	var styles := _declared_styles()
	assert_equal(styles.size(), KINDS.size(), "three roads")
	for index in styles.size():
		var style := styles[index]
		assert_equal(style.id, KINDS[index], "order")
		for texture: Texture2D in [style.surface, style.winter_surface, style.edge, style.winter_edge]:
			assert_true(texture != null, String(style.id) + " art")


func test_each_road_cell_is_paved_with_its_own_kind() -> void:
	map.set_roads(_street())
	for cell: Vector2i in _street():
		var kind: StringName = _street()[cell]
		assert_equal(map.get_road_kind(cell), kind, "kind of %s" % cell)
		assert_true(_covers(kind, Vector2(cell) + Vector2(0.5, 0.5)), "paved %s" % cell)


func test_neighbouring_kinds_meet_without_a_gap_or_a_kerb_between_them() -> void:
	map.set_roads(_street())
	for join: float in [4.0, 7.0]:
		var near := Vector2(join - 0.1, 4.5)
		var far := Vector2(join + 0.1, 4.5)
		for point: Vector2 in [near, far]:
			assert_true(KINDS.any(func(kind: StringName) -> bool: return _covers(kind, point)), "%s" % point)
	for kind in KINDS:
		for shore in _roads().shape_of(kind).shores:
			for point in shore:
				var is_across := absf(point.y - 4.5) < 0.2 and point.x > 2.0 and point.x < 9.0
				assert_false(is_across, "%s kerb through the street at %s" % [kind, point])


func test_roads_outside_the_map_are_ignored_and_roads_can_be_removed() -> void:
	var outside: Dictionary[Vector2i, StringName] = {Vector2i(-1, 0): &"stone"}
	map.set_roads(outside)
	assert_equal(map.get_road_kind(Vector2i(-1, 0)), &"", "outside")
	assert_equal(_roads().get_child_count(), 0, "nothing drawn")
	map.set_roads(_street())
	assert_equal(_roads().get_child_count(), KINDS.size() * 2, "a surface and an edge per kind")
	var none: Dictionary[Vector2i, StringName] = {}
	map.set_roads(none)
	assert_equal(_roads().get_child_count(), 0, "removed")


func test_winter_dresses_the_roads_in_snow() -> void:
	map.set_roads(_street())
	var winter: SeasonDefinition
	for season in catalog.seasons:
		if season.requires_winter_clothes:
			winter = season
	if winter == null:
		winter = SeasonDefinition.new()
		winter.id = &"winter"
		winter.requires_winter_clothes = true
	map.set_season(winter, true)
	var surfaces: Array[Texture2D] = []
	for child: RiverLayer in _roads().get_children():
		surfaces.append(child.get_texture())
	for style in map.road_styles:
		assert_true(surfaces.has(style.winter_surface), String(style.id))
		assert_false(surfaces.has(style.surface), String(style.id) + " bare")
