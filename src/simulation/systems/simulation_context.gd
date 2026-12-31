class_name SimulationContext
extends RefCounted

const WORK_SCALE: int = 1000 * 1000
const PERMILLE: int = 1000
const BUILDER_PROFESSION: StringName = &"builder"
const FOOD: StringName = &"food"
const MATERIAL: StringName = &"material"
const COMFORT: StringName = &"comfort"
const OCCUPANCY: StringName = &"occupancy"
const FIREWOOD: StringName = &"firewood"
const WINTER_CLOTHES: StringName = &"winter_clothes"

var catalog: GameCatalog
var state: VillageState
var pending_events: Array[SimulationEvent] = []
var food_ids: Array[StringName] = []

var _buildings: Dictionary[StringName, BuildingDefinition] = {}
var _recipes: Dictionary[StringName, RecipeDefinition] = {}
var _resources: Dictionary[StringName, ResourceDefinition] = {}


func _init(game_catalog: GameCatalog, village_state: VillageState) -> void:
	catalog = game_catalog
	state = village_state
	for building in catalog.buildings:
		_buildings[building.id] = building
	for recipe in catalog.recipes:
		_recipes[recipe.id] = recipe
	for resource in catalog.resources:
		_resources[resource.id] = resource
	for resource in catalog.get_resources_in(FOOD):
		food_ids.append(resource.id)


func raise_event(kind: SimulationEvent.Kind, details: Dictionary = {}) -> void:
	pending_events.append(SimulationEvent.create(kind, state.elapsed_ms, details))


func get_level_definition(building: BuildingState) -> BuildingLevelDefinition:
	return _buildings[building.definition_id].levels[building.level - 1]


func get_building_definition(definition_id: StringName) -> BuildingDefinition:
	return _buildings.get(definition_id)


func get_recipe(recipe_id: StringName) -> RecipeDefinition:
	return _recipes.get(recipe_id)


func get_resource(resource_id: StringName) -> ResourceDefinition:
	return _resources.get(resource_id)


func get_food_output(recipe: RecipeDefinition) -> StringName:
	for resource_id in recipe.outputs:
		if food_ids.has(resource_id):
			return resource_id
	return &""


func get_season() -> SeasonDefinition:
	return catalog.seasons[state.season_index]


func get_next_season() -> SeasonDefinition:
	return catalog.seasons[(state.season_index + 1) % catalog.seasons.size()]
