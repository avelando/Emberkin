class_name RecipeDefinition
extends Resource

@export var id: StringName
@export var name_key: String
@export var inputs: Dictionary[StringName, int] = {}
@export var outputs: Dictionary[StringName, int] = {}
@export var work_seconds: int = 60
@export var requires_mature_tree: bool = false
@export var season_permille: Dictionary[StringName, int] = {}
