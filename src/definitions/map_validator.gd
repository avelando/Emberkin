class_name MapValidator
extends RefCounted

var _catalog: GameCatalog


func _init(catalog: GameCatalog) -> void:
	_catalog = catalog


func find_violations() -> PackedStringArray:
	var violations: PackedStringArray = []
	var map := _catalog.map
	var bounds := Rect2i(Vector2i.ZERO, map.size)
	var used: Dictionary[Vector2i, String] = {}
	var layers := {
		"sea": map.sea_cells,
		"water": map.water_cells,
		"mountain": map.mountain_cells,
		"tree": map.tree_cells,
		"camp": map.camp_cells,
		"spot": map.spot_cells.keys(),
	}
	for layer: String in layers:
		for cell: Vector2i in layers[layer]:
			if not bounds.has_point(cell):
				violations.append("%s cell %s is outside the map" % [layer, cell])
			if used.has(cell):
				violations.append("%s cell %s repeats a %s cell" % [layer, cell, used[cell]])
			used[cell] = layer
	for cell in map.spot_cells:
		if _catalog.get_spot(map.spot_cells[cell]) == null:
			violations.append("unknown gathering spot %s" % map.spot_cells[cell])
	violations.append_array(_find_beach_violations())
	violations.append_array(_find_tree_kind_violations())
	return violations


func _find_beach_violations() -> PackedStringArray:
	var violations: PackedStringArray = []
	var map := _catalog.map
	var bounds := Rect2i(Vector2i.ZERO, map.size)
	var blocked: Dictionary[Vector2i, bool] = {}
	for cell in map.get_impassable_cells():
		blocked[cell] = true
	var used: Dictionary[Vector2i, bool] = {}
	for cell in map.beach_cells:
		if not bounds.has_point(cell):
			violations.append("beach cell %s is outside the map" % cell)
		if used.has(cell) or blocked.has(cell):
			violations.append("beach cell %s repeats or covers blocked terrain" % cell)
		used[cell] = true
	return violations


func _find_tree_kind_violations() -> PackedStringArray:
	var violations: PackedStringArray = []
	var map := _catalog.map
	if not map.tree_kinds.is_empty() and map.tree_kinds.size() != map.tree_cells.size():
		violations.append("tree kinds do not match the tree cells")
	for kind in map.tree_kinds:
		if not MapDefinition.TREE_KINDS.has(kind):
			violations.append("unknown tree kind %s" % kind)
	return violations
