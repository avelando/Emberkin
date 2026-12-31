class_name EmberTheme
extends Theme

const TITLE := &"TitleLabel"
const HEADING := &"HeadingLabel"
const SMALL := &"SmallLabel"
const VALUE := &"ValueLabel"
const WARNING := &"WarningLabel"
const PRIMARY := &"PrimaryButton"
const DANGER := &"DangerButton"
const CARD := &"CardPanel"
const HUD_CARD := &"HudPanel"
const DRAWER := &"DrawerPanel"
const TOAST := &"ToastPanel"
const DIALOG := &"DialogPanel"
const BUBBLE := &"BubblePanel"
const STAT := &"StatButton"
const CHIP := &"ChipButton"
const TAB := &"TabButton"
const TAB_SELECTED := &"TabSelectedButton"

const BODY_SIZE := 22
const SMALL_SIZE := 22
const HEADING_SIZE := 24
const VALUE_SIZE := 24
const TITLE_SIZE := 30
const RADIUS := 16
const BORDER := 3


func _init() -> void:
	default_font_size = BODY_SIZE
	_build_labels()
	_build_buttons(&"Button", UiPalette.CREAM, UiPalette.WOOD, UiPalette.OUTLINE)
	_add_button_variation(PRIMARY, UiPalette.EMBER_LIGHT, UiPalette.EMBER, UiPalette.OUTLINE)
	_add_button_variation(DANGER, UiPalette.ROOF, UiPalette.WOOD_DARK, UiPalette.CREAM)
	_add_button_variation(TAB, UiPalette.CREAM, UiPalette.CREAM_SHADE.darkened(0.2), UiPalette.OUTLINE)
	_add_button_variation(TAB_SELECTED, UiPalette.EMBER_PALE, UiPalette.OUTLINE, UiPalette.OUTLINE)
	_add_button_variation(STAT, UiPalette.CREAM, UiPalette.CREAM_SHADE, UiPalette.OUTLINE)
	_add_button_variation(CHIP, UiPalette.CREAM, UiPalette.WOOD, UiPalette.OUTLINE)
	_tune_stat_buttons()
	_build_panels()
	_build_progress()
	_build_scroll()
	_build_containers()


func _build_labels() -> void:
	set_color(&"font_color", &"Label", UiPalette.OUTLINE)
	_add_label_variation(TITLE, TITLE_SIZE, UiPalette.OUTLINE)
	_add_label_variation(HEADING, HEADING_SIZE, UiPalette.WOOD_DARK)
	_add_label_variation(SMALL, SMALL_SIZE, UiPalette.WOOD_DARK)
	_add_label_variation(VALUE, VALUE_SIZE, UiPalette.OUTLINE)
	_add_label_variation(WARNING, SMALL_SIZE, UiPalette.ROOF)


func _add_label_variation(variation: StringName, size: int, color: Color) -> void:
	set_type_variation(variation, &"Label")
	set_font_size(&"font_size", variation, size)
	set_color(&"font_color", variation, color)


func _build_buttons(type: StringName, fill: Color, border: Color, text: Color) -> void:
	var normal := _box(fill, border, BORDER)
	normal.border_width_bottom = BORDER * 2
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.08)
	var pressed := _box(fill.darkened(0.12), border, BORDER)
	pressed.content_margin_top += BORDER
	pressed.content_margin_bottom -= BORDER
	var disabled := _box(UiPalette.CREAM_SHADE, UiPalette.STONE, BORDER)
	set_stylebox(&"normal", type, normal)
	set_stylebox(&"hover", type, hover)
	set_stylebox(&"pressed", type, pressed)
	set_stylebox(&"hover_pressed", type, pressed)
	set_stylebox(&"disabled", type, disabled)
	set_stylebox(&"focus", type, StyleBoxEmpty.new())
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		set_color(color_name, type, text)
	set_color(&"font_disabled_color", type, UiPalette.WOOD_DARK.lerp(UiPalette.STONE_DARK, 0.5))


func _add_button_variation(variation: StringName, fill: Color, border: Color, text: Color) -> void:
	set_type_variation(variation, &"Button")
	_build_buttons(variation, fill, border, text)


