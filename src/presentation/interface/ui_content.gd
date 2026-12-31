class_name UiContent
extends RefCounted

const CAMPFIRE := &"campfire"
const WAREHOUSE := &"warehouse"
const STOCKYARD := &"stockyard"
const HOUSE := &"house"
const FARM := &"farm"
const HOUSING := &"housing"
const FOOD := &"food"
const MATERIALS := &"materials"
const STORAGE := &"storage"
const SERVICES := &"services"
const BEAUTY := &"beauty"
const ROADS := &"roads"
const CATEGORIES: Array[StringName] = [HOUSING, FOOD, MATERIALS, STORAGE, SERVICES, BEAUTY, ROADS]
const DECLARED_CATEGORIES: Array[StringName] = [BEAUTY, ROADS]
const MAIN_RESOURCES: Array[StringName] = [&"wood", &"plank", &"stone"]
const YARD_RESOURCES: Array[StringName] = [&"wood", &"firewood", &"plank", &"stone", &"iron"]
const HAPPINESS_QUERY := &"get_happiness_permille"
const ROAD_COMMAND := &"place_road"
const PREVIEW_QUERY := &"get_build_preview"
const ROUTE_BUILD := &"build"
const ROUTE_JOBS := &"jobs"
const ROUTE_BUILDING := &"building"
const ROUTE_RESOURCE := &"resource"
const NEED_ICONS: Dictionary[StringName, StringName] = {
	&"food": &"hunger",
	&"firewood": &"cold",
	&"housing": &"housing",
	&"builders": &"worker",
	&"storage": &"full",
}
const NEED_PRODUCTS: Dictionary[StringName, StringName] = {
	&"firewood": &"firewood",
	&"winter_clothes": &"winter_clothes",
}


static func build_category(catalog: GameCatalog, definition: BuildingDefinition) -> StringName:
	if DECLARED_CATEGORIES.has(definition.category):
		return definition.category
	var level := definition.get_level(1)
	if level.housing_capacity > 0:
		return HOUSING
	if not level.storage_bonus.is_empty():
		return STORAGE
	if definition.service_id != &"":
		return SERVICES
	for recipe_id in level.recipe_ids:
		for resource_id in catalog.get_recipe(recipe_id).outputs:
			if catalog.get_resource(resource_id).category == FOOD:
				return FOOD
	return MATERIALS


static func building_picture(
	catalog: GameCatalog, definition: BuildingDefinition, number: int
) -> Texture2D:
	var level := definition.get_level(number)
	var picture := BuildingArt.card_of(level, definition.id, number)
	if picture == null and level != null:
		picture = level.texture
	return picture if picture != null else category_icon(build_category(catalog, definition))


static func category_icon(category: StringName) -> Texture2D:
	return UiIcons.interface(StringName("cat_" + String(category)))


static func storage_of(catalog: GameCatalog, resource_id: StringName) -> StringName:
	var definition := catalog.get_resource(resource_id)
	var declared: Variant = definition.get(&"storage_id") if definition != null else null
	if declared is StringName and declared != &"":
		return declared
	return STOCKYARD if YARD_RESOURCES.has(resource_id) else WAREHOUSE


static func stored_in(catalog: GameCatalog, storage_id: StringName) -> Array[ResourceDefinition]:
	var found: Array[ResourceDefinition] = []
	for definition in catalog.resources:
		if storage_of(catalog, definition.id) == storage_id:
			found.append(definition)
	return found


static func producer_of(catalog: GameCatalog, resource_id: StringName) -> StringName:
	for definition in catalog.buildings:
		if not definition.is_buildable or definition.id == CAMPFIRE:
			continue
		for level in definition.levels:
			for recipe_id in level.recipe_ids:
				if catalog.get_recipe(recipe_id).outputs.has(resource_id):
					return definition.id
	return &""


