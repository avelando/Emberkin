class_name BuildingArt
extends RefCounted

const LAYER_SCALE := 1.5
const MARGIN := 8.0
const DATA_PATH := "res://assets/buildings/interiors.json"
const STAGE_PATH := "res://assets/world/stage_%d_%s%s.svg"
const SCAFFOLD_PATH := "res://assets/world/scaffold_%d%s.svg"
const STAGES: Array[String] = ["lot", "foundation", "frame", "walls"]

static var _data: Dictionary = {}

var back: Texture2D
var front: Texture2D
var front_rect := Rect2()


static func layers_of(
	level: BuildingLevelDefinition,
	building_id: StringName,
	number: int,
	footprint: Vector2i,
	suffix: String
) -> BuildingArt:
	var base := base_path(level)
	if base.is_empty():
		return null
	var art := BuildingArt.new()
	art.back = _fitting(base + "_back", suffix, footprint)
	art.front = _fitting(base + "_front", suffix, footprint)
	if art.back == null or art.front == null:
		return null
	art.front_rect = front_rect_of(building_id, number, footprint)
	return art


static func base_path(level: BuildingLevelDefinition) -> String:
	if level == null:
		return ""
	var declared: Variant = level.get(&"art_path")
	if declared is String and not declared.is_empty():
		return declared
	if level.texture == null or level.texture.resource_path.is_empty():
		return ""
	return level.texture.resource_path.get_basename()


static func walls_of(
	level: BuildingLevelDefinition, footprint: Vector2i, suffix: String
) -> Texture2D:
	var base := base_path(level)
	return null if base.is_empty() else _fitting(base + "_walls", suffix, footprint)


static func stage_name(stages_consumed: int, stage_count: int) -> String:
	var index := floori(float(stages_consumed) * STAGES.size() / maxi(stage_count, 1))
	return STAGES[clampi(index, 0, STAGES.size() - 1)]


static func stage_texture(footprint: Vector2i, stage: String, suffix: String) -> Texture2D:
	for ending: String in [suffix, ""]:
		var path := STAGE_PATH % [footprint.x, stage, ending]
		if ResourceLoader.exists(path):
			return load(path)
	return null


static func scaffold_texture(footprint: Vector2i, suffix: String) -> Texture2D:
	for ending: String in [suffix, ""]:
		var path := SCAFFOLD_PATH % [footprint.x, ending]
		if ResourceLoader.exists(path):
			return load(path)
	return null


static func logical_width(footprint: Vector2i) -> float:
	return (footprint.x + footprint.y) * GridProjection.HALF_TILE.x + MARGIN * 2.0


static func front_rect_of(building_id: StringName, number: int, footprint: Vector2i) -> Rect2:
	if _data.is_empty() and FileAccess.file_exists(DATA_PATH):
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	var entry: Dictionary = _data.get(String(building_id), {}).get(str(number), {})
	var rect: Array = entry.get("front_rect", [])
	if rect.size() != 4 or entry["footprint"] != [float(footprint.x), float(footprint.y)]:
		return Rect2(Vector2.ZERO, footprint)
	return Rect2(rect[0], rect[1], rect[2], rect[3])


static func _fitting(path: String, suffix: String, footprint: Vector2i) -> Texture2D:
	for ending: String in [suffix, ""]:
		var full := path + ending + ".svg"
		if not ResourceLoader.exists(full):
			continue
		var texture: Texture2D = load(full)
		if is_equal_approx(texture.get_width(), logical_width(footprint) * LAYER_SCALE):
			return texture
		return null
	return null
