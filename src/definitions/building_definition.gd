class_name BuildingDefinition
extends Resource

@export var id: StringName
@export var name_key: String
@export var category: StringName
@export var footprint: Vector2i = Vector2i(2, 2)
@export var profession_id: StringName
@export var builder_slots: int = 2
@export var max_count: int = 0
@export var is_buildable: bool = true
@export var is_demolishable: bool = true
@export var keeps_one: bool = false
@export var evolves_automatically: bool = false
@export var required_terrain: StringName
@export var service_id: StringName
@export var levels: Array[BuildingLevelDefinition] = []


func get_level(level: int) -> BuildingLevelDefinition:
	if level < 1 or level > levels.size():
		return null
	return levels[level - 1]


func get_max_level() -> int:
	return levels.size()
