class_name SaveStore
extends RefCounted

enum Step {
	LEFTOVER_PROMOTED,
	TEMPORARY_WRITTEN,
	TEMPORARY_VERIFIED,
	OLDER_BACKUP_ROTATED,
	CURRENT_ROTATED,
	TEMPORARY_PROMOTED,
}

const DEFAULT_DIRECTORY := "user://saves"
const FILE_NAMES: Dictionary[LoadResult.Source, String] = {
	LoadResult.Source.CURRENT: "village.save",
	LoadResult.Source.BACKUP_1: "village.save.backup_1",
	LoadResult.Source.BACKUP_2: "village.save.backup_2",
	LoadResult.Source.TEMPORARY: "village.save.tmp",
}
const CORRUPT_SUFFIX := ".corrupt"
const PRESERVED_SUFFIX := ".v%d"

var step_gate: Callable
var _directory: String
var _migrations: SaveMigrations
var _catalog: GameCatalog
var _highest_seen_unix: int = 0


func _init(
	directory: String = DEFAULT_DIRECTORY,
	migrations: SaveMigrations = null,
	catalog: GameCatalog = null
) -> void:
	_directory = directory
	_migrations = migrations if migrations != null else SaveMigrations.current(catalog.balance if catalog != null else null)
	_catalog = catalog


func path_of(source: LoadResult.Source) -> String:
	return _directory.path_join(FILE_NAMES[source])


func save(state: VillageState, now_unix: int, trusted_unix: int = 0) -> SaveResult:
	var village := VillageStateCodec.encode(state)
	var check := VillageStateCodec.decode(village, _catalog)
	if not check.is_ok():
		return SaveResult.create(SaveResult.Status.INVALID_STATE, check.errors)
	if now_unix < 0 or now_unix > VillageStateSchema.MAXIMUM_EXACT_INTEGER:
		return SaveResult.create(SaveResult.Status.INVALID_STATE, ["timestamp out of range"])
	if DirAccess.make_dir_recursive_absolute(_directory) != OK:
		return SaveResult.create(SaveResult.Status.WRITE_FAILED, ["cannot create the directory"])
	var survey := _survey()
	for source: LoadResult.Source in survey:
		var inspection: SaveInspection = survey[source]
		if inspection.status == SaveInspection.Status.UNSUPPORTED_VERSION:
			return SaveResult.create(SaveResult.Status.UNSUPPORTED_VERSION, [inspection.reason])
		if inspection.status == SaveInspection.Status.UNREADABLE:
			return SaveResult.create(SaveResult.Status.UNREADABLE, [inspection.reason])
	for source: LoadResult.Source in survey:
		if not (survey[source] as SaveInspection).is_valid() and _set_aside(path_of(source)).is_empty():
			return SaveResult.create(SaveResult.Status.WRITE_FAILED, ["cannot set a corrupt file aside"])
	if not _preserve_older_versions(survey):
		return SaveResult.create(SaveResult.Status.WRITE_FAILED, ["cannot keep a copy of the older save"])
	var newest_mark := maxi(now_unix, clampi(trusted_unix, 0, VillageStateSchema.MAXIMUM_EXACT_INTEGER))
	_highest_seen_unix = maxi(maxi(newest_mark, _highest_seen_unix), _highest_trusted_in(survey))
	var text := SaveEnvelope.compose(
		village, _migrations.target_version, now_unix, _highest_seen_unix
	)
	return _write(text, survey)


func load() -> LoadResult:
	var result := LoadResult.new()
	var survey := _survey()
	var is_blocked := false
	for source: LoadResult.Source in survey:
		var inspection: SaveInspection = survey[source]
		if inspection.is_valid():
			continue
		var kept_as := ""
		if inspection.status == SaveInspection.Status.INVALID:
			kept_as = _set_aside(path_of(source))
		if inspection.status == SaveInspection.Status.UNSUPPORTED_VERSION:
			is_blocked = true
		result.rejections.append({"source": source, "reason": inspection.reason, "kept_as": kept_as})
	_highest_seen_unix = maxi(_highest_seen_unix, _highest_trusted_in(survey))
	result.last_trusted_unix = _highest_seen_unix
	if is_blocked:
		result.status = LoadResult.Status.UNSUPPORTED_VERSION
		return result
	for source: LoadResult.Source in survey:
		var inspection: SaveInspection = survey[source]
		if inspection.is_valid():
			result.status = LoadResult.Status.LOADED
			result.source = source
			result.state = inspection.state
			result.saved_at_unix = inspection.saved_at_unix
			return result
	if not result.rejections.is_empty() or _has_files_set_aside():
		result.status = LoadResult.Status.NO_VALID_SAVE
	return result


