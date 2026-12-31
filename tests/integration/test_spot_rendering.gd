extends TestCase

const CELL := Vector2i(3, 3)

var catalog: GameCatalog
var map: VillageMap


func before_each() -> void:
	catalog = MapFixtures.create_catalog()
	map = MapFixtures.create_map(catalog)


func after_each() -> void:
	map.get_parent().remove_child(map)
	map.free()


func _spot(amount: int, kind: StringName = &"branches") -> Dictionary:
	return {"id": 7, "kind": kind, "cell": CELL, "amount": amount, "maximum": 12}


func test_every_kind_has_art_for_each_state_and_winter() -> void:
	for kind: StringName in [&"branches", &"loose_stone", &"ore_vein"]:
		for state: String in [SpotView.FULL, SpotView.PARTIAL, SpotView.EMPTY]:
			for is_snowy: bool in [false, true]:
				var texture := SpotView.texture_of(kind, state, is_snowy)
				assert_true(texture != null, "%s %s %s" % [kind, state, is_snowy])


func test_the_amount_chooses_the_state() -> void:
	assert_equal(SpotView.state_of(0, 12), SpotView.EMPTY, "nothing left")
	assert_equal(SpotView.state_of(5, 12), SpotView.PARTIAL, "some")
	assert_equal(SpotView.state_of(12, 12), SpotView.FULL, "all")


func test_spots_are_drawn_tapped_and_block_building() -> void:
	var spots: Array[Dictionary] = [_spot(12)]
	map.show_spots(spots)
	var view := map.get_spot_view(7)
	assert_equal(view.state, SpotView.FULL, "full")
	assert_equal(map.find_spot_at(GridProjection.cell_centre(CELL)), 7, "tappable")
	assert_true(map.is_cell_blocked(CELL), "no building over it")
	spots = [_spot(0)]
	map.show_spots(spots)
	assert_equal(map.get_spot_view(7), view, "same node")
	assert_equal(view.state, SpotView.EMPTY, "emptied")


func test_winter_swaps_the_art_and_removed_spots_leave() -> void:
	var spots: Array[Dictionary] = [_spot(12, &"ore_vein")]
	map.show_spots(spots)
	var summer := map.get_spot_view(7).texture
	var winter := SeasonDefinition.new()
	winter.requires_winter_clothes = true
	map.set_season(winter, true)
	assert_true(map.get_spot_view(7).texture != summer, "snow")
	var none: Array[Dictionary] = []
	map.show_spots(none)
	assert_equal(map.get_spot_view(7), null, "gone")
	assert_false(map.is_cell_blocked(CELL), "free again")
