class_name TranslationWatcher
extends Node

var _on_changed: Callable


func _init(on_changed: Callable) -> void:
	_on_changed = on_changed


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_on_changed.call()
