class_name MapFixtures
extends RefCounted


static func create_catalog() -> GameCatalog:
	var catalog := GameCatalog.new()
	catalog.balance = BalanceDefinition.new()
	catalog.map = MapDefinition.new()
	catalog.map.size = Vector2i(16, 16)
	catalog.map.water_cells = [Vector2i(1, 1), Vector2i(2, 1)]
	catalog.map.tree_cells = [Vector2i(12, 2)]
	catalog.buildings = [
		create_building(&"house", Vector2i(2, 2), 2),
		create_building(&"farm", Vector2i(3, 3), 2),
	]
	return catalog


static func create_building(id: StringName, footprint: Vector2i, levels: int) -> BuildingDefinition:
	var definition := BuildingDefinition.new()
	definition.id = id
	definition.footprint = footprint
	for level in levels:
		definition.levels.append(BuildingLevelDefinition.new())
	return definition


static func building(id: int, definition_id: StringName, cell: Vector2i, level: int = 1) -> BuildingState:
	var state := BuildingState.new()
	state.id = id
	state.definition_id = definition_id
	state.cell = cell
	state.level = level
	return state


static func construction(stages_consumed: int, target_level: int) -> ConstructionState:
	var state := ConstructionState.new()
	state.stages_consumed = stages_consumed
	state.target_level = target_level
	return state


static func tree(id: int, cell: Vector2i, growth_done: int = 100) -> TreeState:
	var state := TreeState.new()
	state.id = id
	state.cell = cell
	state.growth_done = growth_done
	state.growth_required = 100
	return state


static func texture(width: int, height: int, color: Color = Color.WHITE) -> ImageTexture:
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)


static func scene_root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


static func create_map(catalog: GameCatalog) -> VillageMap:
	var scene: PackedScene = load("res://src/presentation/map/village_map.tscn")
	var map: VillageMap = scene.instantiate()
	scene_root().add_child(map)
	map.configure(catalog)
	return map
