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
var is_distant := false

var _back_texture: Texture2D
var _front_texture: Texture2D
var _front_rect := Rect2()
var _back_strips: Array[Sprite2D] = []
var _front_strips: Array[Sprite2D] = []
var _scaffold_parts: Array[Sprite2D] = []
var _stage_parts: Array[Sprite2D] = []
var _stage := ""
var _scaffold_key := ""
var _fence_parts: Array[Sprite2D] = []
var _fence_key := ""
var _animal_key := ""
var _animals: Array[Sprite2D] = []


func _ready() -> void:
	set_process(front_opacity != _target_opacity())


func _process(delta: float) -> void:
	advance_fade(delta)


func show_layers(back: Texture2D, front: Texture2D, front_rect: Rect2) -> void:
	_clear_parts(_stage_parts)
	_stage = ""
	if back == _back_texture and front == _front_texture and front_rect == _front_rect:
		y_sort_enabled = is_layered()
		return
	_opacity_masks.clear()
	_back_texture = back
	_front_texture = front
	_front_rect = front_rect
	_slice()
	_apply_opacity()
	queue_redraw()


func set_distant(distant: bool) -> void:
	if is_distant == distant:
		return
	is_distant = distant
	_slice()
	_apply_opacity()


func get_back_strips() -> Array[Sprite2D]:
	return _back_strips


func _slice() -> void:
	for strip in _back_strips + _front_strips:
		remove_child(strip)
		strip.queue_free()
	_back_strips.clear()
	_front_strips.clear()
	y_sort_enabled = is_layered()
	if _back_texture != null:
		_back_strips = _add_strips(_back_texture, Rect2(Vector2.ZERO, footprint), false)
	if _front_texture != null:
		_front_strips = _add_strips(_front_texture, _front_rect, true)


func show_stage(stage: String, winter: bool) -> void:
	show_layers(null, null, Rect2())
	_stage = stage
	y_sort_enabled = true
	_stage_parts = _add_parts(StagePlan.compose(stage, footprint, winter))
	queue_redraw()


func show_scaffold(is_shown: bool, winter: bool) -> void:
	var key := "%s%s" % [footprint, winter] if is_shown and is_layered() else ""
	if key == _scaffold_key:
		return
	_scaffold_key = key
	_clear_parts(_scaffold_parts)
	if not key.is_empty():
		_scaffold_parts = _add_parts(StagePlan.compose("scaffold", footprint, winter))


func show_fence(runs: Array[Vector4], winter: bool) -> void:
	var key := "%s%s" % [runs, winter] if is_layered() and not runs.is_empty() else ""
	if key == _fence_key:
		return
	_fence_key = key
	_clear_parts(_fence_parts)
	if not key.is_empty():
		_fence_parts = _add_parts(StagePlan.fence(runs, winter))


func show_animals(animals: Array[Array]) -> void:
	var key := str(animals) if is_layered() and not animals.is_empty() else ""
	if key == _animal_key:
		return
	_animal_key = key
	_clear_parts(_animals)
	if key.is_empty():
		return
	var centre := GridProjection.grid_to_screen(Vector2(footprint) / 2.0)
	for index in animals.size():
		var animal := PastureAnimal.new()
		var spot := GridProjection.grid_to_screen(animals[index][0]) - centre
		animal.setup(animals[index][1], spot, index % 2 == 1, index * 1.7)
		add_child(animal)
		_animals.append(animal)


func get_animals() -> Array[Sprite2D]:
	return _animals


func get_fence_parts() -> Array[Sprite2D]:
	return _fence_parts


func get_stage() -> String:
	return _stage


func get_stage_parts() -> Array[Sprite2D]:
	return _stage_parts


func get_scaffold_parts() -> Array[Sprite2D]:
	return _scaffold_parts


func is_layered() -> bool:
	return _back_texture != null or _front_texture != null or not _stage.is_empty()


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
		layer, get_art_rect(), LayerStrips.corners(rect, footprint), is_front,
		INF if is_distant else LayerStrips.STRIP_WIDTH
	)
	for strip in strips:
		add_child(strip)
	return strips


func _add_parts(plans: Array[StagePlan]) -> Array[Sprite2D]:
	var centre := GridProjection.grid_to_screen(Vector2(footprint) / 2.0)
	var whole := LayerStrips.corners(Rect2(Vector2.ZERO, footprint), footprint)
	var backmost := INF
	for point in whole:
		backmost = minf(backmost, point.y)
	var sprites: Array[Sprite2D] = []
	for plan in plans:
		var spot := GridProjection.grid_to_screen(plan.at) - centre
		var depth := backmost
		if plan.is_front:
			depth = (GridProjection.grid_to_screen(plan.at + plan.sort_offset) - centre).y
		var size := plan.scale / BuildingArt.PART_SCALE
		var sprite := Sprite2D.new()
		sprite.texture = plan.texture
		sprite.centered = false
		sprite.scale = Vector2(-size if plan.is_mirrored else size, size)
		sprite.position = Vector2(spot.x, depth)
		sprite.offset = (
			StagePlan.ORIGIN * BuildingArt.PART_SCALE
			+ Vector2(0.0, (spot.y - plan.lift - depth) / size)
		)
		add_child(sprite)
		sprites.append(sprite)
	return sprites


func _clear_parts(sprites: Array[Sprite2D]) -> void:
	for sprite in sprites:
		remove_child(sprite)
		sprite.queue_free()
	sprites.clear()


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
