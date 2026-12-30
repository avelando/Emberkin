extends TestCase

const CURRENT := "village.save"
const BACKUP_1 := "village.save.backup_1"
const BACKUP_2 := "village.save.backup_2"
const TEMPORARY := "village.save.tmp"

var _sandbox: SaveSandbox


func before_each() -> void:
	_sandbox = SaveSandbox.new()


func after_each() -> void:
	_sandbox.remove()


func _village(marker: int) -> VillageState:
	var state := RichVillage.create()
	state.elapsed_ms = marker
	return state


func _save_three() -> SaveStore:
	var store := _sandbox.create_store()
	for marker: int in [1, 2, 3]:
		store.save(_village(marker), 1000 + marker)
	return store


func _assert_falls_back(damaged: PackedByteArray, label: String) -> void:
	_save_three()
	_sandbox.write_bytes(CURRENT, damaged)
	var result := _sandbox.create_store().load()
	assert_true(result.is_ok(), "%s: loads" % label)
	assert_equal(result.source, LoadResult.Source.BACKUP_1, "%s: source" % label)
	assert_equal(result.state.elapsed_ms, 2, "%s: state" % label)
	assert_equal(result.rejections.size(), 1, "%s: rejection" % label)
	assert_equal(result.rejections[0]["source"], LoadResult.Source.CURRENT, "%s: which" % label)
	assert_false(result.rejections[0]["reason"].is_empty(), "%s: reason" % label)
	assert_equal(_sandbox.read_bytes(CURRENT + ".corrupt"), damaged, "%s: kept aside" % label)
	assert_false(_sandbox.has(CURRENT), "%s: moved away" % label)


func test_empty_directory_has_nothing_saved() -> void:
	var result := _sandbox.create_store().load()
	assert_equal(result.status, LoadResult.Status.NOTHING_SAVED, "status")
	assert_true(result.state == null, "no state")
	assert_true(_sandbox.files().is_empty(), "load creates nothing")


func test_save_then_load() -> void:
	var store := _sandbox.create_store()
	var saved := store.save(RichVillage.create(), 5000)
	assert_true(saved.is_ok(), "saved: %s" % saved.errors)
	var result := _sandbox.create_store().load()
	assert_equal(result.source, LoadResult.Source.CURRENT, "source")
	assert_equal(result.saved_at_unix, 5000, "timestamp")
	assert_equal(result.last_trusted_unix, 5000, "trusted mark")
	assert_equal(
		RichVillage.fingerprint(result.state), RichVillage.fingerprint(RichVillage.create()), "state"
	)
	assert_equal(_sandbox.files(), PackedStringArray([CURRENT]), "no leftovers")


func test_envelope_shape_and_checksum() -> void:
	_sandbox.create_store().save(RichVillage.create(), 5000)
	var envelope: Dictionary = JSON.parse_string(_sandbox.read(CURRENT))
	assert_equal(int(envelope["schema_version"]), SaveMigrations.CURRENT_SCHEMA_VERSION, "schema")
	assert_equal(int(envelope["saved_at_unix"]), 5000, "saved at")
	assert_equal(envelope["checksum"], (envelope["village"] as String).sha256_text(), "checksum")


func test_backups_rotate() -> void:
	_save_three()
	var store := _sandbox.create_store()
	store.save(_village(4), 1004)
	var expected := {CURRENT: 4, BACKUP_1: 3, BACKUP_2: 2}
	for file_name: String in expected:
		var inspection := SaveEnvelope.inspect(_sandbox.read(file_name), SaveMigrations.new())
		assert_equal(inspection.state.elapsed_ms, expected[file_name], file_name)
	assert_equal(_sandbox.files().size(), 3, "three files")


func test_repeated_save_load_is_stable() -> void:
	var expected := RichVillage.fingerprint(RichVillage.create())
	var store := _sandbox.create_store()
	store.save(RichVillage.create(), 1)
	var last := ""
	for cycle in 100:
		var result := store.load()
		if not result.is_ok() or not store.save(result.state, 1).is_ok():
			break
		last = RichVillage.fingerprint(result.state)
	assert_equal(last, expected, "after 100 cycles")
	assert_equal(_sandbox.read(CURRENT), _sandbox.read(BACKUP_1), "identical files")


func test_truncated_file_falls_back() -> void:
	_save_three()
	var bytes := _sandbox.read_bytes(CURRENT)
	_sandbox.remove()
	_assert_falls_back(bytes.slice(0, bytes.size() >> 1), "truncated")


