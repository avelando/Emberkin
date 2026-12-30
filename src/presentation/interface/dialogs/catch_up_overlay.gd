class_name CatchUpOverlay
extends ModalDialog

var _progress: ProgressBar


func _init() -> void:
	super()
	_progress = UiBuild.progress()
	body.add_child(_progress)
	buttons.visible = false


func show_progress(ratio: float) -> void:
	set_title(UiText.translate("catch_up.title"))
	_progress.value = ratio


func get_progress() -> float:
	return _progress.value