func _tune_stat_buttons() -> void:
	for type: StringName in [STAT, CHIP, TAB, TAB_SELECTED]:
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			var box := get_stylebox(state, type) as StyleBoxFlat
			box.content_margin_left = 6
			box.content_margin_right = 6
			box.content_margin_top = 6
			box.content_margin_bottom = 6
		set_constant(&"h_separation", type, 6)
		set_font_size(&"font_size", type, SMALL_SIZE)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_shadowed(get_stylebox(state, CHIP) as StyleBoxFlat, 5)
		(get_stylebox(state, TAB_SELECTED) as StyleBoxFlat).border_width_bottom = BORDER * 4
	for color_name: StringName in [&"font_disabled_color"]:
		set_color(color_name, STAT, UiPalette.OUTLINE)


func _build_panels() -> void:
	_add_panel_variation(DRAWER, _shadowed(_box(UiPalette.CREAM, UiPalette.WOOD, BORDER * 2), 10), 18)
	_add_panel_variation(DIALOG, _shadowed(_box(UiPalette.CREAM, UiPalette.WOOD, BORDER * 2), 14), 28)
	_add_panel_variation(CARD, _box(UiPalette.CREAM_SHADE.lerp(UiPalette.CREAM, 0.45), UiPalette.CREAM_SHADE.darkened(0.12), 2), 12)
	_add_panel_variation(HUD_CARD, _shadowed(_box(UiPalette.CREAM, UiPalette.WOOD, BORDER), 5), 12)
	var hud_box := get_stylebox(&"panel", HUD_CARD)
	hud_box.content_margin_top = 6
	hud_box.content_margin_bottom = 6
	_add_panel_variation(BUBBLE, _shadowed(_box(UiPalette.CREAM, UiPalette.OUTLINE, BORDER), 10), 18)
	_add_panel_variation(TOAST, _shadowed(_box(UiPalette.EMBER_PALE, UiPalette.EMBER, BORDER), 6), 12)


func _add_panel_variation(variation: StringName, box: StyleBoxFlat, margin: int) -> void:
	set_type_variation(variation, &"PanelContainer")
	box.set_content_margin_all(margin)
	set_stylebox(&"panel", variation, box)


func _build_progress() -> void:
	var background := _box(UiPalette.CREAM_SHADE, UiPalette.WOOD_LIGHT, 2)
	var fill := _box(UiPalette.EMBER, UiPalette.EMBER, 0)
	for box: StyleBoxFlat in [background, fill]:
		box.set_corner_radius_all(RADIUS / 2)
		box.set_content_margin_all(0)
	set_stylebox(&"background", &"ProgressBar", background)
	set_stylebox(&"fill", &"ProgressBar", fill)


func _build_scroll() -> void:
	var track := _box(UiPalette.CREAM_SHADE, UiPalette.CREAM_SHADE, 0)
	track.set_content_margin_all(4)
	var grabber := _box(UiPalette.WOOD_LIGHT, UiPalette.WOOD_LIGHT, 0)
	grabber.set_content_margin_all(4)
	set_stylebox(&"scroll", &"VScrollBar", track)
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		set_stylebox(state, &"VScrollBar", grabber)


func _build_containers() -> void:
	set_constant(&"separation", &"VBoxContainer", UiMetrics.GAP)
	set_constant(&"separation", &"HBoxContainer", UiMetrics.GAP)
	set_constant(&"h_separation", &"HFlowContainer", UiMetrics.GAP)
	set_constant(&"v_separation", &"HFlowContainer", UiMetrics.GAP)
	set_constant(&"h_separation", &"GridContainer", UiMetrics.LARGE_GAP)
	set_constant(&"v_separation", &"GridContainer", UiMetrics.SMALL_GAP)


func _box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(RADIUS)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


func _shadowed(box: StyleBoxFlat, size: int) -> StyleBoxFlat:
	box.shadow_color = Color(UiPalette.OUTLINE, 0.28)
	box.shadow_size = size
	box.shadow_offset = Vector2(0, size / 2.0)
	return box
