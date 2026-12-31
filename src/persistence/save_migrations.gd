class_name SaveMigrations
extends RefCounted

const CURRENT_SCHEMA_VERSION := 4
const OLDEST_SCHEMA_VERSION := 1
const CATALOG_PATH := "res://data/catalog.tres"
const VERSION_TWO_PATH := "res://data/legacy/catalog_v2.tres"

var target_version: int
var _steps: Dictionary[int, Callable] = {}


func _init(migration_target_version: int = CURRENT_SCHEMA_VERSION) -> void:
	target_version = migration_target_version


static func current(catalog: GameCatalog = null) -> SaveMigrations:
	var usable := catalog if catalog != null and catalog.balance != null else load(CATALOG_PATH) as GameCatalog
	var migrations := SaveMigrations.new()
	var households := HouseholdMigration.new(load(VERSION_TWO_PATH) as GameCatalog)
	var island := IslandMigration.new(usable)
	migrations.register(1, func(village: Dictionary) -> Variant: return households.apply(village))
	migrations.register(2, func(village: Dictionary) -> Variant: return island.migrate(village))
	var hauling := HaulingMigration.new()
	migrations.register(3, func(village: Dictionary) -> Variant: return hauling.migrate(village))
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
