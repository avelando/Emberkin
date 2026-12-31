class_name SpotView
extends EntityView

const PATH := "res://assets/world/spot_%s_%s%s.svg"
const FULL := "full"
const PARTIAL := "partial"
const EMPTY := "empty"

var spot_id: int
var kind: StringName
var state := FULL


static func state_of(amount: int, maximum: int) -> String:
	if amount <= 0:
		return EMPTY
	return FULL if amount >= maximum else PARTIAL


static func texture_of(spot_kind: StringName, spot_state: String, is_snowy: bool) -> Texture2D:
	for suffix: String in ["_winter", ""] if is_snowy else [""]:
		var path := PATH % [spot_kind, spot_state, suffix]
		if ResourceLoader.exists(path):
			return load(path)
	return null
