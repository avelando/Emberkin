class_name VillagerWorld
extends RefCounted

const NONE := -1
const PERMILLE := 1000.0
const WAREHOUSE := &"warehouse"
const CAMPFIRE := &"campfire"
const DEFAULT_LOAD := &"crate"
const LOADS: Dictionary[StringName, StringName] = {
	&"wood": &"log",
	&"firewood": &"log",
	&"plank": &"planks",
	&"stone": &"stone",
	&"iron": &"stone",
	&"grain": &"sack",
	&"fiber": &"sack",
	&"fruit": &"basket",
	&"food": &"basket",
	&"fish": &"fish",
}

var catalog: GameCatalog
var state: VillageState
var season: SeasonDefinition
var warehouse_id := NONE
var campfire_id := NONE

var _buildings: Dictionary[int, BuildingState] = {}
var _trees: Dictionary[int, TreeState] = {}
var _paces: Dictionary[Vector2i, float] = {}


func _init(game_catalog: GameCatalog) -> void:
	catalog = game_catalog


func refresh(village_state: VillageState, current_season: SeasonDefinition) -> int:
	state = village_state
	season = current_season
	_buildings.clear()
	warehouse_id = NONE
	campfire_id = NONE
	var layout := state.buildings.size()
	for building in state.buildings:
		_buildings[building.id] = building
		if building.definition_id == WAREHOUSE and building.level > 0:
			warehouse_id = building.id
		elif building.definition_id == CAMPFIRE:
			campfire_id = building.id
		layout = hash(Vector3i(layout, building.id, building.cell.x * catalog.map.size.y + building.cell.y))
	if _trees.size() != state.trees.size():
		_trees.clear()
	for tree in state.trees:
		_trees[tree.id] = tree
		layout = hash(Vector3i(layout, tree.id, tree.cell.x * catalog.map.size.y + tree.cell.y))
	_paces.clear()
	for road in state.roads:
		_paces[road.cell] = catalog.get_road(road.road_id).speed_permille / PERMILLE
		layout = hash(Vector4i(layout, road.cell.x, road.cell.y, road.road_id.hash()))
	return layout


func building(building_id: int) -> BuildingState:
	return _buildings.get(building_id)


func tree(tree_id: int) -> TreeState:
	return _trees.get(tree_id)


func rect_of(target: BuildingState) -> Rect2i:
	var definition := catalog.get_building(target.definition_id)
	return Rect2i(target.cell, definition.footprint if definition != null else Vector2i.ONE)


func centre_of(target: BuildingState) -> Vector2:
	var rect := rect_of(target)
	return Vector2(rect.position) + Vector2(rect.size) / 2.0


func village_centre() -> Vector2i:
	var fire := building(campfire_id)
	return fire.cell if fire != null else catalog.map.campfire_cell


func is_builder(villager: VillagerState) -> bool:
	return villager.profession_id == SimulationContext.BUILDER_PROFESSION


func is_producing(villager: VillagerState) -> bool:
	var post := building(villager.workplace_id)
	if post == null:
		return false
	if is_builder(villager):
		return post.construction != null and post.construction.is_active
	return post.active_recipe_id != &"" and post.block_reason == BuildingState.BlockReason.NONE


func needs_winter_layer(villager: VillagerState) -> bool:
	return villager.has_winter_clothes and season != null and season.requires_winter_clothes


func is_freezing() -> bool:
	return season != null and season.requires_winter_clothes


func pace_at(cell: Vector2i) -> float:
	return _paces.get(cell, 1.0)


func load_of(resource_id: StringName) -> StringName:
	return LOADS.get(resource_id, DEFAULT_LOAD)
