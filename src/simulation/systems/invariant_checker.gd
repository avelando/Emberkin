class_name InvariantChecker
extends RefCounted

var _context: SimulationContext
var _ledger: ResourceLedger
var _workforce: WorkforceSystem
var _violations: PackedStringArray = []


func _init(context: SimulationContext, ledger: ResourceLedger, workforce: WorkforceSystem) -> void:
	_context = context
	_ledger = ledger
	_workforce = workforce


func find_violations() -> PackedStringArray:
	_violations = PackedStringArray()
	_check_resources()
	_check_unique_ids()
	_check_workplaces()
	_check_distribution()
	_check_homes()
	_check_buildings()
	_check_trees()
	_check_meals()
	_check_evolution()
	_check_spots()
	_check_cargo()
	_check_roads()
	return _violations


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_violations.append(message)


func _check_resources() -> void:
	var expected: Dictionary[StringName, int] = {}
	for building in _context.state.buildings:
		if building.construction != null:
			for resource_id in building.construction.reserved:
				expected[resource_id] = expected.get(resource_id, 0) + building.construction.reserved[resource_id]
	for definition in _context.catalog.resources:
		var id := definition.id
		var amount := _ledger.get_amount(id)
		var reserved := _ledger.get_reserved(id)
		var limit := maxi(_ledger.get_capacity(id), int(_context.state.overflow_allowance.get(id, 0)))
		_expect(amount >= 0, "negative amount of %s" % id)
		_expect(reserved >= 0, "negative reservation of %s" % id)
		_expect(reserved <= amount, "reservation of %s exceeds amount" % id)
		_expect(amount <= limit, "amount of %s exceeds capacity" % id)
		_expect(reserved == expected.get(id, 0), "reservation of %s does not match constructions" % id)


func _check_unique_ids() -> void:
	_check_ids(_context.state.villagers, _context.state.next_villager_id, "villager")
	_check_ids(_context.state.buildings, _context.state.next_building_id, "building")
	_check_ids(_context.state.trees, _context.state.trees.size() + 1, "tree")


func _check_ids(entries: Array, next_id: int, label: String) -> void:
	var previous := 0
	for entry: Object in entries:
		var id: int = entry.get(&"id")
		_expect(id > previous and id < next_id, "%s id %d is duplicated or out of order" % [label, id])
		previous = id


func _check_workplaces() -> void:
	var producers: Dictionary[int, int] = {}
	var builders: Dictionary[int, int] = {}
	for villager in _context.state.villagers:
		if villager.profession_id != &"":
			_expect(_context.catalog.get_profession(villager.profession_id) != null, "villager %d has an unknown profession" % villager.id)
		if not villager.is_working():
			continue
		var building := _context.state.find_building(villager.workplace_id)
		if building == null:
			_expect(false, "villager %d works at a missing building" % villager.id)
			continue
		if villager.profession_id == SimulationContext.BUILDER_PROFESSION:
			builders[building.id] = builders.get(building.id, 0) + 1
		else:
			var profession_id := _context.get_building_definition(building.definition_id).profession_id
			_expect(profession_id == villager.profession_id, "villager %d has the wrong profession for its workplace" % villager.id)
			producers[building.id] = producers.get(building.id, 0) + 1
	for building in _context.state.buildings:
		_expect(producers.get(building.id, 0) <= _workforce.get_production_slots(building), "building %d exceeds worker slots" % building.id)
		_expect(builders.get(building.id, 0) <= _workforce.get_builder_slots(building), "building %d exceeds builder slots" % building.id)


func _check_distribution() -> void:
	var workers: Dictionary[int, int] = {}
	var waiting: Dictionary[StringName, bool] = {}
	for villager in _context.state.villagers:
		if villager.profession_id == SimulationContext.BUILDER_PROFESSION:
			continue
		if villager.is_working():
			workers[villager.workplace_id] = workers.get(villager.workplace_id, 0) + 1
		else:
			waiting[villager.profession_id] = true
	var posts: Array[BuildingState] = []
	for building in _context.state.buildings:
		if _workforce.get_production_slots(building) > 0:
			posts.append(building)
	for building in posts:
		var profession_id := _context.get_building_definition(building.definition_id).profession_id
		if workers.get(building.id, 0) >= _workforce.get_production_slots(building):
			continue
		_expect(not waiting.has(profession_id), "building %d has a free post while %s wait" % [building.id, profession_id])
		var productive := _workforce.is_productive(building)
		for other in posts:
			if _context.get_building_definition(other.definition_id).profession_id != profession_id:
				continue
			var crowd: int = workers.get(other.id, 0)
			if productive:
				var limit: int = workers.get(building.id, 0) + 1 if _workforce.is_productive(other) else 0
				_expect(crowd <= limit, "building %d is short of people while %d is crowded" % [building.id, other.id])


