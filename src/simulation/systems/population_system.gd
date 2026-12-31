class_name PopulationSystem
extends RefCounted

const RANDOM_MULTIPLIER: int = 1103515245
const RANDOM_INCREMENT: int = 12345
const RANDOM_MASK: int = 0x7fffffff
const APPEARANCE_ATTEMPTS: int = 16

var _context: SimulationContext
var _ledger: ResourceLedger


func _init(context: SimulationContext, ledger: ResourceLedger) -> void:
	_context = context
	_ledger = ledger


func get_housing_capacity() -> int:
	var capacity := 0
	for building in _context.state.buildings:
		if building.level > 0:
			capacity += _context.get_level_definition(building).housing_capacity
	return capacity


func assign_homes() -> void:
	var free: Dictionary[int, int] = {}
	for building in _context.state.buildings:
		if building.level > 0:
			var capacity := _context.get_level_definition(building).housing_capacity
			if capacity > 0:
				free[building.id] = capacity
	var homeless: Array[VillagerState] = []
	for villager in _context.state.villagers:
		if free.get(villager.home_id, 0) > 0:
			free[villager.home_id] -= 1
		else:
			villager.home_id = VillagerState.UNASSIGNED
			homeless.append(villager)
	for villager in homeless:
		for home_id: int in free:
			if free[home_id] > 0:
				free[home_id] -= 1
				villager.home_id = home_id
				break


func can_welcome(comfort_permille: int) -> bool:
	var balance := _context.catalog.balance
	var population := _context.state.villagers.size()
	if population >= balance.max_population or comfort_permille < balance.arrival_minimum_comfort_permille:
		return false
	if _ledger.get_available_total(_context.food_ids) < balance.arrival_minimum_food_per_villager * population:
		return false
	return population < get_housing_capacity()


func count_residents() -> Dictionary[int, int]:
	var residents: Dictionary[int, int] = {}
	for villager in _context.state.villagers:
		if villager.has_home():
			residents[villager.home_id] = residents.get(villager.home_id, 0) + 1
	return residents


func get_households() -> Array[BuildingState]:
	var households: Array[BuildingState] = []
	for building in _context.state.buildings:
		if building.level > 0 and _context.get_level_definition(building).housing_capacity > 0:
			households.append(building)
	return households


func get_time_to_arrival() -> int:
	var interval := _context.catalog.balance.arrival_interval_seconds * 1000
	return maxi(1, interval - _context.state.arrival_elapsed_ms)


func resolve_arrival(comfort_permille: int) -> bool:
	if _context.state.arrival_elapsed_ms < _context.catalog.balance.arrival_interval_seconds * 1000:
		return false
	_context.state.arrival_elapsed_ms = 0
	if not can_welcome(comfort_permille):
		return false
	var villager := add_villager()
	_context.raise_event(SimulationEvent.Kind.VILLAGER_ARRIVED, {"villager_id": villager.id})
	return true


func add_villager() -> VillagerState:
	var villager := VillagerState.new()
	villager.id = _context.state.next_villager_id
	_context.state.next_villager_id += 1
	villager.given_name = _pick_name(villager.id)
	villager.appearance = _pick_appearance()
	_context.state.villagers.append(villager)
	return villager


func get_summary(workforce: WorkforceSystem) -> Dictionary:
	var professions := {}
	for profession in _context.catalog.professions:
		professions[profession.id] = {"assigned": 0, "active": 0, "idle": 0, "slots": 0}
	var total_slots := 0
	for building in _context.state.buildings:
		var production_slots := workforce.get_production_slots(building)
		var builder_slots := workforce.get_builder_slots(building)
		total_slots += production_slots + builder_slots
		var profession_id := _context.get_building_definition(building.definition_id).profession_id
		if professions.has(profession_id):
			professions[profession_id]["slots"] += production_slots
		if professions.has(SimulationContext.BUILDER_PROFESSION):
			professions[SimulationContext.BUILDER_PROFESSION]["slots"] += builder_slots
	var unassigned := 0
	var active := 0
	var idle := 0
	var housed := 0
	var without_clothes := 0
	for villager in _context.state.villagers:
		var working := villager.is_working()
		active += int(working)
		housed += int(villager.has_home())
		without_clothes += int(not villager.has_winter_clothes)
		if villager.profession_id == &"":
			unassigned += 1
			continue
		idle += int(not working)
		var entry: Dictionary = professions[villager.profession_id]
		entry["assigned"] += 1
		entry["active" if working else "idle"] += 1
	var total := _context.state.villagers.size()
	return {
		"total": total,
		"unassigned": unassigned,
		"active": active,
		"idle": idle,
		"total_slots": total_slots,
		"occupied_slots": active,
		"housing_capacity": get_housing_capacity(),
		"housed": housed,
		"camping": total - housed,
		"without_winter_clothes": without_clothes,
		"professions": professions,
	}


static func next_state(value: int) -> int:
	return (value * RANDOM_MULTIPLIER + RANDOM_INCREMENT) & RANDOM_MASK


func _next_random(bound: int) -> int:
	_context.state.random_state = next_state(_context.state.random_state)
	return (_context.state.random_state >> 16) % maxi(1, bound)


func _pick_name(villager_id: int) -> String:
	var taken := {}
	for villager in _context.state.villagers:
		taken[villager.given_name] = true
	var unused: PackedStringArray = []
	for given_name in _context.catalog.balance.villager_names:
		if not taken.has(given_name):
			unused.append(given_name)
	if unused.is_empty():
		return "%d" % villager_id
	return unused[_next_random(unused.size())]


func _pick_appearance() -> Dictionary[StringName, int]:
	var variants := _context.catalog.balance.appearance_variants
	var appearance: Dictionary[StringName, int] = {}
	for attempt in APPEARANCE_ATTEMPTS:
		for feature in variants:
			appearance[feature] = _next_random(variants[feature])
		if not _is_appearance_taken(appearance):
			break
	return appearance


func _is_appearance_taken(appearance: Dictionary[StringName, int]) -> bool:
	for villager in _context.state.villagers:
		if villager.appearance == appearance:
			return true
	return false
