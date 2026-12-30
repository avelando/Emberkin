class_name BuildingLevelDefinition
extends Resource

@export var cost: Dictionary[StringName, int] = {}
@export var construction_work_seconds: int = 60
@export var worker_slots: int = 0
@export var housing_capacity: int = 0
@export var storage_bonus: Dictionary[StringName, int] = {}
@export var productivity_permille: int = 1000
@export var recipe_ids: Array[StringName] = []
@export var firewood_saving_permille: int = 0
@export var concurrent_construction_bonus: int = 0
@export var construction_speed_bonus_permille: int = 0
@export var required_building_levels: Dictionary[StringName, int] = {}
@export var texture: Texture2D
