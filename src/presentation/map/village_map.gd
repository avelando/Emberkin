class_name VillageMap
extends Node2D

const NOTHING := -1

@export_group("World textures")
@export var ground_texture: Texture2D
@export var water_texture: Texture2D
@export var mountain_texture: Texture2D
@export var sapling_texture: Texture2D
@export var young_tree_texture: Texture2D
@export var mature_tree_texture: Texture2D
@export var stump_texture: Texture2D
@export var tree_trunk_texture: Texture2D
@export var tree_canopy_texture: Texture2D
@export var tree_snow_texture: Texture2D
@export var building_snow_textures: Dictionary[String, Texture2D] = {}
@export var construction_textures: Array[Texture2D] = []

@export_group("Missing texture colors")
@export var ground_color := Color("e8efdc")
@export var water_color := Color("6fa8c9")
@export var mountain_color := Color("8d8a86")
@export var spot_color := Color("b59a6a")
@export var tree_color := Color("3f7a55")
@export var building_color := Color("c98b5b")

@export_group("Art placement")
@export var art_scale := 1.0
@export var tile_overlap := 0.0
@export var building_art_offset := Vector2.ZERO
@export var tree_art_offset := Vector2(0.0, -16.0)
@export var villager_hit_size := Vector2(56.0, 96.0)

@export_group("Behaviour")
@export_range(0.0, 1.0) var young_tree_from_ratio := 0.5
@export var season_blend_seconds := 3.0

var catalog: GameCatalog

var _tint := SeasonTint.new()
var _has_season := false
var _is_snowy := false
var _building_views: Dictionary[int, BuildingView] = {}
var _tree_views: Dictionary[int, TreeView] = {}
var _villagers: Dictionary[int, Node2D] = {}
var _building_cells: Dictionary[Vector2i, int] = {}
var _tree_cells: Dictionary[Vector2i, int] = {}
var _water_cells: Dictionary[Vector2i, bool] = {}
var _camp_cells: Dictionary[Vector2i, bool] = {}
var _mountain_cells: Dictionary[Vector2i, bool] = {}
var _spot_cells: Dictionary[Vector2i, bool] = {}
var _mountain := TileLayer.new()
var _spots := TileLayer.new()

@onready var _ground: TileLayer = %Ground
@onready var _water: TileLayer = %Water
@onready var _entities: Node2D = %Entities


func _ready() -> void:
	set_process(false)


func _enter_tree() -> void:
	for layer: TileLayer in [_mountain, _spots]:
		if layer.get_parent() == null:
			add_child(layer)
			move_child(layer, get_node("Entities").get_index())


func _process(delta: float) -> void:
	advance_season_blend(delta)


func configure(game_catalog: GameCatalog) -> void:
	catalog = game_catalog
	_water_cells.clear()
	_camp_cells.clear()
	for cell in catalog.map.camp_cells:
		_camp_cells[cell] = true
	_mountain_cells.clear()
	_spot_cells.clear()
	for cell in catalog.map.mountain_cells:
		_mountain_cells[cell] = true
	for cell in catalog.map.spot_cells:
		_spot_cells[cell] = true
	var land: Array[Vector2i] = []
	for cell in catalog.map.water_cells:
		_water_cells[cell] = true
	for y in catalog.map.size.y:
		for x in catalog.map.size.x:
			if not _water_cells.has(Vector2i(x, y)) and not _mountain_cells.has(Vector2i(x, y)):
				land.append(Vector2i(x, y))
	_ground.show_tiles(land, ground_texture, ground_color, tile_overlap)
	_water.show_tiles(catalog.map.water_cells, water_texture, water_color, tile_overlap)
	_mountain.show_tiles(catalog.map.mountain_cells, mountain_texture, mountain_color, tile_overlap)


func sync(state: VillageState) -> void:
	_sync_buildings(state.buildings)
	var spot_cells: Array[Vector2i] = []
	for spot in state.spots:
		spot_cells.append(spot.cell)
	_spots.show_tiles(spot_cells, null, spot_color)
	_sync_trees(state.trees)


func set_season(season: SeasonDefinition, immediate: bool = false) -> void:
	_tint.start(season, immediate or not _has_season)
	_has_season = true
	_set_snowy(season.requires_winter_clothes)
	_apply_tint()
	set_process(not _tint.is_finished())


func advance_season_blend(delta: float) -> void:
	_tint.advance(delta, season_blend_seconds)
	_apply_tint()
	set_process(not _tint.is_finished())


func add_villager(villager_id: int, node: Node2D) -> void:
	remove_villager(villager_id)
	_villagers[villager_id] = node
	_entities.add_child(node)


func remove_villager(villager_id: int) -> void:
	if not _villagers.has(villager_id):
		return
	var node := _villagers[villager_id]
	_villagers.erase(villager_id)
	if is_instance_valid(node):
		_discard(node)


func get_villager_node(villager_id: int) -> Node2D:
	return _villagers.get(villager_id)


func get_building_view(building_id: int) -> BuildingView:
	return _building_views.get(building_id)


func get_tree_view(tree_id: int) -> TreeView:
	return _tree_views.get(tree_id)


func find_villager_at(world_position: Vector2) -> int:
	var found := NOTHING
	var front := -INF
	for id in _villagers:
		var node := _villagers[id]
		if not is_instance_valid(node) or not node.visible:
			continue
		var origin := node.position - Vector2(villager_hit_size.x / 2.0, villager_hit_size.y)
		if Rect2(origin, villager_hit_size).has_point(world_position) and node.position.y > front:
			found = id
			front = node.position.y
	return found


func find_building_at(world_position: Vector2) -> int:
	var found := NOTHING
	var front := -INF
	for id in _building_views:
		var view := _building_views[id]
		if view.position.y > front and view.contains_point(world_position):
			found = id
			front = view.position.y
	return found


