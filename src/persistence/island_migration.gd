class_name IslandMigration
extends RefCounted

var _catalog: GameCatalog


func _init(catalog: GameCatalog) -> void:
	_catalog = catalog


func apply(village: Dictionary) -> Variant:
	if not _is_well_formed(village):
		return null
	_keep_surplus(village)
	return village


func _is_well_formed(village: Dictionary) -> bool:
	if not village.get("buildings") is Array:
		return false
	for field: String in ["amounts", "overflow_allowance"]:
		if not village.get(field) is Dictionary:
			return false
	for building: Variant in village["buildings"]:
		if not building is Dictionary or not building.get("definition_id") is String or not _is_number(building.get("level")):
			return false
	return true


func _is_number(value: Variant) -> bool:
	return value is int or value is float


func _keep_surplus(village: Dictionary) -> void:
	var allowance: Dictionary = village["overflow_allowance"]
	for definition in _catalog.resources:
		var capacity := definition.base_capacity
		for building: Dictionary in village["buildings"]:
			var type := _catalog.get_building(StringName(building["definition_id"]))
			var level := int(building["level"])
			if type != null and level > 0 and level <= type.get_max_level():
				capacity += int(type.get_level(level).storage_bonus.get(definition.id, 0))
		var key := String(definition.id)
		var amount: Variant = village["amounts"].get(key, 0)
		if _is_number(amount) and int(amount) > capacity:
			allowance[key] = int(amount)
		else:
			allowance.erase(key)
