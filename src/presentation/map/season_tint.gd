class_name SeasonTint
extends RefCounted

var ground := Color.WHITE
var foliage := Color.WHITE
var ambient := Color.WHITE

var _from: Array[Color] = []
var _to: Array[Color] = []
var _progress := 1.0
var _from_id := ""
var _to_id := ""


func start(season: SeasonDefinition, immediate: bool) -> void:
	_from = [ground, foliage, ambient]
	_to = [season.ground_tint, season.foliage_tint, season.ambient_tint]
	_from_id = _to_id
	_to_id = String(season.id)
	_progress = 0.0
	if immediate:
		advance(1.0, 0.0)


func advance(delta: float, duration: float) -> void:
	if is_finished():
		return
	_progress = 1.0 if duration <= 0.0 else minf(_progress + delta / duration, 1.0)
	ground = _from[0].lerp(_to[0], _progress)
	foliage = _from[1].lerp(_to[1], _progress)
	ambient = _from[2].lerp(_to[2], _progress)


func mix(overrides: Dictionary[String, Color]) -> Color:
	if _to.is_empty():
		return foliage
	var from: Color = overrides.get(_from_id, _from[1])
	var to: Color = overrides.get(_to_id, _to[1])
	return from.lerp(to, _progress)


func is_finished() -> bool:
	return _progress >= 1.0