static func incoming(simulation: VillageSimulation, resource_id: StringName) -> Dictionary:
	var found := {}
	for cargo in simulation.get_cargo_in_transit():
		if cargo["resource_id"] != resource_id:
			continue
		if found.is_empty():
			found = {"amount": 0, "arrival_ms": cargo["arrival_ms"]}
		found["amount"] += cargo["amount"]
		found["arrival_ms"] = mini(found["arrival_ms"], cargo["arrival_ms"])
	return found


static func next_delivery(simulation: VillageSimulation, building_id: int) -> Dictionary:
	var found := {}
	for cargo in simulation.get_cargo_in_transit():
		if cargo["from_building_id"] == building_id and (found.is_empty() or cargo["arrival_ms"] < found["arrival_ms"]):
			found = cargo
	return found


static func building_route(definition_id: StringName) -> Dictionary:
	return {"kind": ROUTE_BUILDING, "target": definition_id}


static func build_route(category: StringName) -> Dictionary:
	return {"kind": ROUTE_BUILD, "target": category}


static func jobs_route() -> Dictionary:
	return {"kind": ROUTE_JOBS}


static func need_route(catalog: GameCatalog, need: Dictionary) -> Dictionary:
	var id: StringName = need["id"]
	match id:
		&"food":
			return build_route(FOOD)
		&"housing":
			return build_route(HOUSING)
		&"builders":
			return jobs_route()
		&"storage":
			var full: Array = need["details"]["resources"]
			return building_route(storage_of(catalog, full[0]))
	if NEED_PRODUCTS.has(id):
		return building_route(producer_of(catalog, NEED_PRODUCTS[id]))
	return {}


static func need_icon(need: Dictionary) -> Texture2D:
	var id: StringName = need["id"]
	if id == &"season":
		return UiIcons.interface(need["details"]["season_id"])
	if id == &"winter_clothes":
		return UiIcons.resource(id)
	return UiIcons.interface(NEED_ICONS.get(id, &"info"))


static func block_route(simulation: VillageSimulation, building: BuildingState) -> Dictionary:
	var catalog := simulation.catalog
	match building.block_reason:
		BuildingState.BlockReason.NO_WORKERS:
			return jobs_route()
		BuildingState.BlockReason.STORAGE_FULL:
			var definition := catalog.get_building(building.definition_id)
			for recipe_id in definition.get_level(maxi(1, building.level)).recipe_ids:
				for resource_id in catalog.get_recipe(recipe_id).outputs:
					return building_route(storage_of(catalog, resource_id))
		BuildingState.BlockReason.MISSING_INPUTS:
			var definition := catalog.get_building(building.definition_id)
			for recipe_id in definition.get_level(maxi(1, building.level)).recipe_ids:
				if building.selected_recipe_id != &"" and building.selected_recipe_id != recipe_id:
					continue
				for resource_id in catalog.get_recipe(recipe_id).inputs:
					var producer := producer_of(catalog, resource_id)
					if simulation.get_available(resource_id) < catalog.get_recipe(recipe_id).inputs[resource_id] and producer != &"":
						return building_route(producer)
	return {}


static func guide_step(simulation: VillageSimulation) -> Dictionary:
	var professions: Dictionary = simulation.get_population_summary()["professions"]
	var is_building := simulation.state.buildings.any(func(building: BuildingState) -> bool: return building.is_under_construction())
	if is_building and professions[SimulationContext.BUILDER_PROFESSION]["assigned"] == 0:
		return _step(&"builders", UiIcons.profession(&"builder"), jobs_route())
	if VillageQueries.count_buildings(simulation, FARM) == 0:
		return _step(&"farm", UiIcons.interface(&"cat_food"), building_route(FARM))
	if professions[&"farmer"]["assigned"] == 0:
		return _step(&"farmers", UiIcons.profession(&"farmer"), jobs_route())
	if VillageQueries.count_buildings(simulation, HOUSE) == 0:
		return _step(&"house", UiIcons.interface(&"housing"), building_route(HOUSE))
	return {}


static func _step(id: StringName, icon: Texture2D, route: Dictionary) -> Dictionary:
	return {"id": id, "icon": icon, "route": route}
