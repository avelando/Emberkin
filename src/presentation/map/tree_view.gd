class_name TreeView
extends EntityView

enum Growth {
	SAPLING,
	YOUNG,
	MATURE,
}

var tree_id: int
var growth := Growth.MATURE


static func growth_of(tree: TreeState, young_from_ratio: float) -> Growth:
	if tree.is_mature():
		return Growth.MATURE
	var ratio := float(tree.growth_done) / float(tree.growth_required)
	return Growth.YOUNG if ratio >= young_from_ratio else Growth.SAPLING


func _draw() -> void:
	if texture != null:
		super()
		return
	var size_by_growth: float = [0.3, 0.55, 0.8][growth]
	_draw_diamond(size_by_growth, fallback_color)