func _check_homes() -> void:
	var residents: Dictionary[int, int] = {}
	var camping := 0
	for villager in _context.state.villagers:
		if not villager.has_home():
			camping += 1
			continue
		var building := _context.state.find_building(villager.home_id)
		_expect(building != null and building.level > 0, "villager %d lives in a missing building" % villager.id)
		residents[villager.home_id] = residents.get(villager.home_id, 0) + 1
	_expect(camping <= _context.catalog.balance.camp_capacity, "camp capacity exceeded")
	for building in _context.state.buildings:
		if building.level > 0:
			var capacity := _context.get_level_definition(building).housing_capacity
			_expect(residents.get(building.id, 0) <= capacity, "building %d exceeds housing capacity" % building.id)


func _check_buildings() -> void:
	var stages := _context.catalog.balance.construction_stages
	for building in _context.state.buildings:
		var definition := _context.get_building_definition(building.definition_id)
		_expect(definition != null and building.level >= 0 and building.level <= definition.get_max_level(), "building %d has an invalid level" % building.id)
		_expect(building.level > 0 or building.construction != null, "building %d is empty and not under construction" % building.id)
		_expect(building.work_done >= 0, "building %d has negative work" % building.id)
		var construction := building.construction
		if construction != null:
			_expect(construction.target_level == building.level + 1, "building %d has an invalid target level" % building.id)
			_expect(construction.stages_consumed <= stages, "building %d consumed too many stages" % building.id)
			_expect(construction.work_done <= construction.work_required * construction.stages_consumed / stages, "building %d worked ahead of its materials" % building.id)


func _check_meals() -> void:
	for resource_id in _context.state.last_meal:
		_expect(_context.food_ids.has(resource_id), "village ate something that is not food")
		_expect(_context.state.last_meal[resource_id] >= 0, "negative meal of %s" % resource_id)
	var eaten: Dictionary[StringName, int] = {}
	for building in _context.state.buildings:
		var served := 0
		for resource_id in building.last_meal:
			_expect(_context.food_ids.has(resource_id), "building %d ate something that is not food" % building.id)
			_expect(building.last_meal[resource_id] > 0, "building %d has an empty meal entry" % building.id)
			served += building.last_meal[resource_id]
			eaten[resource_id] = eaten.get(resource_id, 0) + building.last_meal[resource_id]
		if served > 0:
			var capacity := _context.get_level_definition(building).housing_capacity if building.level > 0 else 0
			_expect(served <= capacity, "building %d ate more than it houses" % building.id)


func _check_evolution() -> void:
	for building in _context.state.buildings:
		var definition := _context.get_building_definition(building.definition_id)
		var next := definition.get_level(building.level + 1) if definition.evolves_automatically else null
		var goal := next.evolution_seconds * 1000 if next != null else 0
		_expect(building.evolution_ms >= 0 and building.evolution_ms <= goal, "building %d has invalid evolution progress" % building.id)


func _check_spots() -> void:
	for spot in _context.state.spots:
		var definition := _context.catalog.get_spot(spot.kind)
		_expect(definition != null and spot.amount >= 0 and spot.amount <= definition.maximum, "spot %d holds an invalid amount" % spot.id)
		_expect(spot.updated_ms >= 0 and spot.updated_ms <= _context.state.elapsed_ms, "spot %d is from the future" % spot.id)


func _check_cargo() -> void:
	_check_ids(_context.state.cargo, _context.state.next_cargo_id, "cargo")
	for cargo in _context.state.cargo:
		_expect(cargo.amount > 0, "cargo %d is empty" % cargo.id)
		_expect(cargo.arrival_ms > _context.state.elapsed_ms, "cargo %d should have arrived" % cargo.id)
		_expect(cargo.departure_ms <= _context.state.elapsed_ms, "cargo %d left in the future" % cargo.id)


func _check_roads() -> void:
	var covered: Dictionary[Vector2i, bool] = {}
	for building in _context.state.buildings:
		var area := Rect2i(building.cell, _context.get_building_definition(building.definition_id).footprint)
		for x in range(area.position.x, area.end.x):
			for y in range(area.position.y, area.end.y):
				covered[Vector2i(x, y)] = true
	var seen: Dictionary[Vector2i, bool] = {}
	for road in _context.state.roads:
		_expect(_context.catalog.get_road(road.road_id) != null, "unknown road at %s" % road.cell)
		_expect(not seen.has(road.cell) and not covered.has(road.cell), "road at %s overlaps" % road.cell)
		seen[road.cell] = true


func _check_trees() -> void:
	for tree in _context.state.trees:
		if tree.reserved_by == -1:
			continue
		var building := _context.state.find_building(tree.reserved_by)
		_expect(building != null and building.target_tree_id == tree.id, "tree %d has a stale reservation" % tree.id)
	for building in _context.state.buildings:
		if building.target_tree_id == -1:
			continue
		var found := false
		for tree in _context.state.trees:
			found = found or (tree.id == building.target_tree_id and tree.reserved_by == building.id)
		_expect(found, "building %d targets a tree it did not reserve" % building.id)
