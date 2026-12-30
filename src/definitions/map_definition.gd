class_name MapDefinition
extends Resource

const WATER: StringName = &"water"
const MOUNTAIN: StringName = &"mountain"
const IMPASSABLE: Array[StringName] = [WATER, MOUNTAIN]

@export var size: Vector2i = Vector2i(28, 28)
@export var campfire_cell: Vector2i = Vector2i(13, 13)
@export var warehouse_cell: Vector2i = Vector2i(16, 12)
@export var stockyard_cell: Vector2i = Vector2i(19, 12)
@export var camp_cells: Array[Vector2i] = []
@export var water_cells: Array[Vector2i] = []
@export var mountain_cells: Array[Vector2i] = []
@export var tree_cells: Array[Vector2i] = []
@export var spot_cells: Dictionary[Vector2i, StringName] = {}


func get_terrain_cells(terrain: StringName) -> Array[Vector2i]:
	match terrain:
		WATER:
			return water_cells
		MOUNTAIN:
			return mountain_cells
	return []


func get_impassable_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for terrain in IMPASSABLE:
		cells.append_array(get_terrain_cells(terrain))
	return cells
