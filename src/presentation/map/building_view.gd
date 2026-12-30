class_name BuildingView
extends EntityView

const NO_CONSTRUCTION := -1
const PROGRESS_DARKENING := 0.25
const UPGRADE_MARK_SCALE := 0.35
const PLANNED_OPACITY := 0.3

var building_id: int
var level: int
var construction_stage := NO_CONSTRUCTION
var stage_count := 1
var scaffold_texture: Texture2D
var planned_texture: Texture2D
var snow_texture: Texture2D
var art_key := ""
var winter_texture: Texture2D
var waterfront_side := Waterfront.NONE
var waterfront_texture: Texture2D


func get_scaffold_rect() -> Rect2:
	if scaffold_texture == null:
		return Rect2()
	var width := (footprint.x + footprint.y) * GridProjection.HALF_TILE.x
	var size := scaffold_texture.get_size() * (width / scaffold_texture.get_width())
	var bottom_centre := DepthOrder.art_origin(footprint)
	return Rect2(bottom_centre - Vector2(size.x / 2.0, size.y), size)


func _draw() -> void:
	if level == 0 and planned_texture != null:
		_draw_diamond(1.0, fallback_color)
		_draw_planned()
		return
	_draw_waterfront(true)
	if winter_texture != null and texture != null:
		draw_texture_rect(winter_texture, get_art_rect(), false)
	else:
		super()
	_draw_waterfront(false)
	if snow_texture != null and texture != null:
		draw_texture_rect(snow_texture, get_art_rect(), false)
	if construction_stage == NO_CONSTRUCTION:
		return
	if scaffold_texture != null:
		draw_texture_rect(scaffold_texture, get_scaffold_rect(), false)
		return
	var progress := float(construction_stage + 1) / float(stage_count + 1)
	var mark_scale := progress if level == 0 else progress * UPGRADE_MARK_SCALE
	_draw_diamond(mark_scale, fallback_color.darkened(PROGRESS_DARKENING))


func get_waterfront_rect() -> Rect2:
	var rect := Waterfront.rect_of(waterfront_side)
	rect.position += DepthOrder.art_origin(footprint)
	return rect


func _draw_waterfront(behind: bool) -> void:
	if waterfront_side == Waterfront.NONE or waterfront_texture == null or texture == null:
		return
	if Waterfront.is_behind(waterfront_side) != behind:
		return
	var rect := get_waterfront_rect()
	if not Waterfront.is_mirrored(waterfront_side):
		draw_texture_rect(waterfront_texture, rect, false)
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
	rect.position.x = -rect.end.x
	draw_texture_rect(waterfront_texture, rect, false)
	draw_set_transform(Vector2.ZERO)


func _draw_planned() -> void:
	var size := planned_texture.get_size()
	var target := Rect2(
		DepthOrder.art_origin(footprint) + art_offset - Vector2(size.x / 2.0, size.y) * art_scale,
		size * art_scale
	)
	draw_texture_rect(planned_texture, target, false, Color(Color.WHITE, PLANNED_OPACITY))
	var visible_part := clampf(float(construction_stage) / float(stage_count + 1), 0.0, 1.0)
	var hidden := 1.0 - visible_part
	draw_texture_rect_region(
		planned_texture,
		Rect2(target.position + Vector2(0.0, target.size.y * hidden), target.size * Vector2(1.0, visible_part)),
		Rect2(Vector2(0.0, size.y * hidden), size * Vector2(1.0, visible_part))
	)