func _preserve_older_versions(survey: Dictionary) -> bool:
	for source: LoadResult.Source in FILE_NAMES:
		if not _is_valid_in(survey, source):
			continue
		var version := (survey[source] as SaveInspection).schema_version
		if version >= _migrations.target_version:
			continue
		var kept := path_of(LoadResult.Source.CURRENT) + PRESERVED_SUFFIX % version
		if FileAccess.file_exists(kept):
			continue
		if DirAccess.copy_absolute(path_of(source), kept) != OK:
			return false
	return true


func _write(text: String, survey: Dictionary) -> SaveResult:
	var current := path_of(LoadResult.Source.CURRENT)
	var newest_backup := path_of(LoadResult.Source.BACKUP_1)
	var temporary := path_of(LoadResult.Source.TEMPORARY)
	if not FileAccess.file_exists(current) and _is_valid_in(survey, LoadResult.Source.TEMPORARY):
		if not _move(temporary, current):
			return _write_failure("cannot promote the leftover temporary file")
		if not _passes(Step.LEFTOVER_PROMOTED):
			return _interrupted()
	if not _write_text(temporary, text):
		return _write_failure("cannot write the temporary file")
	if not _passes(Step.TEMPORARY_WRITTEN):
		return _interrupted()
	var written := _inspect_file(temporary)
	if not written.is_valid() or FileAccess.get_file_as_bytes(temporary) != text.to_utf8_buffer():
		_set_aside(temporary)
		return SaveResult.create(SaveResult.Status.VERIFICATION_FAILED, [written.reason])
	if not _passes(Step.TEMPORARY_VERIFIED):
		return _interrupted()
	if FileAccess.file_exists(current):
		if FileAccess.file_exists(newest_backup):
			if not _move(newest_backup, path_of(LoadResult.Source.BACKUP_2)):
				return _write_failure("cannot rotate the newest backup")
			if not _passes(Step.OLDER_BACKUP_ROTATED):
				return _interrupted()
		if not _move(current, newest_backup):
			return _write_failure("cannot rotate the current file")
		if not _passes(Step.CURRENT_ROTATED):
			return _interrupted()
	if not _move(temporary, current):
		return _write_failure("cannot promote the temporary file")
	if not _passes(Step.TEMPORARY_PROMOTED):
		return _interrupted()
	return SaveResult.create(SaveResult.Status.SAVED)


func _survey() -> Dictionary:
	var survey := {}
	for source: LoadResult.Source in FILE_NAMES:
		if FileAccess.file_exists(path_of(source)):
			survey[source] = _inspect_file(path_of(source))
	return survey


func _inspect_file(path: String) -> SaveInspection:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return SaveInspection.rejected(SaveInspection.Status.UNREADABLE, "file cannot be opened")
	var bytes := file.get_buffer(file.get_length())
	file.close()
	return SaveEnvelope.inspect(bytes.get_string_from_utf8(), _migrations, _catalog)


func _is_valid_in(survey: Dictionary, source: LoadResult.Source) -> bool:
	return survey.has(source) and (survey[source] as SaveInspection).is_valid()


func _highest_trusted_in(survey: Dictionary) -> int:
	var highest := 0
	for inspection: SaveInspection in survey.values():
		if inspection.is_valid():
			highest = maxi(highest, maxi(inspection.last_trusted_unix, inspection.saved_at_unix))
	return highest


func _write_text(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_string(text)
	file.flush()
	var succeeded := stored and file.get_error() == OK
	file.close()
	return succeeded


func _move(from: String, to: String) -> bool:
	return DirAccess.rename_absolute(from, to) == OK


func _has_files_set_aside() -> bool:
	if not DirAccess.dir_exists_absolute(_directory):
		return false
	for file_name in DirAccess.get_files_at(_directory):
		if file_name.ends_with(CORRUPT_SUFFIX):
			return true
	return false


func _set_aside(path: String) -> String:
	var target := path + CORRUPT_SUFFIX
	var attempt := 1
	while FileAccess.file_exists(target):
		attempt += 1
		target = "%s.%d%s" % [path, attempt, CORRUPT_SUFFIX]
	return target if _move(path, target) else ""


func _passes(step: Step) -> bool:
	return not step_gate.is_valid() or bool(step_gate.call(step))


func _write_failure(message: String) -> SaveResult:
	return SaveResult.create(SaveResult.Status.WRITE_FAILED, [message])


func _interrupted() -> SaveResult:
	return SaveResult.create(SaveResult.Status.INTERRUPTED)
