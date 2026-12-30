class_name VillagerAppearance
extends Resource

const SKIN := &"skin"
const HAIR := &"hair"
const HAIR_COLOR := &"hair_color"
const BODY := &"body"

@export var skin_tones: PackedColorArray = []
@export var hair_colors: PackedColorArray = []
@export var hair_styles: Array[StringName] = []
@export var body_scales: PackedFloat32Array = []
@export var default_outfit: StringName = &"everyday"
@export var tool_aliases: Dictionary[StringName, StringName] = {}


func skin_of(appearance: Dictionary[StringName, int]) -> Color:
	if skin_tones.is_empty():
		return Color.WHITE
	return skin_tones[_index(appearance, SKIN, skin_tones.size())]


func hair_color_of(appearance: Dictionary[StringName, int]) -> Color:
	if hair_colors.is_empty():
		return Color.WHITE
	return hair_colors[_index(appearance, HAIR_COLOR, hair_colors.size())]


func hair_style_of(appearance: Dictionary[StringName, int]) -> StringName:
	if hair_styles.is_empty():
		return &"short"
	return hair_styles[_index(appearance, HAIR, hair_styles.size())]


func body_scale_of(appearance: Dictionary[StringName, int]) -> float:
	if body_scales.is_empty():
		return 1.0
	return body_scales[_index(appearance, BODY, body_scales.size())]


func tool_art_of(tool_id: StringName) -> StringName:
	return tool_aliases.get(tool_id, tool_id)


func _index(appearance: Dictionary[StringName, int], feature: StringName, count: int) -> int:
	return posmod(appearance.get(feature, 0), count)
