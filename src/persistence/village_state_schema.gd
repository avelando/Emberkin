class_name VillageStateSchema
extends RefCounted

enum Kind {
	INTEGER,
	WIDE_INTEGER,
	FLAG,
	TEXT,
	NAME,
	CELL,
	COUNTS,
	ENTITY_LIST,
	OPTIONAL_ENTITY,
}

const MAXIMUM_EXACT_INTEGER := 9007199254740991
const PERMILLE := 1000

const VILLAGE := &"VillageState"
const VILLAGER := &"VillagerState"
const BUILDING := &"BuildingState"
const CONSTRUCTION := &"ConstructionState"
const TREE := &"TreeState"
const SPOT := &"SpotState"
const CARGO := &"CargoState"
const ROAD := &"RoadState"

const NATURAL := [Kind.INTEGER, 0, MAXIMUM_EXACT_INTEGER]
const POSITIVE := [Kind.INTEGER, 1, MAXIMUM_EXACT_INTEGER]
const OPTIONAL_REFERENCE := [Kind.INTEGER, -1, MAXIMUM_EXACT_INTEGER]

const FIELDS := {
	VILLAGE: {
		&"random_seed": [Kind.WIDE_INTEGER],
		&"random_state": [Kind.WIDE_INTEGER],
		&"elapsed_ms": NATURAL,
		&"season_index": NATURAL,
		&"season_elapsed_ms": NATURAL,
		&"year": POSITIVE,
		&"consumption_elapsed_ms": NATURAL,
		&"arrival_elapsed_ms": NATURAL,
		&"hunger_permille": [Kind.INTEGER, 0, PERMILLE],
		&"cold_permille": [Kind.INTEGER, 0, PERMILLE],
		&"next_villager_id": POSITIVE,
		&"next_building_id": POSITIVE,
		&"next_construction_sequence": POSITIVE,
		&"amounts": [Kind.COUNTS],
		&"reserved": [Kind.COUNTS],
		&"protected_stock": [Kind.COUNTS],
		&"overflow_allowance": [Kind.COUNTS],
		&"last_meal": [Kind.COUNTS],
		&"villagers": [Kind.ENTITY_LIST, VILLAGER],
		&"buildings": [Kind.ENTITY_LIST, BUILDING],
		&"trees": [Kind.ENTITY_LIST, TREE],
		&"spots": [Kind.ENTITY_LIST, SPOT],
		&"next_cargo_id": POSITIVE,
		&"road_credit": [Kind.COUNTS],
		&"cargo": [Kind.ENTITY_LIST, CARGO],
		&"roads": [Kind.ENTITY_LIST, ROAD],
	},
	CARGO: {
		&"id": POSITIVE,
		&"from_building_id": OPTIONAL_REFERENCE,
		&"to_building_id": OPTIONAL_REFERENCE,
		&"resource_id": [Kind.NAME],
		&"amount": POSITIVE,
		&"departure_ms": NATURAL,
		&"arrival_ms": NATURAL,
	},
	ROAD: {
		&"cell": [Kind.CELL],
		&"road_id": [Kind.NAME],
	},
	VILLAGER: {
		&"id": POSITIVE,
		&"given_name": [Kind.TEXT],
		&"appearance": [Kind.COUNTS],
		&"profession_id": [Kind.NAME],
		&"workplace_id": OPTIONAL_REFERENCE,
		&"home_id": OPTIONAL_REFERENCE,
		&"has_winter_clothes": [Kind.FLAG],
	},
	BUILDING: {
		&"id": POSITIVE,
		&"definition_id": [Kind.NAME],
		&"cell": [Kind.CELL],
		&"level": NATURAL,
		&"is_enabled": [Kind.FLAG],
		&"selected_recipe_id": [Kind.NAME],
		&"active_recipe_id": [Kind.NAME],
		&"work_done": NATURAL,
		&"target_tree_id": OPTIONAL_REFERENCE,
		&"block_reason": [Kind.INTEGER, 0, BuildingState.BlockReason.OUT_OF_SEASON],
		&"construction": [Kind.OPTIONAL_ENTITY, CONSTRUCTION],
		&"last_meal": [Kind.COUNTS],
		&"evolution_ms": NATURAL,
	},
	CONSTRUCTION: {
		&"sequence": POSITIVE,
		&"target_level": POSITIVE,
		&"work_done": NATURAL,
		&"work_required": NATURAL,
		&"stages_consumed": NATURAL,
		&"cost": [Kind.COUNTS],
		&"reserved": [Kind.COUNTS],
		&"is_active": [Kind.FLAG],
	},
	SPOT: {
		&"id": POSITIVE,
		&"kind": [Kind.NAME],
		&"cell": [Kind.CELL],
		&"amount": NATURAL,
		&"updated_ms": NATURAL,
	},
	TREE: {
		&"id": NATURAL,
		&"cell": [Kind.CELL],
		&"tree_kind": [Kind.NAME],
		&"growth_done": NATURAL,
		&"growth_required": NATURAL,
		&"reserved_by": OPTIONAL_REFERENCE,
	},
}


static func create_entity(entity: StringName) -> RefCounted:
	match entity:
		VILLAGE:
			return VillageState.new()
		VILLAGER:
			return VillagerState.new()
		BUILDING:
			return BuildingState.new()
		CONSTRUCTION:
			return ConstructionState.new()
		TREE:
			return TreeState.new()
		SPOT:
			return SpotState.new()
		CARGO:
			return CargoState.new()
		ROAD:
			return RoadState.new()
	return null
