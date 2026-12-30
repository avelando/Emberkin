class_name HouseholdMigration
extends RefCounted

const OLD_FOOD := "food"
const GRAIN := "grain"
const NEW_FOODS: PackedStringArray = ["fish", "fruit"]
const MIX_VILLAGER: int = 1000003
const MIX_FEATURE: int = 7919

var _variants: Dictionary[StringName, int]


func _init(appearance_variants: Dictionary[StringName, int]) -> void:
	_variants = appearance_variants


func apply(village: Dictionary) -> Variant:
	for field: String in ["amounts", "reserved", "protected_stock", "overflow_allowance"]:
		if not village.get(field) is Dictionary:
			return null
		_rename_food(village[field])
	for field: String in ["amounts", "reserved", "protected_stock"]:
		for food: String in NEW_FOODS:
			if not (village[field] as Dictionary).has(food):
				village[field][food] = 0
	village["last_meal"] = {}
	if not village.get("buildings") is Array or not village.get("villagers") is Array:
		return null
	for building: Variant in village["buildings"]:
		if not building is Dictionary:
			return null
		building["last_meal"] = {}
		building["evolution_ms"] = 0
		var construction: Variant = building.get("construction")
		if construction is Dictionary:
			for field: String in ["cost", "reserved"]:
				if construction.get(field) is Dictionary:
					_rename_food(construction[field])
	var seed_text := str(village.get("random_seed", ""))
	for villager: Variant in village["villagers"]:
		if not villager is Dictionary or not villager.get("appearance") is Dictionary:
			return null
		_complete_appearance(villager, seed_text.to_int())
	return village


func _rename_food(counts: Dictionary) -> void:
	if counts.has(OLD_FOOD):
		counts[GRAIN] = counts[OLD_FOOD]
		counts.erase(OLD_FOOD)


func _complete_appearance(villager: Dictionary, random_seed: int) -> void:
	var appearance: Dictionary = villager["appearance"]
	var identifier: Variant = villager.get("id")
	var villager_id := int(identifier) if identifier is int or identifier is float else 0
	var index := 0
	for feature in _variants:
		index += 1
		if not appearance.has(String(feature)):
			var value := (random_seed & PopulationSystem.RANDOM_MASK) + villager_id * MIX_VILLAGER + index * MIX_FEATURE
			for step in 2:
				value = PopulationSystem.next_state(value)
			appearance[String(feature)] = (value >> 16) % maxi(1, _variants[feature])
