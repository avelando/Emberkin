class_name SaveMigrations
extends RefCounted

const CURRENT_SCHEMA_VERSION := 2
const OLDEST_SCHEMA_VERSION := 1
const BALANCE_PATH := "res://data/balance.tres"

var target_version: int
var _steps: Dictionary[int, Callable] = {}


func _init(migration_target_version: int = CURRENT_SCHEMA_VERSION) -> void:
	target_version = migration_target_version


static func current(balance: BalanceDefinition = null) -> SaveMigrations:
	var counts := balance if balance != null else load(BALANCE_PATH) as BalanceDefinition
	var migrations := SaveMigrations.new()
	var households := HouseholdMigration.new(counts.appearance_variants)
	migrations.register(1, func(village: Dictionary) -> Variant: return households.apply(village))
	return migrations


func register(from_version: int, step: Callable) -> bool:
	if _steps.has(from_version) or not step.is_valid():
		return false
	if from_version < OLDEST_SCHEMA_VERSION or from_version >= target_version:
		return false
	_steps[from_version] = step
	return true


func can_migrate(from_version: int) -> bool:
	if from_version < OLDEST_SCHEMA_VERSION or from_version > target_version:
		return false
	for version in range(from_version, target_version):
		if not _steps.has(version):
			return false
	return true


func migrate(village: Dictionary, from_version: int) -> MigrationResult:
	if from_version > target_version:
		return MigrationResult.failure("version %d is newer than %d" % [from_version, target_version])
	if not can_migrate(from_version):
		return MigrationResult.failure("no migration path from version %d" % from_version)
	var result := MigrationResult.new()
	result.village = village.duplicate(true)
	for version in range(from_version, target_version):
		var migrated: Variant = _steps[version].call(result.village)
		if not migrated is Dictionary:
			return MigrationResult.failure("migration from version %d failed" % version)
		result.village = migrated
	return result
