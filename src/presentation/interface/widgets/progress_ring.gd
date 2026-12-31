class_name ProgressRing
extends Control

const THICKNESS := 14.0
const SEGMENTS := 48

var value: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(UiMetrics.RING_SIZE, UiMetrics.RING_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_value(ratio: float) -> void:
	var clamped := clampf(ratio, 0.0, 1.0)
	if is_equal_approx(clamped, value):
		return
	value = clamped
	queue_redraw()


func get_percent_text() -> String:
	return "%d%%" % floori(value * 100.0)


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - THICKNESS / 2.0 - 2.0
	draw_arc(center, radius, 0.0, TAU, SEGMENTS, UiPalette.CREAM_SHADE, THICKNESS, true)
	if value > 0.0:
		draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * value, SEGMENTS, UiPalette.EMBER, THICKNESS, true)
	var font := get_theme_default_font()
	var font_size := EmberTheme.HEADING_SIZE
	var baseline := center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	draw_string(font, Vector2(0, baseline), get_percent_text(), HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, UiPalette.OUTLINE)
