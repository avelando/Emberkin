class_name VillageReferenceValidator
extends RefCounted


static func validate(state: VillageState) -> PackedStringArray:
	var errors: PackedStringArray = []
	var building_ids := _collect_ids(state.buildings, state.next_building_id, "building", errors)
	var tree_ids := _collect_ids(state.trees, VillageStateSchema.MAXIMUM_EXACT_INTEGER, "tree", errors)
	_collect_ids(state.villagers, state.next_villager_id, "villager", errors)
	_collect_ids(state.spots, VillageStateSchema.MAXIMUM_EXACT_INTEGER, "gathering spot", errors)
	_check_reservations(state, errors)
	_check_villagers(state, building_ids, errors)
	_check_buildings(state, tree_ids, errors)
	_check_trees(state, building_ids, errors)
	_check_hauling(state, errors)
	return errors


static func _collect_ids(
	entities: Array, next_id: int, label: String, errors: PackedStringArray
) -> Dictionary:
	var ids := {}
	for entity: RefCounted in entities:
		var id: int = entity.get(&"id")
		if ids.has(id):
			errors.append("duplicate %s id %d" % [label, id])
		if id >= next_id:
			errors.append("%s id %d is not below the next id %d" % [label, id, next_id])
		ids[id] = true
	return ids


static func _check_reservations(state: VillageState, errors: PackedStringArray) -> void:
	for resource_id: StringName in state.reserved:
		if state.reserved[resource_id] > state.amounts.get(resource_id, 0):
			errors.append("reserved %s exceeds the stored amount" % resource_id)


static func _check_villagers(
	state: VillageState, building_ids: Dictionary, errors: PackedStringArray
) -> void:
	for villager in state.villagers:
		if villager.workplace_id != VillagerState.UNASSIGNED and not building_ids.has(villager.workplace_id):
			errors.append("villager %d works at a missing building" % villager.id)
		if villager.home_id != VillagerState.UNASSIGNED and not building_ids.has(villager.home_id):
			errors.append("villager %d lives in a missing building" % villager.id)


static func _check_buildings(
	state: VillageState, tree_ids: Dictionary, errors: PackedStringArray
) -> void:
	var sequences := {}
	for building in state.buildings:
		if building.definition_id == &"":
			errors.append("building %d has no definition" % building.id)
		if building.target_tree_id != -1 and not tree_ids.has(building.target_tree_id):
			errors.append("building %d targets a missing tree" % building.id)
		if building.construction == null:
			continue
		var sequence := building.construction.sequence
		if sequences.has(sequence):
			errors.append("duplicate construction sequence %d" % sequence)
		if sequence >= state.next_construction_sequence:
			errors.append("construction sequence %d is not below the next one" % sequence)
		sequences[sequence] = true


static func _check_hauling(state: VillageState, errors: PackedStringArray) -> void:
	var cargo_ids := {}
	for cargo in state.cargo:
		if cargo_ids.has(cargo.id) or cargo.id >= state.next_cargo_id:
			errors.append("cargo id %d is duplicated or not below the next one" % cargo.id)
		cargo_ids[cargo.id] = true
		if cargo.arrival_ms < cargo.departure_ms:
			errors.append("cargo %d arrives before it leaves" % cargo.id)
	var cells := {}
	for road in state.roads:
		if cells.has(road.cell):
			errors.append("two roads share cell %s" % road.cell)
		cells[road.cell] = true


static func _check_trees(
	state: VillageState, building_ids: Dictionary, errors: PackedStringArray
) -> void:
	for tree in state.trees:
		if tree.reserved_by != -1 and not building_ids.has(tree.reserved_by):
			errors.append("tree %d is reserved by a missing building" % tree.id)
