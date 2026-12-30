class_name VillageStateCodec
extends RefCounted

const MINIMUM_WIDE_DIGITS := "9223372036854775808"
const MAXIMUM_WIDE_DIGITS := "9223372036854775807"


static func encode(state: VillageState) -> Dictionary:
	return _encode_entity(state, VillageStateSchema.VILLAGE)


static func decode(data: Variant, catalog: GameCatalog = null) -> VillageDecodeResult:
	var result := VillageDecodeResult.new()
	var state := _decode_entity(data, VillageStateSchema.VILLAGE, "village", result.errors) as VillageState
	if result.errors.is_empty():
		result.errors.append_array(VillageReferenceValidator.validate(state))
	if result.errors.is_empty() and catalog != null:
		result.errors.append_array(VillageCatalogValidator.validate(state, catalog))
	if result.errors.is_empty():
		result.state = state
	return result


static func _encode_entity(source: RefCounted, entity: StringName) -> Dictionary:
	var encoded := {}
	var fields: Dictionary = VillageStateSchema.FIELDS[entity]
	for field: StringName in fields:
		encoded[String(field)] = _encode_value(source.get(field), fields[field])
	return encoded


static func _encode_value(value: Variant, rule: Array) -> Variant:
	var kind: VillageStateSchema.Kind = rule[0]
	match kind:
		VillageStateSchema.Kind.WIDE_INTEGER:
			return str(value)
		VillageStateSchema.Kind.NAME:
			return String(value as StringName)
		VillageStateSchema.Kind.CELL:
			var cell: Vector2i = value
			return [cell.x, cell.y]
		VillageStateSchema.Kind.COUNTS:
			var counts: Dictionary = value
			var encoded_counts := {}
			for key: StringName in counts:
				encoded_counts[String(key)] = counts[key]
			return encoded_counts
		VillageStateSchema.Kind.ENTITY_LIST:
			var encoded_list: Array = []
			for item: RefCounted in value as Array:
				encoded_list.append(_encode_entity(item, rule[1]))
			return encoded_list
		VillageStateSchema.Kind.OPTIONAL_ENTITY:
			return null if value == null else _encode_entity(value, rule[1])
	return value


static func _decode_entity(
	data: Variant, entity: StringName, path: String, errors: PackedStringArray
) -> RefCounted:
	if not data is Dictionary:
		errors.append("%s: expected an object" % path)
		return null
	var source: Dictionary = data
	var fields: Dictionary = VillageStateSchema.FIELDS[entity]
	for key: Variant in source:
		if not (key is String or key is StringName) or not fields.has(StringName(key)):
			errors.append("%s: unknown field %s" % [path, key])
	var target := VillageStateSchema.create_entity(entity)
	for field: StringName in fields:
		var field_path := "%s.%s" % [path, field]
		if not source.has(String(field)):
			errors.append("%s: missing" % field_path)
			continue
		_decode_field(target, field, source[String(field)], fields[field], field_path, errors)
	return target


static func _decode_field(
	target: RefCounted,
	field: StringName,
	value: Variant,
	rule: Array,
	path: String,
	errors: PackedStringArray
) -> void:
	var kind: VillageStateSchema.Kind = rule[0]
	match kind:
		VillageStateSchema.Kind.INTEGER:
			if is_integer_between(value, rule[1], rule[2]):
				target.set(field, int(value))
			else:
				errors.append("%s: expected an integer from %d to %d" % [path, rule[1], rule[2]])
		VillageStateSchema.Kind.WIDE_INTEGER:
			if _is_wide_integer(value):
				target.set(field, (value as String).to_int())
			else:
				errors.append("%s: expected a 64-bit integer string" % path)
		VillageStateSchema.Kind.FLAG:
			if value is bool:
				target.set(field, value)
			else:
				errors.append("%s: expected a boolean" % path)
		VillageStateSchema.Kind.TEXT, VillageStateSchema.Kind.NAME:
			if value is String or value is StringName:
				target.set(field, value)
			else:
				errors.append("%s: expected a string" % path)
		VillageStateSchema.Kind.CELL:
			_decode_cell(target, field, value, path, errors)
		VillageStateSchema.Kind.COUNTS:
			_decode_counts(target.get(field), value, path, errors)
		VillageStateSchema.Kind.ENTITY_LIST:
			_decode_list(target.get(field), value, rule[1], path, errors)
		VillageStateSchema.Kind.OPTIONAL_ENTITY:
			if value != null:
				target.set(field, _decode_entity(value, rule[1], path, errors))


static func _decode_cell(
	target: RefCounted, field: StringName, value: Variant, path: String, errors: PackedStringArray
) -> void:
	if value is Array and value.size() == 2 and _is_coordinate(value[0]) and _is_coordinate(value[1]):
		target.set(field, Vector2i(int(value[0]), int(value[1])))
	else:
		errors.append("%s: expected [x, y]" % path)


static func _decode_counts(
	target: Dictionary, value: Variant, path: String, errors: PackedStringArray
) -> void:
	if not value is Dictionary:
		errors.append("%s: expected an object" % path)
		return
	var source: Dictionary = value
	for key: Variant in source:
		if not (key is String or key is StringName):
			errors.append("%s: keys must be strings" % path)
		elif not is_integer_between(source[key], 0, VillageStateSchema.MAXIMUM_EXACT_INTEGER):
			errors.append("%s.%s: expected a non-negative integer" % [path, key])
		else:
			target[StringName(key)] = int(source[key])


static func _decode_list(
	target: Array, value: Variant, entity: StringName, path: String, errors: PackedStringArray
) -> void:
	if not value is Array:
		errors.append("%s: expected an array" % path)
		return
	var source: Array = value
	for index in source.size():
		var item := _decode_entity(source[index], entity, "%s[%d]" % [path, index], errors)
		if item != null:
			target.append(item)


static func is_integer_between(value: Variant, minimum: int, maximum: int) -> bool:
	if value is int:
		return value >= minimum and value <= maximum
	if not value is float:
		return false
	var number: float = value
	if not is_finite(number) or number != floorf(number):
		return false
	if absf(number) > float(VillageStateSchema.MAXIMUM_EXACT_INTEGER):
		return false
	return int(number) >= minimum and int(number) <= maximum


static func _is_coordinate(value: Variant) -> bool:
	return is_integer_between(value, -2147483648, 2147483647)


static func _is_wide_integer(value: Variant) -> bool:
	if not value is String:
		return false
	var text: String = value
	var is_negative := text.begins_with("-")
	var digits := text.substr(1) if is_negative else text
	if digits.is_empty() or digits.length() > MAXIMUM_WIDE_DIGITS.length():
		return false
	for character in digits:
		if character < "0" or character > "9":
			return false
	if digits.length() > 1 and digits.begins_with("0"):
		return false
	if digits.length() < MAXIMUM_WIDE_DIGITS.length():
		return true
	return digits <= (MINIMUM_WIDE_DIGITS if is_negative else MAXIMUM_WIDE_DIGITS)
