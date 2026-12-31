class_name UiEntries
extends RefCounted


static func make(id: StringName, icon: Texture2D, text: String, key: String, values: Dictionary = {}, state: IconStat.State = IconStat.State.NONE) -> Dictionary:
	return {
		"id": id,
		"icon": icon,
		"text": text,
		"state": state,
		"title": UiText.translate(key + ".title", values),
		"hint": UiText.translate(key + ".hint", values),
	}


static func resource(catalog: GameCatalog, resource_id: StringName, text: String, state: IconStat.State = IconStat.State.NONE) -> Dictionary:
	var hint_key := "info.resource." + String(resource_id)
	return {
		"id": resource_id,
		"icon": UiIcons.resource(resource_id),
		"text": text,
		"state": state,
		"title": UiText.resource_name(catalog, resource_id),
		"hint": UiText.translate(hint_key),
	}


static func on_the_way(simulation: VillageSimulation, resource_id: StringName, text: String, cargo: Dictionary) -> Dictionary:
	var values := {
		"amount": cargo["amount"],
		"name": UiText.resource_name(simulation.catalog, resource_id),
		"time": UiText.duration(cargo["arrival_ms"] - simulation.state.elapsed_ms),
	}
	return make(resource_id, UiIcons.resource(resource_id), text, "info.on_the_way", values)


static func costs(simulation: VillageSimulation, cost: Dictionary[StringName, int]) -> Array[Dictionary]:
	var missing := VillageQueries.find_missing(simulation, cost)
	var entries: Array[Dictionary] = []
	for definition in simulation.catalog.resources:
		if not cost.has(definition.id):
			continue
		var needed: int = cost[definition.id]
		var is_missing := missing.has(definition.id)
		var have := needed - missing[definition.id] if is_missing else simulation.get_available(definition.id)
		var state := IconStat.State.UNMET if is_missing else IconStat.State.MET
		entries.append(resource(simulation.catalog, definition.id, "%d/%d" % [have, needed], state))
	return entries


static func amounts(catalog: GameCatalog, counts: Dictionary, prefix: String = "") -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for definition in catalog.resources:
		if counts.has(definition.id):
			entries.append(resource(catalog, definition.id, "%s%d" % [prefix, counts[definition.id]]))
	return entries


static func footprint(definition: BuildingDefinition) -> Dictionary:
	var size := definition.footprint
	return make(&"footprint", UiIcons.interface(&"footprint"), "%d×%d" % [size.x, size.y], "info.footprint")


static func functions(catalog: GameCatalog, definition: BuildingDefinition, level: BuildingLevelDefinition) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if level.housing_capacity > 0:
		entries.append(make(&"houses", UiIcons.interface(&"bed"), str(level.housing_capacity), "info.houses", {"value": level.housing_capacity}))
	var made: Array[StringName] = []
	for recipe_id in level.recipe_ids:
		for resource_id in catalog.get_recipe(recipe_id).outputs:
			if not made.has(resource_id):
				made.append(resource_id)
				entries.append(resource(catalog, resource_id, UiText.translate("stat.makes")))
	if definition.service_id != &"":
		var served := level.service_capacity_per_worker
		var icon := UiIcons.interface(definition.service_id)
		entries.append(make(&"serves", icon, str(served), "info.serves." + String(definition.service_id), {"value": served}))
	if not level.storage_bonus.is_empty():
		var total := 0
		for resource_id in level.storage_bonus:
			total += level.storage_bonus[resource_id]
		entries.append(make(&"stores", UiIcons.interface(&"cat_storage"), "+%d" % total, "info.stores", {"list": UiText.amounts(catalog, level.storage_bonus)}))
	if level.worker_slots > 0:
		var profession := definition.profession_id
		entries.append(make(&"workers", UiIcons.profession(profession) if profession != &"" else UiIcons.interface(&"villager"), str(level.worker_slots), "info.slots", {"value": level.worker_slots}))
	if level.productivity_permille > 1000:
		var bonus := UiText.percent(level.productivity_permille - 1000)
		entries.append(make(&"productivity", UiIcons.interface(&"speed"), "+%d%%" % bonus, "info.productivity", {"value": bonus}))
	if level.firewood_saving_permille > 0:
		var saving := UiText.percent(level.firewood_saving_permille)
		entries.append(make(&"saving", UiIcons.resource(&"firewood"), "−%d%%" % saving, "info.saving", {"value": saving}))
	if level.concurrent_construction_bonus > 0:
		entries.append(make(&"concurrent", UiIcons.interface(&"build"), "+%d" % level.concurrent_construction_bonus, "info.concurrent", {"value": level.concurrent_construction_bonus}))
	if level.construction_speed_bonus_permille > 0:
		var faster := UiText.percent(level.construction_speed_bonus_permille)
		entries.append(make(&"build_speed", UiIcons.interface(&"speed"), "+%d%%" % faster, "info.build_speed", {"value": faster}))
	return entries


static func work_time(level: BuildingLevelDefinition) -> Dictionary:
	var time := UiText.duration(level.construction_work_seconds * UiText.MILLISECONDS_PER_SECOND)
	return make(&"time", UiIcons.interface(&"time"), time, "info.work_time", {"time": time})
