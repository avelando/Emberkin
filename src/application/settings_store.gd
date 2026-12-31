class_name SettingsStore
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "interface"
const LOCALE_KEY := "locale"
const ENGLISH := "en"
const PORTUGUESE := "pt_BR"
const LOCALES: PackedStringArray = [ENGLISH, PORTUGUESE]

var _path: String


func _init(path: String = DEFAULT_PATH) -> void:
	_path = path


func load_locale() -> String:
	var file := ConfigFile.new()
	if file.load(_path) == OK:
		var stored: Variant = file.get_value(SECTION, LOCALE_KEY, "")
		if stored is String and LOCALES.has(stored):
			return stored
	return PORTUGUESE if OS.get_locale_language() == "pt" else ENGLISH


func save_locale(locale: String) -> bool:
	if not LOCALES.has(locale):
		return false
	if DirAccess.make_dir_recursive_absolute(_path.get_base_dir()) != OK:
		return false
	var file := ConfigFile.new()
	file.load(_path)
	file.set_value(SECTION, LOCALE_KEY, locale)
	return file.save(_path) == OK


func load_flag(key: StringName) -> bool:
	var file := ConfigFile.new()
	if file.load(_path) != OK:
		return false
	var stored: Variant = file.get_value(SECTION, key, false)
	return stored is bool and stored


func save_flag(key: StringName, value: bool) -> bool:
	if DirAccess.make_dir_recursive_absolute(_path.get_base_dir()) != OK:
		return false
	var file := ConfigFile.new()
	file.load(_path)
	file.set_value(SECTION, key, value)
	return file.save(_path) == OK