func test_empty_file_falls_back() -> void:
	_assert_falls_back(PackedByteArray(), "empty")


func test_garbage_falls_back() -> void:
	_assert_falls_back("not json {".to_utf8_buffer(), "garbage")


func test_flipped_byte_in_village_falls_back() -> void:
	_save_three()
	var bytes := _sandbox.read_bytes(CURRENT)
	var offset := _sandbox.read(CURRENT).find("farmer")
	_sandbox.remove()
	bytes[offset] = bytes[offset] ^ 1
	_assert_falls_back(bytes, "flipped byte")


func test_flipped_timestamp_is_detected() -> void:
	_save_three()
	var text := _sandbox.read(CURRENT).replace("\"saved_at_unix\":1003", "\"saved_at_unix\":9003")
	_sandbox.remove()
	_assert_falls_back(text.to_utf8_buffer(), "timestamp")


func test_wrong_checksum_falls_back() -> void:
	_save_three()
	var envelope: Dictionary = JSON.parse_string(_sandbox.read(CURRENT))
	envelope["checksum"] = "0".repeat(64)
	_sandbox.remove()
	_assert_falls_back(JSON.stringify(envelope).to_utf8_buffer(), "checksum")


func test_valid_json_of_wrong_shape_falls_back() -> void:
	var shapes: Array[String] = [
		"[]",
		"7",
		"null",
		"{}",
		"{\"schema_version\":\"1\"}",
		"{\"schema_version\":1,\"saved_at_unix\":1,\"last_trusted_unix\":1,\"checksum\":1,\"header_checksum\":2,\"village\":3}",
		SaveEnvelope.compose({"amounts": []}, 1, 1, 1),
	]
	for shape in shapes:
		_assert_falls_back(shape.to_utf8_buffer(), shape.left(20))
		_sandbox.remove()


func test_every_byte_corruption_is_harmless() -> void:
	_sandbox.create_store().save(VillageState.new(), 1000)
	var original := _sandbox.read_bytes(CURRENT)
	var accepted_changes := 0
	for offset in original.size():
		var bytes := original.duplicate()
		bytes[offset] = bytes[offset] ^ 1
		var inspection := SaveEnvelope.inspect(bytes.get_string_from_utf8(), SaveMigrations.new())
		if inspection.is_valid() and (
			inspection.saved_at_unix != 1000 or inspection.state.elapsed_ms != 0
		):
			accepted_changes += 1
	assert_equal(accepted_changes, 0, "no corrupted content is accepted")


func test_all_files_corrupt() -> void:
	_save_three()
	for file_name: String in [CURRENT, BACKUP_1, BACKUP_2]:
		_sandbox.write(file_name, "broken")
	var result := _sandbox.create_store().load()
	assert_equal(result.status, LoadResult.Status.NO_VALID_SAVE, "status")
	assert_equal(result.rejections.size(), 3, "three rejections")
	assert_equal(_sandbox.files().size(), 3, "all kept")
	for file_name in _sandbox.files():
		assert_true(file_name.ends_with(".corrupt"), file_name)


func test_loss_is_still_reported_after_files_were_set_aside() -> void:
	_sandbox.write(CURRENT, "broken")
	_sandbox.create_store().load()
	var result := _sandbox.create_store().load()
	assert_equal(result.status, LoadResult.Status.NO_VALID_SAVE, "second load still reports the loss")
	assert_true(_sandbox.create_store().save(_village(7), 9000).is_ok(), "a new village can be saved")
	assert_true(_sandbox.create_store().load().is_ok(), "the new village loads normally")
	assert_true(_sandbox.has(CURRENT + ".corrupt"), "the damaged file is preserved")


func test_corrupt_files_never_overwrite_each_other() -> void:
	var store := _sandbox.create_store()
	for text: String in ["first", "second", "third"]:
		_sandbox.write(CURRENT, text)
		store.load()
	assert_equal(_sandbox.read(CURRENT + ".corrupt"), "first", "first")
	assert_equal(_sandbox.read(CURRENT + ".2.corrupt"), "second", "second")
	assert_equal(_sandbox.read(CURRENT + ".3.corrupt"), "third", "third")


func test_save_does_not_rotate_corrupt_files_into_backups() -> void:
	var store := _save_three()
	_sandbox.write(CURRENT, "broken")
	_sandbox.write(BACKUP_2, "also broken")
	assert_true(store.save(_village(4), 1004).is_ok(), "saved")
	assert_equal(_sandbox.read(CURRENT + ".corrupt"), "broken", "current kept")
	assert_equal(_sandbox.read(BACKUP_2 + ".corrupt"), "also broken", "backup kept")
	var backup := SaveEnvelope.inspect(_sandbox.read(BACKUP_1), SaveMigrations.new())
	assert_equal(backup.state.elapsed_ms, 2, "good backup survives")


