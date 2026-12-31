class_name VillagerSettings
extends Resource

const DEFAULT_SLEEPING_SCALE := 0.54

@export_group("Appearance")
@export var villager_scale := 0.7
@export var headwear_level := 2
@export var sleeping_scale := DEFAULT_SLEEPING_SCALE
@export var blanket_colors: Array[Color] = [
	Color("#8fb8d8"), Color("#e59aa6"), Color("#a7cf8c"), Color("#c3a6e0"), Color("#f0c27a"),
]

@export_group("Movement")
@export var walk_speed := 1.2
@export var corner_radius := 0.3
@export var path_clearance := 0.18

@export_group("Budget")
@export var decisions_per_frame := 4
@export var paths_per_frame := 4
@export var culling_interval := 0.25
@export var culling_margin := 160.0
@export var far_zoom := 0.3
@export var far_pose_interval := 0.25
@export var path_cache_limit := 600

@export_group("Recovery")
@export var stall_seconds := 3.0
@export var replans_before_relocation := 2
@export var fade_seconds := 0.6
@export var time_jump_ms := 60_000

@export_group("Work")
@export var work_seconds := Vector2(12.0, 22.0)
@export var roaming_work_seconds := Vector2(5.0, 9.0)
@export var chop_seconds := Vector2(14.0, 20.0)
@export var deposit_seconds := 0.8
@export var haulers_per_delivery := 2
@export var retry_seconds := 1.0

@export_group("Leisure")
@export var stroll_weight := 4.0
@export var chat_weight := 3.0
@export var fire_weight := 2.0
@export var rest_weight := 2.0
@export var cold_fire_bonus := 5.0
@export var stroll_pause_seconds := Vector2(1.0, 3.0)
@export var stroll_radius := 8
@export var village_stroll_chance := 0.3
@export var fire_capacity := 7
@export var fire_reach := 3
@export var leisure_seconds := Vector2(7.0, 14.0)
@export var rest_seconds := Vector2(12.0, 24.0)
@export var sleep_seconds := Vector2(25.0, 50.0)
@export var chat_seconds := Vector2(6.0, 11.0)
@export var chat_wait_seconds := 12.0
@export var chat_partner_radius := 8
@export var wave_seconds := 1.6

@export_group("Mood")
@export var cold_reaction_permille := 100
@export var hunger_reaction_permille := 100
@export var mood_period_seconds := 7.0
@export var mood_reaction_seconds := 2.5
@export var sad_hunger_permille := 600
@export var surprise_seconds := 0.5
