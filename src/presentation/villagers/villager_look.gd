class_name VillagerLook
extends RefCounted

var skin: Color = Color("#ffd9bd")
var hair_style: StringName = &"short"
var hair_color: Color = Color("#a46e48")
var eyes: StringName = &"round"
var eye_color: Color = Color("#8a5a44")
var mouth: StringName = &"smile"
var accessory: VillagerAccessory


func matches(other: VillagerLook) -> bool:
	return (
		skin == other.skin
		and hair_style == other.hair_style
		and hair_color == other.hair_color
		and eyes == other.eyes
		and eye_color == other.eye_color
		and mouth == other.mouth
		and accessory == other.accessory
	)


func duplicate_look() -> VillagerLook:
	var copy := VillagerLook.new()
	copy.skin = skin
	copy.hair_style = hair_style
	copy.hair_color = hair_color
	copy.eyes = eyes
	copy.eye_color = eye_color
	copy.mouth = mouth
	copy.accessory = accessory
	return copy
