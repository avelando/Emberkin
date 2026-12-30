class_name UiText
extends RefCounted

const MILLISECONDS_PER_SECOND := 1000
const SECONDS_PER_MINUTE := 60
const SECONDS_PER_HOUR := 3600
const PERMILLE_PER_PERCENT := 10


static func translate(key: String, values: Dictionary = {}) -> String:
	var text := str(TranslationServer.translate(key))
	return text if values.is_empty() else text.format(values)


static func resource_name(catalog: GameCatalog, resource_id: StringName) -> String:
	if resource_id == SimulationContext.FOOD:
		return translate("resource.food")
	var definition := catalog.get_resource(resource_id)
	return translate(definition.name_key) if definition != null else String(resource_id)


static func short_resource_name(catalog: GameCatalog, resource_id: StringName) -> String:
	var definition := catalog.get_resource(resource_id)
	return translate(definition.name_key + ".short") if definition != null else String(resource_id)


static func building_name(catalog: GameCatalog, definition_id: StringName) -> String:
	var definition := catalog.get_building(definition_id)
	return translate(definition.name_key) if definition != null else String(definition_id)


static func season_name(catalog: GameCatalog, season_id: StringName) -> String:
	for season in catalog.seasons:
		if season.id == season_id:
			return translate(season.name_key)
	return String(season_id)


static func amounts(catalog: GameCatalog, counts: Dictionary) -> String:
	var parts: PackedStringArray = []
	for definition in catalog.resources:
		if counts.has(definition.id):
			parts.append(translate("list.item", {"name": translate(definition.name_key), "amount": counts[definition.id]}))
	return ", ".join(parts)


static func requirements(catalog: GameCatalog, required: Dictionary) -> String:
	var parts: PackedStringArray = []
	for definition_id: StringName in required:
		parts.append(translate("command.required_item", {
			"name": building_name(catalog, definition_id),
			"level": required[definition_id],
		}))
	return ", ".join(parts)


static func result_key(result: CommandResult) -> String:
	var key: String = "command." + String(CommandResult.Code.keys()[result.code]).to_lower()
	if result.details.has("reason"):
		key += "." + String(result.details["reason"])
	return key


static func describe_result(catalog: GameCatalog, result: CommandResult) -> String:
	var message := translate(result_key(result))
	if result.details.has("missing"):
		message += "\n" + translate("command.missing", {"list": amounts(catalog, result.details["missing"])})
	if result.details.has("required"):
		message += "\n" + translate("command.required", {"list": requirements(catalog, result.details["required"])})
	return message


static func block_reason_key(reason: BuildingState.BlockReason) -> String:
	return "block." + String(BuildingState.BlockReason.keys()[reason]).to_lower()


static func block_reason(reason: BuildingState.BlockReason) -> String:
	return translate(block_reason_key(reason))


static func duration(milliseconds: int) -> String:
	var total := (maxi(milliseconds, 0) + MILLISECONDS_PER_SECOND - 1) / MILLISECONDS_PER_SECOND
	if total >= SECONDS_PER_HOUR:
		var rest := total % SECONDS_PER_HOUR / SECONDS_PER_MINUTE
		var key := "time.hours_only" if rest == 0 else "time.hours"
		return translate(key, {"hours": total / SECONDS_PER_HOUR, "minutes": rest})
	if total >= SECONDS_PER_MINUTE:
		var seconds := total % SECONDS_PER_MINUTE
		var key := "time.minutes_only" if seconds == 0 else "time.minutes"
		return translate(key, {"minutes": total / SECONDS_PER_MINUTE, "seconds": seconds})
	return translate("time.seconds", {"seconds": total})


static func need(catalog: GameCatalog, entry: Dictionary) -> String:
	var id: StringName = entry["id"]
	var details: Dictionary = entry["details"]
	var key := "need." + String(id)
	var is_supply := id == &"food" or id == &"firewood"
	if is_supply and entry["severity"] == NeedsSystem.Severity.CRITICAL:
		key += ".critical"
	elif details.get("hunger_permille", 0) > 0:
		key += ".hungry"
	elif details.get("cold_permille", 0) > 0:
		key += ".cold"
	var values := details.duplicate()
	if id == &"storage":
		var names: PackedStringArray = []
		for resource_id: StringName in details["resources"]:
			names.append(resource_name(catalog, resource_id))
		values["list"] = ", ".join(names)
	if id == &"season":
		values["season"] = season_name(catalog, details["season_id"])
		values["time"] = duration(details["remaining_ms"])
	return translate(key, values)


static func percent(permille: int) -> int:
	return permille / PERMILLE_PER_PERCENT


static func effects(catalog: GameCatalog, level: BuildingLevelDefinition) -> PackedStringArray:
	var lines: PackedStringArray = []
	if level.housing_capacity > 0:
		lines.append(translate("effect.housing", {"value": level.housing_capacity}))
	if level.worker_slots > 0:
		lines.append(translate("effect.workers", {"value": level.worker_slots}))
		lines.append(translate("effect.productivity", {"value": percent(level.productivity_permille)}))
	if not level.storage_bonus.is_empty():
		lines.append(translate("effect.storage", {"list": amounts(catalog, level.storage_bonus)}))
	if level.firewood_saving_permille > 0:
		lines.append(translate("effect.firewood_saving", {"value": percent(level.firewood_saving_permille)}))
	if level.concurrent_construction_bonus > 0:
		lines.append(translate("effect.concurrent", {"value": level.concurrent_construction_bonus}))
	if level.construction_speed_bonus_permille > 0:
		lines.append(translate("effect.construction_speed", {"value": percent(level.construction_speed_bonus_permille)}))
	return lines
