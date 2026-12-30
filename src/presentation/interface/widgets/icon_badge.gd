class_name IconBadge
extends Control

const INITIAL_SCALE := 0.55
const RIM := 2.0

var icon: Texture2D
var initial: String = ""
var color: Color = UiPalette.WOOD


func _init(diameter: int = UiMetrics.BADGE) -> void:
	custom_minimum_size = Vector2(diameter, diameter)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_identity(display_name: String, texture: Texture2D, badge_color: Color) -> void:
	var letter := display_name.left(1).to_upper()
	if letter == initial and texture == icon and badge_color == color:
		return
	initial = letter
	icon = texture
	color = badge_color
	queue_redraw()


func _draw() -> void:
	var side := minf(size.x, size.y)
	var center := size / 2.0
	if icon != null:
		draw_texture_rect(icon, Rect2(center - Vector2(side, side) / 2.0, Vector2(side, side)), false)
		return
	draw_circle(center, side / 2.0, color.darkened(0.3), true, -1.0, true)
	draw_circle(center, side / 2.0 - RIM, color, true, -1.0, true)
	var font := get_theme_default_font()
	var font_size := int(side * INITIAL_SCALE)
	var baseline := center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	draw_string(font, Vector2(center.x - side / 2.0, baseline), initial, HORIZONTAL_ALIGNMENT_CENTER, side, font_size, UiPalette.CREAM)
