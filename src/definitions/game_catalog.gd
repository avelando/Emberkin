class_name GameCatalog
extends Resource

const STARTING_BUILDINGS: Array[StringName] = [&"campfire", &"warehouse", &"stockyard"]

@export var balance: BalanceDefinition
@export var map: MapDefinition
@export var resources: Array[ResourceDefinition] = []
@export var professions: Array[ProfessionDefinition] = []
@export var recipes: Array[RecipeDefinition] = []
@export var buildings: Array[BuildingDefinition] = []
@export var seasons: Array[SeasonDefinition] = []
@export var spots: Array[GatheringSpotDefinition] = []
@export var roads: Array[RoadDefinition] = []


func get_resource(id: StringName) -> ResourceDefinition:
	return _find(resources, id)


func get_resources_in(category: StringName) -> Array[ResourceDefinition]:
	var found: Array[ResourceDefinition] = []
	for resource in resources:
		if resource.category == category:
			found.append(resource)
	return found


func get_profession(id: StringName) -> ProfessionDefinition:
	return _find(professions, id)


func get_recipe(id: StringName) -> RecipeDefinition:
	return _find(recipes, id)


func get_building(id: StringName) -> BuildingDefinition:
	return _find(buildings, id)


func get_spot(id: StringName) -> GatheringSpotDefinition:
	return _find(spots, id)


func get_road(id: StringName) -> RoadDefinition:
	return _find(roads, id)


func _find(definitions: Array, id: StringName) -> Resource:
	for definition: Resource in definitions:
		if definition.get(&"id") == id:
			return definition
	return null
