class_name RoadPreview
extends Node2D

const OUTLINE_WIDTH := 3.0
const GLYPH_WIDTH := 6.0
const GLYPH_REACH := 0.22

@export var build_color := Color(0.2, 0.95, 0.25, 0.5)
@export var skip_color := Color(0.95, 0.15, 0.12, 0.6)
@export var erase_color := Color(1.0, 0.65, 0.1, 0.65)
@export var unchanged_color := Color(1.0, 1.0, 1.0, 0.3)

var plan: RoadPlan


func show_plan(shown: RoadPlan) -> void:
	plan = shown
	queue_redraw()


func keep_skipped() -> void:
	if plan == null:
		return
	var rest := RoadPlan.new()
	rest.tool_id = plan.tool_id
	rest.skipped = plan.skipped
	show_plan(rest)


func clear() -> void:
	show_plan(null)


func _draw() -> void:
	if plan == null:
		return
	for cell in plan.unchanged:
		_draw_cell(cell, unchanged_color)
	for cell in plan.cells:
		_draw_cell(cell, erase_color if plan.is_erasing() else build_color)
		if plan.is_erasing():
			_draw_stroke(cell, Vector2(-1, 1), Vector2(1, -1))
	for cell in plan.skipped:
		_draw_cell(cell, skip_color)
		_draw_stroke(cell, Vector2(-1, 0), Vector2(1, 0))
		_draw_stroke(cell, Vector2(0, -1), Vector2(0, 1))


func _draw_cell(cell: Vector2i, color: Color) -> void:
	var polygon := GridProjection.footprint_polygon(cell, Vector2i.ONE)
	draw_colored_polygon(polygon, color)
	var closed := polygon.duplicate()
	closed.append(polygon[0])
	draw_polyline(closed, Color(color, 1.0), OUTLINE_WIDTH)


func _draw_stroke(cell: Vector2i, from: Vector2, to: Vector2) -> void:
	var centre := Vector2(cell) + Vector2(0.5, 0.5)
	draw_line(
		GridProjection.grid_to_screen(centre + from * GLYPH_REACH),
		GridProjection.grid_to_screen(centre + to * GLYPH_REACH),
		Color.WHITE, GLYPH_WIDTH
	)
