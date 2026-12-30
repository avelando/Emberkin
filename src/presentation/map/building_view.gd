class_name BuildingView
extends EntityView

const NO_CONSTRUCTION := -1
const PROGRESS_DARKENING := 0.25
const UPGRADE_MARK_SCALE := 0.35

var building_id: int
var level: int
var construction_stage := NO_CONSTRUCTION
var stage_count := 1
var scaffold_texture: Texture2D


func get_scaffold_rect() -> Rect2:
	if scaffold_texture == null:
		return Rect2()
	var width := (footprint.x + footprint.y) * GridProjection.HALF_TILE.x
	var size := scaffold_texture.get_size() * (width / scaffold_texture.get_width())
	var bottom_centre := DepthOrder.art_origin(footprint)
	return Rect2(bottom_centre - Vector2(size.x / 2.0, size.y), size)


func _draw() -> void:
	super()
	if construction_stage == NO_CONSTRUCTION:
		return
	if scaffold_texture != null:
		draw_texture_rect(scaffold_texture, get_scaffold_rect(), false)
		return
	var progress := float(construction_stage + 1) / float(stage_count + 1)
	var mark_scale := progress if level == 0 else progress * UPGRADE_MARK_SCALE
	_draw_diamond(mark_scale, fallback_color.darkened(PROGRESS_DARKENING))
