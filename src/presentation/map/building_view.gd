class_name BuildingView
extends EntityView

const NO_CONSTRUCTION := -1
const PROGRESS_DARKENING := 0.25
const UPGRADE_MARK_SCALE := 0.35
const PLANNED_OPACITY := 0.3
const REVEALED_OPACITY := 0.16
const FADE_SECONDS := 0.25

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
var front_opacity := 1.0
var is_revealed := false
var art_suffix := ""

var _back_texture: Texture2D
var _front_texture: Texture2D
var _front_rect := Rect2()
var _back_strips: Array[Sprite2D] = []
var _front_strips: Array[Sprite2D] = []
var _scaffold_strips: Array[Sprite2D] = []
var _scaffold_layer: Texture2D


func _ready() -> void:
	set_process(front_opacity != _target_opacity())


func _process(delta: float) -> void:
	advance_fade(delta)


func show_layers(back: Texture2D, front: Texture2D, front_rect: Rect2) -> void:
	if back == _back_texture and front == _front_texture and front_rect == _front_rect:
		return
	_back_texture = back
	_front_texture = front
	_front_rect = front_rect
	for strip in _back_strips + _front_strips:
		remove_child(strip)
		strip.queue_free()
	_back_strips.clear()
	_front_strips.clear()
	y_sort_enabled = is_layered()
	if back != null:
		_back_strips = _add_strips(back, Rect2(Vector2.ZERO, footprint), false)
	if front != null:
		_front_strips = _add_strips(front, front_rect, true)
	_apply_opacity()
	queue_redraw()


func show_scaffold_layer(layer: Texture2D) -> void:
	if layer == _scaffold_layer:
		return
	_scaffold_layer = layer
	for strip in _scaffold_strips:
		remove_child(strip)
		strip.queue_free()
	_scaffold_strips.clear()
	if layer != null and is_layered():
		_scaffold_strips = _add_strips(layer, Rect2(Vector2.ZERO, footprint), true)


func get_scaffold_layer() -> Texture2D:
	return _scaffold_layer


func is_layered() -> bool:
	return _back_texture != null or _front_texture != null


func get_back_texture() -> Texture2D:
	return _back_texture


func get_front_texture() -> Texture2D:
	return _front_texture


func get_front_strips() -> Array[Sprite2D]:
	return _front_strips


func set_revealed(revealed: bool) -> void:
	is_revealed = revealed
	set_process(front_opacity != _target_opacity())


func advance_fade(delta: float) -> void:
	front_opacity = move_toward(front_opacity, _target_opacity(), delta / FADE_SECONDS)
	_apply_opacity()
	set_process(front_opacity != _target_opacity())


func get_art_rect() -> Rect2:
	var reference := _back_texture if _back_texture != null else _front_texture
	if reference == null:
		return super()
	var size := reference.get_size() / BuildingArt.LAYER_SCALE
	var bottom_centre := DepthOrder.art_origin(footprint) + art_offset
	return Rect2(bottom_centre - Vector2(size.x / 2.0, size.y), size)


func contains_point(world_position: Vector2) -> bool:
	if not is_layered():
		return super(world_position)
	var local := world_position - position
	if Geometry2D.is_point_in_polygon(local, DepthOrder.local_polygon(footprint)):
		return true
	var rect := get_art_rect()
	if _front_texture == null or not rect.has_point(local):
		return false
	return _is_opaque_in(_front_texture, Vector2i((local - rect.position) * BuildingArt.LAYER_SCALE))


func _add_strips(layer: Texture2D, rect: Rect2, is_front: bool) -> Array[Sprite2D]:
	var strips := LayerStrips.build(
		layer, get_art_rect(), LayerStrips.corners(rect, footprint), is_front
	)
	for strip in strips:
		add_child(strip)
	return strips


func _target_opacity() -> float:
	return REVEALED_OPACITY if is_revealed else 1.0


func _apply_opacity() -> void:
	for strip in _front_strips:
		strip.modulate.a = front_opacity if construction_stage == NO_CONSTRUCTION or level > 0 else 1.0


func get_scaffold_rect() -> Rect2:
	if scaffold_texture == null:
		return Rect2()
	var width := (footprint.x + footprint.y) * GridProjection.HALF_TILE.x
	var size := scaffold_texture.get_size() * (width / scaffold_texture.get_width())
	var bottom_centre := DepthOrder.art_origin(footprint)
	return Rect2(bottom_centre - Vector2(size.x / 2.0, size.y), size)


func _draw() -> void:
	if is_layered():
		return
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
