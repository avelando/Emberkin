class_name SettingsPanel
extends SidePanel

signal preferences_changed

const REDUCED_MOTION := &"reduced_motion"
const GUIDE_DISMISSED := &"guide_dismissed"

var language_buttons: Dictionary[String, Button] = {}
var motion_button: Button
var guide_button: Button
var _language_title: Label
var _autosave: Label


func _init() -> void:
	super()
	var language_row := UiBuild.row()
	body.add_child(language_row)
	var language_icon := UiBuild.picture(UiMetrics.ICON_STAT)
	language_icon.texture = UiIcons.interface(&"language")
	language_row.add_child(language_icon)
	_language_title = UiBuild.label(EmberTheme.HEADING)
	_language_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	language_row.add_child(_language_title)
	for locale in SettingsStore.LOCALES:
		var button := UiBuild.button()
		button.pressed.connect(func() -> void: _choose(locale))
		body.add_child(button)
		language_buttons[locale] = button
	motion_button = UiBuild.icon_button(UiIcons.interface(&"speed"), &"", false)
	motion_button.pressed.connect(_toggle_motion)
	body.add_child(motion_button)
	guide_button = UiBuild.icon_button(UiIcons.interface(&"info"), &"", false)
	guide_button.pressed.connect(_show_guide_again)
	body.add_child(guide_button)
	_autosave = UiBuild.label(EmberTheme.SMALL, true)
	body.add_child(_autosave)


func refresh() -> void:
	super()
	set_title(UiText.translate("settings.title"))
	_language_title.text = UiText.translate("settings.language")
	_autosave.text = UiText.translate("settings.autosave")
	guide_button.text = UiText.translate("settings.guide")
	motion_button.text = UiText.translate("settings.motion.reduced" if Motion.is_reduced else "settings.motion.full")
	motion_button.theme_type_variation = EmberTheme.PRIMARY if Motion.is_reduced else &""
	for locale: String in language_buttons:
		var is_selected := TranslationServer.get_locale() == locale
		var button := language_buttons[locale]
		button.text = ("✓ " if is_selected else "") + UiText.translate("settings.language." + locale)
		button.theme_type_variation = EmberTheme.PRIMARY if is_selected else &""


func _choose(locale: String) -> void:
	session.set_locale(locale)
	refresh()


func _toggle_motion() -> void:
	Motion.is_reduced = not Motion.is_reduced
	session.set_flag(REDUCED_MOTION, Motion.is_reduced)
	preferences_changed.emit()
	refresh()


func _show_guide_again() -> void:
	session.set_flag(GUIDE_DISMISSED, false)
	preferences_changed.emit()
	close_requested.emit()
