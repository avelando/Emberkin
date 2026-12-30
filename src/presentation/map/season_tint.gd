class_name SeasonTint
extends RefCounted

var ground := Color.WHITE
var foliage := Color.WHITE
var ambient := Color.WHITE

var _from: Array[Color] = []
var _to: Array[Color] = []
var _progress := 1.0


func start(season: SeasonDefinition, immediate: bool) -> void:
	_from = [ground, foliage, ambient]
	_to = [season.ground_tint, season.foliage_tint, season.ambient_tint]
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


func is_finished() -> bool:
	return _progress >= 1.0
