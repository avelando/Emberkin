class_name ZoomWatcher
extends Node

signal zoom_changed(zoom: float)

var _zoom := 1.0


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null or is_equal_approx(camera.zoom.x, _zoom):
		return
	_zoom = camera.zoom.x
	zoom_changed.emit(_zoom)
