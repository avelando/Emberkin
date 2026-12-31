class_name VillagerAppearance
extends Resource

const SKIN := &"skin"
const HAIR := &"hair"
const HAIR_COLOR := &"hair_color"
const BODY := &"body"
const EYES := &"eyes"
const EYE_COLOR := &"eye_color"
const MOUTH := &"mouth"
const ACCESSORY := &"accessory"
const CLOTHES := &"clothes"

@export_group("Variants")
@export var skin_tones: PackedColorArray = []
@export var hair_colors: PackedColorArray = []
@export var eye_colors: PackedColorArray = []
@export var hair_styles: Array[StringName] = []
@export var eye_styles: Array[StringName] = []
@export var mouth_styles: Array[StringName] = []
@export var accessories: Array[VillagerAccessory] = []
@export var clothes: Array[StringName] = []
@export var winter_coats: Dictionary[StringName, Color] = {}
@export var winter_scarves: Dictionary[StringName, Color] = {}
@export var winter_hats: Dictionary[StringName, Color] = {}
@export var body_scales: PackedFloat32Array = []
@export var styles: VillagerStyleCatalog

@export_group("Rules")
@export var expressions: Array[VillagerExpression] = []
@export var default_outfit: StringName = &"everyday"
@export var brow_shade := 0.5
@export var brow_lift := 0.3
@export var brow_dark_limit := 0.06
@export var brow_opacity := 0.75
@export var lip_accent := Color(1.0, 0.68, 0.64)
@export var lid_accent_lift := 0.6
@export var accent_fade_from := 0.62
@export var accent_full_at := 0.34
@export var slots_hidden_by_hat: Array[StringName] = []
@export var slots_hidden_by_winter: Array[StringName] = []
@export var tool_aliases: Dictionary[StringName, StringName] = {}
@export var work_styles: Dictionary[StringName, StringName] = {}


func look_of(appearance: Dictionary[StringName, int], seed_value: int = 0) -> VillagerLook:
	var look := VillagerLook.new()
	look.skin = skin_of(appearance, seed_value)
	look.hair_style = hair_style_of(appearance, seed_value)
	look.hair_color = hair_color_of(appearance, seed_value)
	look.eyes = eyes_of(appearance, seed_value)
	look.eye_color = eye_color_of(appearance, seed_value)
	look.mouth = mouth_of(appearance, seed_value)
	look.accessory = accessory_of(appearance, seed_value)
	return look


func skin_of(appearance: Dictionary[StringName, int], seed_value: int = 0) -> Color:
	if skin_tones.is_empty():
		return Color.WHITE
	return skin_tones[_index(appearance, SKIN, skin_tones.size(), seed_value)]


func hair_color_of(appearance: Dictionary[StringName, int], seed_value: int = 0) -> Color:
	if hair_colors.is_empty():
		return Color.WHITE
	return hair_colors[_index(appearance, HAIR_COLOR, hair_colors.size(), seed_value)]


func eye_color_of(appearance: Dictionary[StringName, int], seed_value: int = 0) -> Color:
	if eye_colors.is_empty():
		return Color.WHITE
	return eye_colors[_index(appearance, EYE_COLOR, eye_colors.size(), seed_value)]


func hair_style_of(appearance: Dictionary[StringName, int], seed_value: int = 0) -> StringName:
	return _pick(hair_styles, appearance, HAIR, seed_value, &"short")


func eyes_of(appearance: Dictionary[StringName, int], seed_value: int = 0) -> StringName:
	return _pick(eye_styles, appearance, EYES, seed_value, &"round")


func mouth_of(appearance: Dictionary[StringName, int], seed_value: int = 0) -> StringName:
	return _pick(mouth_styles, appearance, MOUTH, seed_value, &"smile")


func clothes_of(appearance: Dictionary[StringName, int], seed_value: int = 0) -> StringName:
	return _pick(clothes, appearance, CLOTHES, seed_value, default_outfit)


func accessory_of(appearance: Dictionary[StringName, int], seed_value: int = 0) -> VillagerAccessory:
	var index := posmod(appearance.get(ACCESSORY, 0), accessories.size() + 1)
	if index == 0:
		return null
	var accessory := accessories[index - 1]
	if accessory.excluded_hair.has(hair_style_of(appearance, seed_value)):
		return null
	return accessory


func brow_color_of(hair_color: Color) -> Color:
	var color := hair_color.darkened(brow_shade)
	if hair_color.get_luminance() < brow_dark_limit * 4.0:
		color = hair_color.lightened(brow_lift)
	return Color(color, brow_opacity)


func lip_accent_of(skin: Color) -> Color:
	return Color(lip_accent, _accent_strength(skin))


func lid_accent_of(skin: Color) -> Color:
	return Color(skin.lightened(lid_accent_lift), _accent_strength(skin))


func _accent_strength(skin: Color) -> float:
	return clampf(inverse_lerp(accent_fade_from, accent_full_at, skin.get_luminance()), 0.0, 1.0)


func winter_coat_of(outfit: StringName) -> Color:
	return winter_coats.get(outfit, winter_coats.get(default_outfit, Color.WHITE))


func winter_scarf_of(outfit: StringName) -> Color:
	return winter_scarves.get(outfit, winter_scarves.get(default_outfit, Color.WHITE))


func winter_hat_of(outfit: StringName) -> Color:
	return winter_hats.get(outfit, winter_hats.get(default_outfit, Color.WHITE))


func body_scale_of(appearance: Dictionary[StringName, int], seed_value: int = 0) -> float:
	if body_scales.is_empty():
		return 1.0
	return body_scales[_index(appearance, BODY, body_scales.size(), seed_value)]


func expression_of(id: StringName) -> VillagerExpression:
	for expression in expressions:
		if expression.id == id:
			return expression
	return null


func tool_art_of(tool_id: StringName) -> StringName:
	return tool_aliases.get(tool_id, tool_id)


func work_style_of(tool_art: StringName) -> StringName:
	return work_styles.get(tool_art, &"stitch")


func _pick(options: Array[StringName], appearance: Dictionary[StringName, int], feature: StringName, seed_value: int, fallback: StringName) -> StringName:
	if options.is_empty():
		return fallback
	return options[_index(appearance, feature, options.size(), seed_value)]


func _index(appearance: Dictionary[StringName, int], feature: StringName, count: int, seed_value: int) -> int:
	if appearance.has(feature):
		return posmod(appearance[feature], count)
	if seed_value == 0:
		return 0
	var roll := ("%s:%d" % [feature, seed_value]).hash()
	var basic := styles.basic_of(feature) if styles != null else PackedInt32Array()
	if basic.is_empty():
		return posmod(roll, count)
	return posmod(basic[posmod(roll, basic.size())], count)
