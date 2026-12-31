class_name VillageState
extends RefCounted

var random_seed: int
var random_state: int
var elapsed_ms: int
var season_index: int
var season_elapsed_ms: int
var year: int = 1
var consumption_elapsed_ms: int
var arrival_elapsed_ms: int
var hunger_permille: int
var cold_permille: int
var next_villager_id: int = 1
var next_building_id: int = 1
var next_construction_sequence: int = 1
var next_cargo_id: int = 1
var road_credit: Dictionary[StringName, int] = {}
var amounts: Dictionary[StringName, int] = {}
var reserved: Dictionary[StringName, int] = {}
var protected_stock: Dictionary[StringName, int] = {}
var overflow_allowance: Dictionary[StringName, int] = {}
var last_meal: Dictionary[StringName, int] = {}
var villagers: Array[VillagerState] = []
var buildings: Array[BuildingState] = []
var trees: Array[TreeState] = []
var spots: Array[SpotState] = []
var cargo: Array[CargoState] = []
var roads: Array[RoadState] = []


func find_villager(id: int) -> VillagerState:
	for villager in villagers:
		if villager.id == id:
			return villager
	return null


func find_spot(id: int) -> SpotState:
	for spot in spots:
		if spot.id == id:
			return spot
	return null


func find_building(id: int) -> BuildingState:
	for building in buildings:
		if building.id == id:
			return building
	return null
