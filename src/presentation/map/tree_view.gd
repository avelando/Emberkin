class_name TreeView
extends EntityView

const STUMP_UNTIL_RATIO := 0.15
const YOUNG_SCALE := 0.62
const SIZE_VARIATIONS: Array[float] = [0.86, 1.0, 0.92, 1.06, 0.96]

enum Growth {
	STUMP,
	SAPLING,
	YOUNG,
	MATURE,
}

var tree_id: int
var growth := Growth.MATURE
var trunk_texture: Texture2D
var canopy_texture: Texture2D
var snow_texture: Texture2D
var foliage := Color.WHITE
var style: TreeStyle
var is_snowy := false
var layer_scale := 1.0


static func growth_of(tree: TreeState, young_from_ratio: float) -> Growth:
	if tree.is_mature():
		return Growth.MATURE
	var ratio := float(tree.growth_done) / float(tree.growth_required)
	if ratio < STUMP_UNTIL_RATIO:
		return Growth.STUMP
	return Growth.YOUNG if ratio >= young_from_ratio else Growth.SAPLING


func uses_layers() -> bool:
	return growth >= Growth.YOUNG and trunk_texture != null and canopy_texture != null


func _draw() -> void:
	if uses_layers():
		_draw_layers()
		return
	if texture != null:
		super()
		return
	var size_by_growth: float = [0.2, 0.3, 0.55, 0.8][growth]
	_draw_diamond(size_by_growth, fallback_color)


func _draw_layers() -> void:
	var size := art_scale * layer_scale * SIZE_VARIATIONS[tree_id % SIZE_VARIATIONS.size()]
	if growth == Growth.YOUNG:
		size *= YOUNG_SCALE
	var mirror := -1.0 if tree_id % 2 == 1 else 1.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size * mirror, size))
	var base := (DepthOrder.art_origin(footprint) + art_offset) / (art_scale * layer_scale)
	var texture_size := trunk_texture.get_size()
	var origin := base - Vector2(texture_size.x / 2.0, texture_size.y)
	draw_texture(trunk_texture, origin)
	draw_texture(canopy_texture, origin, foliage)
	if is_snowy and snow_texture != null:
		draw_texture(snow_texture, origin)
	draw_set_transform(Vector2.ZERO)
