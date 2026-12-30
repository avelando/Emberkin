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
	return violations
