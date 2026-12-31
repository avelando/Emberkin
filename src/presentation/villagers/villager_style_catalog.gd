class_name VillagerStyleCatalog
extends Resource

@export var basic: Dictionary[StringName, PackedInt32Array] = {}
@export var earned: Array[VillagerStyleItem] = []


func basic_of(key: StringName) -> PackedInt32Array:
	return basic.get(key, PackedInt32Array())


func is_basic(key: StringName, index: int) -> bool:
	return not basic.has(key) or basic[key].has(index)


func items_of(service: StringName, highest_rarity: int) -> Array[VillagerStyleItem]:
	var found: Array[VillagerStyleItem] = []
	for item in earned:
		if item.service == service and item.rarity <= highest_rarity:
			found.append(item)
	return found
