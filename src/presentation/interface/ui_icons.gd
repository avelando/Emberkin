class_name UiIcons
extends RefCounted

const RESOURCE_PATH := "res://assets/icons/%s.svg"
const INTERFACE_PATH := "res://assets/icons/ui/%s.svg"
const PROFESSION_PATH := "res://assets/icons/professions/%s.svg"
const FOOD := &"food"


static func interface(name: StringName) -> Texture2D:
	return _load(INTERFACE_PATH % name)


static func profession(id: StringName) -> Texture2D:
	return _load(PROFESSION_PATH % (id if id != &"" else &"unassigned"))


static func resource(id: StringName) -> Texture2D:
	return _load(RESOURCE_PATH % id)


static func _load(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null