func test_invalid_state_is_not_written() -> void:
	var store := _save_three()
	var before := _sandbox.read(CURRENT)
	var state := _village(4)
	state.villagers[0].home_id = 99
	var result := store.save(state, 1004)
	assert_equal(result.status, SaveResult.Status.INVALID_STATE, "status")
	assert_false(result.errors.is_empty(), "errors")
	assert_equal(_sandbox.read(CURRENT), before, "current untouched")


func test_write_failure_keeps_the_current_save() -> void:
	var store := _save_three()
	DirAccess.make_dir_absolute(_sandbox.directory.path_join(TEMPORARY))
	assert_equal(store.save(_village(4), 1004).status, SaveResult.Status.WRITE_FAILED, "status")
	assert_equal(store.load().state.elapsed_ms, 3, "previous save")


func test_newer_version_is_refused_and_preserved() -> void:
	var store := _save_three()
	var future := SaveEnvelope.compose(VillageStateCodec.encode(_village(9)), SaveMigrations.CURRENT_SCHEMA_VERSION + 1, 2000, 2000)
	_sandbox.write(CURRENT, future)
	var result := store.load()
	assert_equal(result.status, LoadResult.Status.UNSUPPORTED_VERSION, "status")
	assert_true(result.state == null, "no silent fallback to older progress")
	assert_equal(result.rejections.size(), 1, "reason reported")
	assert_equal(store.save(_village(4), 1004).status, SaveResult.Status.UNSUPPORTED_VERSION, "save")
	assert_equal(_sandbox.read(CURRENT), future, "file untouched")
	assert_equal(_sandbox.files().size(), 3, "nothing renamed")


func test_old_version_is_migrated_on_load() -> void:
	var village := VillageStateCodec.encode(_village(7))
	_sandbox.write(CURRENT, SaveEnvelope.compose(village, 1, 1000, 1000))
	var migrations := SaveMigrations.new(3)
	migrations.register(1, func(village: Dictionary) -> Dictionary:
		village["elapsed_ms"] += 10
		return village
	)
	migrations.register(2, func(village: Dictionary) -> Dictionary:
		village["elapsed_ms"] *= 2
		return village
	)
	var store := _sandbox.create_store(migrations)
	var result := store.load()
	assert_true(result.is_ok(), "loaded")
	assert_equal(result.state.elapsed_ms, 34, "both steps in order")
	store.save(result.state, 1001)
	assert_equal(int(JSON.parse_string(_sandbox.read(CURRENT))["schema_version"]), 3, "new version")


func test_missing_migration_leaves_files_alone() -> void:
	_sandbox.create_store().save(_village(7), 1000)
	var store := _sandbox.create_store(SaveMigrations.new(SaveMigrations.CURRENT_SCHEMA_VERSION + 1))
	assert_equal(store.load().status, LoadResult.Status.UNSUPPORTED_VERSION, "status")
	assert_equal(_sandbox.files(), PackedStringArray([CURRENT]), "untouched")


func test_catalog_is_applied() -> void:
	var store := _sandbox.create_store(null, RichVillage.create_catalog())
	assert_true(store.save(RichVillage.create(), 1).is_ok(), "known content")
	var state := RichVillage.create()
	state.buildings[0].definition_id = &"castle"
	assert_equal(store.save(state, 2).status, SaveResult.Status.INVALID_STATE, "unknown content")


func test_trusted_mark_never_decreases() -> void:
	var store := _sandbox.create_store()
	store.save(_village(1), 9000)
	store.save(_village(2), 100)
	var result := _sandbox.create_store().load()
	assert_equal(result.saved_at_unix, 100, "saved at follows the clock")
	assert_equal(result.last_trusted_unix, 9000, "mark is kept")
	var later := _sandbox.create_store()
	later.save(result.state, 50)
	assert_equal(later.load().last_trusted_unix, 9000, "a new store reads the mark before saving")


func test_trusted_mark_survives_a_fallback_to_an_older_backup() -> void:
	var store := _save_three()
	store.save(_village(4), 50000)
	store.save(_village(5), 10)
	_sandbox.write(CURRENT, "broken")
	var result := _sandbox.create_store().load()
	assert_equal(result.source, LoadResult.Source.BACKUP_1, "source")
	assert_equal(result.last_trusted_unix, 50000, "mark from the backup")
