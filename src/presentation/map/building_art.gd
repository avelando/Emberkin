class_name BuildingArt
extends RefCounted

const LAYER_SCALE := 1.25
const PART_SCALE := 1.5
const MARGIN := 8.0
const DATA_PATH := "res://assets/buildings/interiors.json"
const CROPS_PATH := "res://assets/crops.json"
const LEVEL_PATH := "res://assets/buildings/%s/level_%d"
const CARD_ENDING := "_card.svg"
const STAGES: Array[String] = ["lot", "foundation", "frame", "walls"]

static var _data: Dictionary = {}
static var _crops: Dictionary = {}
static var _wrapped: Dictionary[String, WeakRef] = {}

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
	var base := base_path(level, building_id, number)
	if base.is_empty():
		return null
	var art := BuildingArt.new()
	art.back = _fitting(base + "_back", suffix, footprint)
	art.front = _fitting(base + "_front", suffix, footprint)
	if art.back == null or art.front == null:
		return null
	art.front_rect = front_rect_of(building_id, number, footprint)
	return art


static func base_path(
	level: BuildingLevelDefinition, building_id: StringName, number: int
) -> String:
	if level == null:
		return ""
	var declared: Variant = level.get(&"art_path")
	if declared is String and not declared.is_empty():
		return declared
	var own := LEVEL_PATH % [building_id, number]
	if level.texture == null or ResourceLoader.exists(own + "_back.svg"):
		return own
	if level.texture.resource_path.is_empty():
		return ""
	return level.texture.resource_path.get_basename()


static func card_of(
	level: BuildingLevelDefinition, building_id: StringName, number: int
) -> Texture2D:
	var path := base_path(level, building_id, number) + CARD_ENDING
	return load(path) if ResourceLoader.exists(path) else null


static func walls_of(
	level: BuildingLevelDefinition,
	building_id: StringName,
	number: int,
	footprint: Vector2i,
	suffix: String
) -> Texture2D:
	var base := base_path(level, building_id, number)
	return null if base.is_empty() else _fitting(base + "_walls", suffix, footprint)


static func stage_name(stages_consumed: int, stage_count: int) -> String:
	var index := floori(float(stages_consumed) * STAGES.size() / maxi(stage_count, 1))
	return STAGES[clampi(index, 0, STAGES.size() - 1)]


static func texture_at(path: String) -> Texture2D:
	var cached: WeakRef = _wrapped.get(path)
	if cached != null and cached.get_ref() != null:
		return cached.get_ref()
	var source: Texture2D = load(path)
	if _crops.is_empty() and ResourceLoader.exists(CROPS_PATH):
		_crops = (load(CROPS_PATH) as JSON).data
	if not _crops.has(path):
		return source
	var crop: Array = _crops[path]
	var whole := AtlasTexture.new()
	whole.atlas = source
	whole.region = Rect2(Vector2.ZERO, source.get_size())
	whole.margin = Rect2(Vector2(crop[0], crop[1]), Vector2(crop[2], crop[3]) - source.get_size())
	whole.filter_clip = true
	_wrapped[path] = weakref(whole)
	return whole


static func logical_width(footprint: Vector2i) -> float:
	return (footprint.x + footprint.y) * GridProjection.HALF_TILE.x + MARGIN * 2.0


static func fences_of(
	building_id: StringName, number: int, footprint: Vector2i
) -> Array[Vector4]:
	var runs: Array[Vector4] = []
	var entry := _entry_of(building_id, number, footprint)
	for run: Array in entry.get("fences", []):
		runs.append(Vector4(run[0], run[1], run[2], run[3]))
	return runs


static func gate_of(building_id: StringName, number: int, footprint: Vector2i) -> Vector2:
	var fences := fences_of(building_id, number, footprint)
	for first in fences:
		for second in fences:
			var is_front := is_equal_approx(first.w, second.y) and is_equal_approx(first.y, first.w)
			if first != second and is_front and first.z > second.x:
				return Vector2((first.z + second.x) / 2.0, first.w)
	return Vector2.ZERO


static func animals_of(
	building_id: StringName, number: int, footprint: Vector2i
) -> Array[Array]:
	var animals: Array[Array] = []
	for entry: Array in _entry_of(building_id, number, footprint).get("animals", []):
		animals.append([Vector2(entry[0], entry[1]), StringName(entry[2])])
	return animals


static func _entry_of(building_id: StringName, number: int, footprint: Vector2i) -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(DATA_PATH):
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	var entry: Dictionary = _data.get(String(building_id), {}).get(str(number), {})
	if entry.get("footprint", []) != [float(footprint.x), float(footprint.y)]:
		return {}
	return entry


static func front_rect_of(building_id: StringName, number: int, footprint: Vector2i) -> Rect2:
	var rect: Array = _entry_of(building_id, number, footprint).get("front_rect", [])
	if rect.size() != 4:
		return Rect2(Vector2.ZERO, footprint)
	return Rect2(rect[0], rect[1], rect[2], rect[3])


static func _fitting(path: String, suffix: String, footprint: Vector2i) -> Texture2D:
	for ending: String in [suffix, ""]:
		var full := path + ending + ".svg"
		if not ResourceLoader.exists(full):
			continue
		var texture := texture_at(full)
		if is_equal_approx(texture.get_width(), logical_width(footprint) * LAYER_SCALE):
			return texture
		return null
	return null