func is_cell_blocked(cell: Vector2i) -> bool:
	if catalog == null or not Rect2i(Vector2i.ZERO, catalog.map.size).has_point(cell):
		return true
	if _water_cells.has(cell) or _camp_cells.has(cell) or _mountain_cells.has(cell) or _spot_cells.has(cell):
		return true
	return _tree_cells.has(cell) or _building_cells.has(cell)


func _sync_buildings(buildings: Array[BuildingState]) -> void:
	var present: Dictionary[int, bool] = {}
	_building_cells.clear()
	for building in buildings:
		present[building.id] = true
		var definition := catalog.get_building(building.definition_id)
		var footprint := definition.footprint if definition != null else Vector2i.ONE
		for x in footprint.x:
			for y in footprint.y:
				_building_cells[building.cell + Vector2i(x, y)] = building.id
		_update_building(building, definition, footprint)
	for id: int in _building_views.keys():
		if not present.has(id):
			_discard(_building_views[id])
			_building_views.erase(id)


func _update_building(
	building: BuildingState, definition: BuildingDefinition, footprint: Vector2i
) -> void:
	var level_definition := definition.get_level(building.level) if definition != null else null
	var planned := definition.get_level(1) if definition != null and building.level == 0 else null
	var planned_texture: Texture2D = planned.texture if planned != null else null
	var texture: Texture2D = level_definition.texture if level_definition != null else null
	var stage := BuildingView.NO_CONSTRUCTION
	if building.is_under_construction():
		stage = building.construction.stages_consumed
	var scaffold := _scaffold_for(stage)
	var view: BuildingView = _building_views.get(building.id)
	var is_new := view == null
	if is_new:
		view = BuildingView.new()
		view.building_id = building.id
		view.fallback_color = building_color
		view.art_offset = building_art_offset
		view.art_scale = art_scale
		view.stage_count = maxi(catalog.balance.construction_stages, 1) if catalog.balance else 1
		_building_views[building.id] = view
	var is_unchanged := (
		not is_new
		and view.position == DepthOrder.sort_position(building.cell, footprint)
		and view.footprint == footprint
		and view.level == building.level
		and view.construction_stage == stage
		and view.texture == texture
		and view.scaffold_texture == scaffold
	)
	if is_unchanged:
		return
	view.place(building.cell, footprint)
	view.level = building.level
	view.construction_stage = stage
	view.texture = texture
	view.scaffold_texture = scaffold
	view.planned_texture = planned_texture
	view.snow_texture = _snow_for(building)
	view.queue_redraw()
	if is_new:
		_entities.add_child(view)


func _scaffold_for(stage: int) -> Texture2D:
	if stage == BuildingView.NO_CONSTRUCTION or construction_textures.is_empty():
		return null
	return construction_textures[mini(stage, construction_textures.size() - 1)]


func _sync_trees(trees: Array[TreeState]) -> void:
	var present: Dictionary[int, bool] = {}
	_tree_cells.clear()
	for tree in trees:
		present[tree.id] = true
		_tree_cells[tree.cell] = tree.id
		_update_tree(tree)
	for id: int in _tree_views.keys():
		if not present.has(id):
			_discard(_tree_views[id])
			_tree_views.erase(id)


func _update_tree(tree: TreeState) -> void:
	var growth := TreeView.growth_of(tree, young_tree_from_ratio)
	var textures: Array[Texture2D] = [
		stump_texture if stump_texture != null else sapling_texture,
		sapling_texture,
		young_tree_texture,
		mature_tree_texture,
	]
	var texture := textures[growth]
	var view: TreeView = _tree_views.get(tree.id)
	var is_new := view == null
	if is_new:
		view = TreeView.new()
		view.tree_id = tree.id
		view.fallback_color = tree_color
		view.art_offset = tree_art_offset
		view.art_scale = art_scale
		view.trunk_texture = tree_trunk_texture
		view.canopy_texture = tree_canopy_texture
		view.snow_texture = tree_snow_texture
		view.is_snowy = _is_snowy
		_tint_tree(view)
		_tree_views[tree.id] = view
	elif (
		view.position == DepthOrder.sort_position(tree.cell, Vector2i.ONE)
		and view.growth == growth
		and view.texture == texture
	):
		return
	view.place(tree.cell, Vector2i.ONE)
	view.growth = growth
	view.texture = texture
	view.queue_redraw()
	if is_new:
		_entities.add_child(view)


func _apply_tint() -> void:
	modulate = _tint.ambient
	_ground.self_modulate = _tint.ground
	for id in _tree_views:
		_tint_tree(_tree_views[id])
	RenderingServer.set_default_clear_color(_tint.ground * _tint.ambient)


func _tint_tree(view: TreeView) -> void:
	if tree_canopy_texture == null:
		view.self_modulate = _tint.foliage
	elif view.foliage != _tint.foliage:
		view.foliage = _tint.foliage
		view.queue_redraw()


func _set_snowy(is_snowy: bool) -> void:
	if _is_snowy == is_snowy:
		return
	_is_snowy = is_snowy
	for id in _tree_views:
		_tree_views[id].is_snowy = is_snowy
		_tree_views[id].queue_redraw()
	for id in _building_views:
		_building_views[id].snow_texture = _snow_for_key(_building_views[id].art_key)
		_building_views[id].queue_redraw()


func _snow_for(building: BuildingState) -> Texture2D:
	var view: BuildingView = _building_views[building.id]
	view.art_key = "%s_%d" % [building.definition_id, building.level]
	return _snow_for_key(view.art_key)


func _snow_for_key(key: String) -> Texture2D:
	return building_snow_textures.get(key) if _is_snowy else null


func _discard(node: Node) -> void:
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.queue_free()
