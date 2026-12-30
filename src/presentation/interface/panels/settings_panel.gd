class_name SettingsPanel
extends SidePanel

var language_buttons: Dictionary[String, Button] = {}
var _language_title: Label
var _autosave: Label


func _init() -> void:
	super()
	_language_title = UiBuild.label(EmberTheme.HEADING)
	body.add_child(_language_title)
	for locale in SettingsStore.LOCALES:
		var button := UiBuild.button()
		button.pressed.connect(func() -> void: _choose(locale))
		body.add_child(button)
		language_buttons[locale] = button
	_autosave = UiBuild.label(EmberTheme.SMALL, true)
	body.add_child(_autosave)


func refresh() -> void:
	super()
	set_title(UiText.translate("settings.title"))
	_language_title.text = UiText.translate("settings.language")
	_autosave.text = UiText.translate("settings.autosave")
	for locale: String in language_buttons:
		var is_selected := TranslationServer.get_locale() == locale
		var button := language_buttons[locale]
		button.text = ("✓ " if is_selected else "") + UiText.translate("settings.language." + locale)
		button.theme_type_variation = EmberTheme.PRIMARY if is_selected else &""


func _choose(locale: String) -> void:
	session.set_locale(locale)
	refresh()
