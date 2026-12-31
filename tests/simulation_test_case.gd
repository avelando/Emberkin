class_name SimulationTestCase
extends TestCase

const CATALOG_PATH := "res://data/catalog.tres"
const MINUTE := 60_000

var catalog: GameCatalog = load(CATALOG_PATH) as GameCatalog


func new_simulation(random_seed: int = 7) -> VillageSimulation:
	return VillageSimulation.create_new(catalog, random_seed)


func normalize(simulation: VillageSimulation) -> VillageSimulation:
	return VillageSimulation.restore(simulation.catalog, simulation.state)


func spawn(simulation: VillageSimulation, definition_id: StringName, level: int = 1) -> BuildingState:
	var cell := find_free_cell(simulation, definition_id)
	var building := BuildingState.new()
	building.id = simulation.state.next_building_id
	simulation.state.next_building_id += 1
	building.definition_id = definition_id
	building.cell = cell
	building.level = level
	simulation.state.buildings.append(building)
	normalize(simulation)
	return building


func find_free_cell(simulation: VillageSimulation, definition_id: StringName) -> Vector2i:
	var blocked := [CommandResult.Code.OUT_OF_BOUNDS, CommandResult.Code.OVERLAPS_BUILDING, CommandResult.Code.BLOCKED_TERRAIN, CommandResult.Code.NEEDS_WATER, CommandResult.Code.NEEDS_MOUNTAIN]
	var probe := VillageSimulation.restore(simulation.catalog, clone_state(simulation.state))
	for index in range(probe.state.buildings.size() - 1, -1, -1):
		var building := probe.state.buildings[index]
		if building.definition_id == definition_id and simulation.catalog.get_building(definition_id).max_count > 0:
			building.definition_id = &"house"
	for cell in cells_near_campfire(simulation.catalog.map):
		if not blocked.has(probe.check_placement(definition_id, cell).code):
			return cell
	return Vector2i(-1, -1)


func cells_near_campfire(map: MapDefinition) -> Array[Vector2i]:
	var keyed: Array[Vector3i] = []
	for y in map.size.y:
		for x in map.size.x:
			var offset := Vector2i(x, y) - map.campfire_cell
			keyed.append(Vector3i(offset.length_squared(), y, x))
	keyed.sort()
	var cells: Array[Vector2i] = []
	for key in keyed:
		cells.append(Vector2i(key.z, key.y))
	return cells


func stock_of(simulation: VillageSimulation, resource_id: StringName) -> int:
	var total := simulation.get_amount(resource_id)
	for cargo in simulation.state.cargo:
		if cargo.resource_id == resource_id:
			total += cargo.amount
	return total


func building_of(simulation: VillageSimulation, definition_id: StringName) -> BuildingState:
	for building in simulation.state.buildings:
		if building.definition_id == definition_id:
			return building
	return null


func set_amount(simulation: VillageSimulation, resource_id: StringName, amount: int) -> void:
	simulation.state.amounts[resource_id] = amount
	normalize(simulation)


func stock_up(simulation: VillageSimulation, resource_ids: Array) -> void:
	for resource_id: StringName in resource_ids:
		simulation.state.amounts[resource_id] = maxi(simulation.get_amount(resource_id), simulation.get_capacity(resource_id))
	normalize(simulation)


func sustain(simulation: VillageSimulation, duration_ms: int, resource_ids: Array = [&"grain", &"firewood"]) -> void:
	var remaining := duration_ms
	while remaining > 0:
		stock_up(simulation, resource_ids)
		var step := mini(remaining, MINUTE)
		simulation.advance(step)
		remaining -= step


func record_events(simulation: VillageSimulation) -> Array[SimulationEvent]:
	var events: Array[SimulationEvent] = []
	simulation.event_raised.connect(func(event: SimulationEvent) -> void: events.append(event))
	return events


func count_events(events: Array[SimulationEvent], kind: SimulationEvent.Kind) -> int:
	var count := 0
	for event in events:
		count += int(event.kind == kind)
	return count


func assert_ok(result: CommandResult, message: String) -> void:
	assert_equal(result.code, CommandResult.Code.OK, message)


func assert_code(result: CommandResult, code: CommandResult.Code, message: String) -> void:
	assert_equal(result.code, code, message)


func assert_valid(simulation: VillageSimulation, message: String) -> void:
	assert_equal(simulation.find_invariant_violations(), PackedStringArray(), message)


func dump_state(state: VillageState) -> String:
	return var_to_str(_to_plain(state))


func clone_state(state: VillageState) -> VillageState:
	return _clone(state) as VillageState


func _script_properties(object: Object) -> PackedStringArray:
	var names: PackedStringArray = []
	for property: Dictionary in object.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names.append(property["name"])
	return names


func _to_plain(value: Variant) -> Variant:
	if value is Object:
		var fields := {}
		for property in _script_properties(value):
			fields[property] = _to_plain(value.get(property))
		return fields
	if value is Array:
		return value.map(_to_plain)
	if value is Dictionary:
		var keys: Array = value.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		var entries := []
		for key: Variant in keys:
			entries.append([str(key), value[key]])
		return entries
	return value


func _clone(value: Variant) -> Variant:
	if value is Object:
		var copy: Object = (value.get_script() as GDScript).new()
		for property in _script_properties(value):
			copy.set(property, _clone(value.get(property)))
		return copy
	if value is Array:
		var list: Array = value.duplicate()
		for index in list.size():
			list[index] = _clone(list[index])
		return list
	if value is Dictionary:
		return value.duplicate()
	return value
