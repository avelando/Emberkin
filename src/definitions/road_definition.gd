class_name RoadDefinition
extends Resource

@export var id: StringName
@export var name_key: String
@export var speed_permille: int = 1000
@export var cost: Dictionary[StringName, int] = {}
@export var cells_per_cost: int = 1
@export var required_building_levels: Dictionary[StringName, int] = {}
