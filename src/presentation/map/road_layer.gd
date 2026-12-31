class_name RoadLayer
extends Node2D

const SIDE_PROBE := 0.3

var _styles: Array[RoadStyle] = []
var _cells: Dictionary[Vector2i, StringName] = {}
var _shapes: Dictionary[StringName, RiverShape] = {}
var _is_snowy := false
var _edge_tint := Color.WHITE
var _tinted_edges: Array[RiverLayer] = []


func show_roads(cells: Dictionary[Vector2i, StringName], styles: Array[RoadStyle]) -> void:
	_cells = cells.duplicate()
	_styles = styles
	_shapes = _split_by_kind()
	_rebuild()


func set_snowy(is_snowy: bool) -> void:
	if _is_snowy == is_snowy:
		return
	_is_snowy = is_snowy
	_rebuild()


func set_edge_tint(tint: Color) -> void:
	_edge_tint = tint
	for edge in _tinted_edges:
		edge.self_modulate = tint


func kind_at(cell: Vector2i) -> StringName:
	return _cells.get(cell, &"")


func has_road(cell: Vector2i) -> bool:
	return _cells.has(cell)


func shape_of(kind: StringName) -> RiverShape:
	return _shapes.get(kind)


func _split_by_kind() -> Dictionary[StringName, RiverShape]:
	var paved: Dictionary[Vector2i, bool] = {}
	for cell in _cells:
		paved[cell] = true
	var whole := RiverShape.new(paved)
	var split: Dictionary[StringName, RiverShape] = {}
	for body in whole.bodies:
		_split_body(body, split)
	for shore in whole.shores:
		_split_shore(shore, split)
	return split


func _part(split: Dictionary[StringName, RiverShape], kind: StringName) -> RiverShape:
	if not split.has(kind):
		var nothing: Dictionary[Vector2i, bool] = {}
		split[kind] = RiverShape.new(nothing)
	return split[kind]


func _split_body(body: PackedVector2Array, split: Dictionary[StringName, RiverShape]) -> void:
	var middle := Vector2.ZERO
	for point in body:
		middle += point / body.size()
	var bounds := Rect2(body[0], Vector2.ZERO)
	for point in body:
		bounds = bounds.expand(point)
	var corner := Vector2i(bounds.get_center().round())
	var around: Array[Vector2i] = []
	var kinds: Dictionary[StringName, bool] = {}
	for offset in RiverShape.CORNERS:
		var cell := corner - offset
		around.append(cell)
		if _cells.has(cell):
			kinds[_cells[cell]] = true
	if kinds.is_empty():
		kinds[_kind_near(middle)] = true
	if kinds.size() == 1:
		_part(split, kinds.keys()[0]).bodies.append(body)
		return
	for cell in around:
		var square := PackedVector2Array()
		for offset in RiverShape.CORNERS:
			square.append(Vector2(cell + offset))
		for piece in Geometry2D.intersect_polygons(body, square):
			_part(split, _kind_near(Vector2(cell) + Vector2(0.5, 0.5))).bodies.append(piece)


func _split_shore(shore: PackedVector2Array, split: Dictionary[StringName, RiverShape]) -> void:
	var run := PackedVector2Array()
	var current := &""
	for index in shore.size() - 1:
		var from := shore[index]
		var to := shore[index + 1]
		var middle := from.lerp(to, 0.5)
		var across := (to - from).orthogonal().normalized() * SIDE_PROBE
		var cell := Vector2i((middle + across).floor())
		if not _cells.has(cell):
			cell = Vector2i((middle - across).floor())
		var kind: StringName = _cells[cell] if _cells.has(cell) else _kind_near(middle)
		if kind != current:
			if run.size() > 1:
				_part(split, current).shores.append(run)
			run = PackedVector2Array([from])
			current = kind
		run.append(to)
	if run.size() > 1:
		_part(split, current).shores.append(run)


func _kind_near(point: Vector2) -> StringName:
	var nearest := &""
	var best := INF
	for y in range(-1, 2):
		for x in range(-1, 2):
			var cell := Vector2i(point.floor()) + Vector2i(x, y)
			var distance := point.distance_squared_to(Vector2(cell) + Vector2(0.5, 0.5))
			if _cells.has(cell) and distance < best:
				best = distance
				nearest = _cells[cell]
	return nearest


func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_tinted_edges.clear()
	for style in _styles:
		if _shapes.has(style.id):
			_add_surface(_shapes[style.id], style)
	for style in _styles:
		if _shapes.has(style.id):
			_add_edge(_shapes[style.id], style)


func _add_surface(shape: RiverShape, style: RoadStyle) -> void:
	var layer := RiverLayer.new()
	layer.has_banks = false
	add_child(layer)
	layer.show_river(shape, style.winter_surface if _is_snowy else style.surface)


func _add_edge(shape: RiverShape, style: RoadStyle) -> void:
	var layer := RiverLayer.new()
	layer.is_fringe = true
	add_child(layer)
	layer.show_river(shape, style.winter_edge if _is_snowy else style.edge)
	if style.edge_follows_ground:
		layer.self_modulate = _edge_tint
		_tinted_edges.append(layer)
