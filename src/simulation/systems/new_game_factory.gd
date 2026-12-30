class_name NewGameFactory
extends RefCounted


static func create_state(catalog: GameCatalog, random_seed: int) -> VillageState:
	var state := VillageState.new()
	state.random_seed = random_seed
	state.random_state = random_seed & PopulationSystem.RANDOM_MASK
	for resource in catalog.resources:
		state.amounts[resource.id] = resource.initial_amount
		state.reserved[resource.id] = 0
		state.protected_stock[resource.id] = resource.default_protected_stock
	_add_building(state, &"campfire", catalog.map.campfire_cell)
	_add_building(state, &"warehouse", catalog.map.warehouse_cell)
	var growth := catalog.balance.tree_growth_seconds * SimulationContext.WORK_SCALE
	for index in catalog.map.tree_cells.size():
		var tree := TreeState.new()
		tree.id = index + 1
		tree.cell = catalog.map.tree_cells[index]
		tree.growth_required = growth
		tree.growth_done = growth
		state.trees.append(tree)
	var context := SimulationContext.new(catalog, state)
	var population := PopulationSystem.new(context, ResourceLedger.new(context))
	for index in catalog.balance.initial_population:
		population.add_villager()
	return state


static func _add_building(state: VillageState, definition_id: StringName, cell: Vector2i) -> void:
	var building := BuildingState.new()
	building.id = state.next_building_id
	state.next_building_id += 1
	building.definition_id = definition_id
	building.cell = cell
	building.level = 1
	state.buildings.append(building)
