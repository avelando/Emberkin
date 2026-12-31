class_name SafeAreaContainer
extends MarginContainer

const SIDES: Array[StringName] = [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	get_viewport().size_changed.connect(refresh_safe_area)
	refresh_safe_area()


func refresh_safe_area() -> void:
	var insets := Vector4.ZERO
	if OS.has_feature("mobile"):
		insets = compute_insets(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), get_viewport_rect().size)
	apply_insets(insets)


func right_margin() -> int:
	return get_theme_constant(&"margin_right")


func apply_insets(insets: Vector4) -> void:
	for index in SIDES.size():
		add_theme_constant_override(SIDES[index], UiMetrics.SCREEN_MARGIN + ceili(insets[index]))


static func compute_insets(safe_area: Rect2i, window_size: Vector2i, viewport_size: Vector2) -> Vector4:
	if window_size.x <= 0 or window_size.y <= 0 or safe_area.size.x <= 0 or safe_area.size.y <= 0:
		return Vector4.ZERO
	var ratio := viewport_size / Vector2(window_size)
	var left := maxi(0, safe_area.position.x)
	var top := maxi(0, safe_area.position.y)
	var right := maxi(0, window_size.x - safe_area.end.x)
	var bottom := maxi(0, window_size.y - safe_area.end.y)
	return Vector4(left * ratio.x, top * ratio.y, right * ratio.x, bottom * ratio.y)
