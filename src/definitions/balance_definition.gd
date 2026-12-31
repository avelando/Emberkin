class_name BalanceDefinition
extends Resource

@export var haul_milliseconds_per_cell: int = 1000
@export var haul_rounding_milliseconds: int = 1000
@export var haul_through_building_permille: int = 3000
@export var initial_population: int = 15
@export var camp_capacity: int = 15
@export var max_population: int = 120
@export var consumption_interval_seconds: int = 60
@export var arrival_interval_seconds: int = 180
@export var arrival_minimum_food_per_villager: int = 3
@export var arrival_minimum_comfort_permille: int = 600
@export var hunger_step_permille: int = 50
@export var cold_step_permille: int = 40
@export var recovery_step_permille: int = 100
@export var hunger_productivity_penalty_permille: int = 400
@export var cold_productivity_penalty_permille: int = 300
@export var minimum_productivity_permille: int = 400
@export var winter_clothes_wear_out_permille: int = 250
@export var base_concurrent_constructions: int = 1
@export var construction_stages: int = 4
@export var consumed_material_refund_permille: int = 500
@export var demolition_refund_permille: int = 400
@export var tree_growth_seconds: int = 480
@export var season_warning_seconds: int = 300
@export var offline_limit_seconds: int = 28800
@export var autosave_interval_seconds: int = 30
@export var villager_names: PackedStringArray = []
@export var appearance_variants: Dictionary[StringName, int] = {}
