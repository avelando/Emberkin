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
@export var service_capacity_per_worker: int = 0
@export var service_reach_cells: int = 0
@export var evolution_seconds: int = 0
@export var required_foods: Array[StringName] = []
@export var required_services: Array[StringName] = []
@export var required_comfort_permille: int = 0
@export var requires_winter_clothes: bool = false
@export var texture: Texture2D
@export var art_path: String
@export var door_point: Vector2
@export var work_points: Array[Vector2] = []
@export var rest_points: Array[Dictionary] = []
