extends TestCase


func _append_step(label: String) -> Callable:
	return func(village: Dictionary) -> Dictionary:
		village["trail"] = village.get("trail", "") + label
		return village


func test_current_version_needs_no_step() -> void:
	var migrations := SaveMigrations.new()
	var result := migrations.migrate({"a": 1}, SaveMigrations.CURRENT_SCHEMA_VERSION)
	assert_equal(migrations.target_version, 4, "current schema version")
	assert_true(result.is_ok(), "identity migration")
	assert_equal(result.village, {"a": 1}, "data is unchanged")


func test_steps_run_in_version_order() -> void:
	var migrations := SaveMigrations.new(4)
	assert_true(migrations.register(3, _append_step("c")), "third")
	assert_true(migrations.register(1, _append_step("a")), "first")
	assert_true(migrations.register(2, _append_step("b")), "second")
	var source := {}
	assert_equal(migrations.migrate(source, 1).village["trail"], "abc", "full chain")
	assert_equal(migrations.migrate(source, 3).village["trail"], "c", "partial chain")
	assert_true(source.is_empty(), "input is not mutated")


func test_newer_versions_are_refused() -> void:
	var migrations := SaveMigrations.new()
	var newer := SaveMigrations.CURRENT_SCHEMA_VERSION + 1
	assert_false(migrations.can_migrate(newer), "newer version cannot migrate")
	assert_false(migrations.migrate({}, newer).is_ok(), "newer version fails")


func test_gaps_and_invalid_versions_fail() -> void:
	var migrations := SaveMigrations.new(3)
	migrations.register(2, _append_step("b"))
	assert_false(migrations.migrate({}, 1).is_ok(), "missing first step")
	assert_false(migrations.migrate({}, 0).is_ok(), "version zero")
	assert_true(migrations.migrate({}, 2).is_ok(), "available suffix")


func test_registry_rejects_bad_steps() -> void:
	var migrations := SaveMigrations.new(2)
	assert_false(migrations.register(2, _append_step("x")), "beyond the target")
	assert_false(migrations.register(0, _append_step("x")), "below the oldest")
	assert_false(migrations.register(1, Callable()), "invalid callable")
	assert_true(migrations.register(1, _append_step("a")), "valid")
	assert_false(migrations.register(1, _append_step("z")), "duplicate")


func test_step_returning_nothing_useful_fails() -> void:
	var migrations := SaveMigrations.new(2)
	migrations.register(1, func(_village: Dictionary) -> Variant: return null)
	assert_false(migrations.migrate({}, 1).is_ok(), "null result")
