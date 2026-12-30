class_name VillagerPaths
extends RefCounted

var navigation: VillageNavigation

var _limit: int
var _cache: Dictionary[Vector4i, Array] = {}


func _init(village_navigation: VillageNavigation, cache_limit: int) -> void:
	navigation = village_navigation
	_limit = cache_limit


func clear() -> void:
	_cache.clear()


func find(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var key := Vector4i(from.x, from.y, to.x, to.y)
	if _cache.has(key):
		return _cache[key]
	var path: Array[Vector2i] = []
	if navigation.are_connected(from, to):
		path = navigation.direct_path(from, to)
	if _cache.size() >= _limit:
		_cache.clear()
	_cache[key] = path
	return path
