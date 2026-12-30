class_name SaveEnvelope
extends RefCounted


static func compose(
	village: Dictionary, schema_version: int, saved_at_unix: int, last_trusted_unix: int
) -> String:
	var village_text := JSON.stringify(village, "", false)
	var checksum := village_text.sha256_text()
	return JSON.stringify({
		"schema_version": schema_version,
		"saved_at_unix": saved_at_unix,
		"last_trusted_unix": last_trusted_unix,
		"checksum": checksum,
		"header_checksum": _header_checksum(schema_version, saved_at_unix, last_trusted_unix, checksum),
		"village": village_text,
	}, "", false)


static func inspect(
	text: String, migrations: SaveMigrations, catalog: GameCatalog = null
) -> SaveInspection:
	if text.is_empty():
		return _invalid("file is empty")
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return _invalid("file is not valid JSON")
	if not parser.data is Dictionary:
		return _invalid("envelope is not an object")
	var envelope: Dictionary = parser.data
	for key: String in ["schema_version", "saved_at_unix", "last_trusted_unix"]:
		if not VillageStateCodec.is_integer_between(
			envelope.get(key), 0, VillageStateSchema.MAXIMUM_EXACT_INTEGER
		):
			return _invalid("envelope field %s is missing or invalid" % key)
	for key: String in ["checksum", "header_checksum", "village"]:
		if not envelope.get(key) is String:
			return _invalid("envelope field %s is missing or invalid" % key)
	return _inspect_content(envelope, migrations, catalog)


static func _inspect_content(
	envelope: Dictionary, migrations: SaveMigrations, catalog: GameCatalog
) -> SaveInspection:
	var schema_version := int(envelope["schema_version"])
	var saved_at_unix := int(envelope["saved_at_unix"])
	var last_trusted_unix := int(envelope["last_trusted_unix"])
	var checksum: String = envelope["checksum"]
	var village_text: String = envelope["village"]
	var header := _header_checksum(schema_version, saved_at_unix, last_trusted_unix, checksum)
	if envelope["header_checksum"] != header:
		return _invalid("header checksum mismatch")
	if schema_version > migrations.target_version:
		return SaveInspection.rejected(
			SaveInspection.Status.UNSUPPORTED_VERSION,
			"schema version %d is newer than %d" % [schema_version, migrations.target_version]
		)
	if village_text.sha256_text() != checksum:
		return _invalid("village checksum mismatch")
	var parser := JSON.new()
	if parser.parse(village_text) != OK or not parser.data is Dictionary:
		return _invalid("village is not a JSON object")
	if not migrations.can_migrate(schema_version):
		return SaveInspection.rejected(
			SaveInspection.Status.UNSUPPORTED_VERSION,
			"no migration path from schema version %d" % schema_version
		)
	var migration := migrations.migrate(parser.data, schema_version)
	if not migration.is_ok():
		return _invalid(migration.error)
	var decoded := VillageStateCodec.decode(migration.village, catalog)
	if not decoded.is_ok():
		return _invalid("; ".join(decoded.errors))
	var inspection := SaveInspection.new()
	inspection.state = decoded.state
	inspection.schema_version = schema_version
	inspection.saved_at_unix = saved_at_unix
	inspection.last_trusted_unix = last_trusted_unix
	return inspection


static func _header_checksum(
	schema_version: int, saved_at_unix: int, last_trusted_unix: int, checksum: String
) -> String:
	return ("%d:%d:%d:%s" % [schema_version, saved_at_unix, last_trusted_unix, checksum]).sha256_text()


static func _invalid(reason: String) -> SaveInspection:
	return SaveInspection.rejected(SaveInspection.Status.INVALID, reason)
