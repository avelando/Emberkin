class_name VillageMap
extends Node2D

const NOTHING := -1
const WINTER_SUFFIX := "_winter.svg"
const OCEAN_REACH := 48.0
const WINTER_ENDING := "_winter"
const SCREE_COLUMNS := 3

@export_group("World textures")
@export var ground_texture: Texture2D
@export var ground_variant_textures: Array[Texture2D] = []
@export var ground_patch_texture: Texture2D
@export var ground_decor_texture: Texture2D
@export var sea_texture: Texture2D
@export var beach_texture: Texture2D
@export var surf_texture: Texture2D
@export var water_texture: Texture2D
@export var water_ripple_texture: Texture2D
@export var river_wall_texture: Texture2D
@export var shore_fringe_texture: Texture2D
@export var road_styles: Array[RoadStyle] = []
@export var mountain_rock_texture: Texture2D
@export var mountain_ledges_texture: Texture2D
@export var mountain_scree_texture: Texture2D
@export var mountain_scree_winter_texture: Texture2D
@export var bush_texture: Texture2D
@export var sapling_texture: Texture2D
@export var young_tree_texture: Texture2D
@export var mature_tree_texture: Texture2D
@export var stump_texture: Texture2D
@export var tree_trunk_texture: Texture2D
@export var tree_canopy_texture: Texture2D
@export var tree_snow_texture: Texture2D
@export var tree_canopy_variants: Array[Texture2D] = []
@export var tree_snow_variants: Array[Texture2D] = []
@export var waterfront_texture_front: Texture2D
@export var waterfront_texture_front_winter: Texture2D
@export var waterfront_texture_back: Texture2D
@export var waterfront_texture_back_winter: Texture2D
@export var building_snow_paths: Dictionary[String, String] = {}
@export var construction_textures: Array[Texture2D] = []

@export_group("Missing texture colors")
@export var ground_color := Color("e8efdc")
@export var water_color := Color("6fa8c9")
@export var sea_color := Color("3c86b4")
@export var beach_color := Color("efd9a4")
@export var tree_color := Color("3f7a55")
@export var spot_color := Color("b59a6a")
@export var building_color := Color("c98b5b")

@export_group("Art placement")
@export var art_scale := 1.0
@export var tile_overlap := 0.0
@export var underlay_color := Color("f2f2ef")
@export var building_art_offset := Vector2.ZERO
@export var tree_art_offset := Vector2(0.0, -16.0)
@export var villager_hit_size := Vector2(56.0, 96.0)
@export var tree_layer_scale := 1.0
@export var tree_styles: Array[TreeStyle] = []
@export var mixed_tree_kinds: Array[StringName] = [&"oak", &"oak", &"pine", &"birch", &"maple"]
@export var shore_tree_kind := &"palm"
@export var surround_cells := 10

@export_group("Behaviour")
@export var waterfront_buildings: Array[StringName] = [&"fishing_house"]
@export var mountain_joined_buildings: Array[StringName] = [&"mine"]
@export_range(0.0, 1.0) var young_tree_from_ratio := 0.5
@export var season_blend_seconds := 3.0
@export var reveal_zoom := 1.3
@export var merge_layers_zoom := 0.35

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
var _sea_cells: Dictionary[Vector2i, bool] = {}
var _beach_cells: Dictionary[Vector2i, bool] = {}
var _camp_cells: Dictionary[Vector2i, bool] = {}
var _mountain_tiles: Dictionary[Vector2i, MountainTile] = {}
var _mountain_cells: Dictionary[Vector2i, bool] = {}
var _joined_footprints: Array[Rect2i] = []
var _river: RiverShape
var _season_id: StringName
var _view_zoom := 1.0
var _selected_building := NOTHING
var _buildings: Array[BuildingState] = []
var _spot_views: Dictionary[int, SpotView] = {}
var _spot_cells: Dictionary[Vector2i, int] = {}
var _open_cells: Array[Vector2i] = []

@onready var _ground: TileLayer = %Ground
@onready var _ocean: Polygon2D = %Ocean
@onready var _underlay: Polygon2D = %Underlay
@onready var _beach: RiverLayer = %Beach
@onready var _beach_grass: RiverLayer = %BeachGrass
@onready var _roads: RoadLayer = %Roads
@onready var _sea: RiverLayer = %Sea
@onready var _surf: RiverLayer = %Surf
@onready var _sea_ripples: RippleLayer = %SeaRipples
@onready var _river_water: RiverLayer = %River
@onready var _river_banks: RiverLayer = %RiverBanks
@onready var _river_grass: RiverLayer = %RiverGrass
@onready var _foot_rocks: FootLayer = %FootRocks
@onready var _foot_grass: FootLayer = %FootGrass
@onready var _surroundings: Array[SurroundLayer] = [%SurroundBack, %SurroundFront]
@onready var _patches: ScatterLayer = %Patches
@onready var _decor: ScatterLayer = %Decor
@onready var _ripples: Array[RippleLayer] = [%Ripples, %LateRipples]
@onready var _entities: Node2D = %Entities


func _ready() -> void:
	set_process(false)
	var watcher := ZoomWatcher.new()
	watcher.zoom_changed.connect(set_view_zoom)
	add_child(watcher)


func _process(delta: float) -> void:
	advance_season_blend(delta)


func configure(game_catalog: GameCatalog) -> void:
	catalog = game_catalog
	_camp_cells.clear()
	for cell in catalog.map.camp_cells:
		_camp_cells[cell] = true
	_spot_cells.clear()
	for cell in catalog.map.spot_cells:
		_spot_cells[cell] = NOTHING
	_read_coast(catalog.map)
	set_water_cells(catalog.map.water_cells)
	set_mountain_cells(MountainShape.cells_of(catalog.map))


func set_coast_cells(sea: Array[Vector2i], beach: Array[Vector2i]) -> void:
	_sea_cells = _cells_within(sea)
	_beach_cells = _cells_within(beach)
	var river: Array[Vector2i] = []
	river.assign(_water_cells.keys())
	set_water_cells(river)


func _read_coast(map: MapDefinition) -> void:
	var sea: Array[Vector2i] = []
	var beach: Array[Vector2i] = []
	var declared_sea: Variant = map.get(&"sea_cells")
	var declared_beach: Variant = map.get(&"beach_cells")
	if declared_sea != null:
		sea.assign(declared_sea)
	if declared_beach != null:
		beach.assign(declared_beach)
	_sea_cells = _cells_within(sea)
	_beach_cells = _cells_within(beach)


func _cells_within(cells: Array[Vector2i]) -> Dictionary[Vector2i, bool]:
	var area := Rect2i(Vector2i.ZERO, catalog.map.size)
	var within: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		if area.has_point(cell):
			within[cell] = true
	return within


func _spread(cells: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, bool]:
	var size := catalog.map.size
	var area := Rect2i(Vector2i.ZERO, size)
	var spread := cells.duplicate()
	if cells.is_empty():
		return spread
	var reach := surround_cells + 1
	for y in range(-reach, size.y + reach):
		for x in range(-reach, size.x + reach):
			var cell := Vector2i(x, y)
			if not area.has_point(cell) and cells.has(cell.clamp(Vector2i.ZERO, size - Vector2i.ONE)):
				spread[cell] = true
	return spread


func _show_coast(sea: Dictionary[Vector2i, bool], sand: Dictionary[Vector2i, bool]) -> void:
	var ground := Rect2(Vector2.ZERO, catalog.map.size).grow(surround_cells)
	_beach.clip = ground
	_show_ocean(ground.grow(OCEAN_REACH), not sea.is_empty())
	var shore := RiverShape.new(sand)
	_beach.show_river(shore, beach_texture, null, beach_color)
	_beach_grass.show_river(shore, shore_fringe_texture)
	var open_water := RiverShape.new(sea)
	_surf.bounds = Rect2(Vector2.ZERO, catalog.map.size).grow(surround_cells - 1)
	_beach_grass.bounds = _surf.bounds
	_sea.show_river(open_water, sea_texture, null, sea_color)
	_surf.show_river(open_water, surf_texture)


func _mouth_of(
	river: Dictionary[Vector2i, bool], sea: Dictionary[Vector2i, bool]
) -> Dictionary[Vector2i, bool]:
	var mouth: Dictionary[Vector2i, bool] = {}
	for cell in river:
		for corner in RiverShape.CORNERS:
			for near: Vector2i in [cell + corner, cell - corner]:
				if sea.has(near):
					mouth[near] = true
	return mouth


func _show_ocean(area: Rect2, is_island: bool) -> void:
	_ocean.visible = is_island
	_ocean.texture = sea_texture
	_ocean.polygon = _screen_outline(area)


func _show_underlay(area: Rect2) -> void:
	_underlay.color = ground_color if ground_texture == null else underlay_color
	_underlay.polygon = _screen_outline(area)


func _screen_outline(area: Rect2) -> PackedVector2Array:
	return RiverLayer.to_screen(PackedVector2Array([
		area.position, Vector2(area.end.x, area.position.y),
		area.end, Vector2(area.position.x, area.end.y),
	]))


func set_water_cells(cells: Array[Vector2i]) -> void:
	var size := catalog.map.size
	var area := Rect2i(Vector2i.ZERO, size)
	_water_cells.clear()
	for cell in cells:
		if area.has_point(cell):
			_water_cells[cell] = true
	var flowing := RiverShape.extended(cells, size, surround_cells)
	var sea := _spread(_sea_cells)
	flowing.merge(_mouth_of(flowing, sea))
	_river = RiverShape.new(flowing)
	var sand := _spread(_beach_cells)
	sand.merge(sea)
	_show_coast(sea, sand)
	var wet_ground := flowing.duplicate()
	wet_ground.merge(sand)
	var all_cells: Array[Vector2i] = []
	var dry: Array[Vector2i] = []
	for y in range(-surround_cells, size.y + surround_cells):
		for x in range(-surround_cells, size.x + surround_cells):
			var cell := Vector2i(x, y)
			all_cells.append(cell)
			if not wet_ground.has(cell):
				dry.append(cell)
	var open: Array[Vector2i] = []
	open.assign(dry.filter(func(cell: Vector2i) -> bool: return not _touches(cell, wet_ground)))
	_ground.show_tiles(all_cells, ground_texture, ground_color, tile_overlap, ground_variant_textures)
	_show_underlay(Rect2(Vector2.ZERO, size).grow(surround_cells))
	_open_cells = open
	_scatter_ground()
	_river_water.show_river(_river, water_texture, null, water_color)
	_river_banks.show_river(_river, null, river_wall_texture)
	_river_grass.show_river(_river, shore_fringe_texture)
	for layer in _ripples:
		var wet: Array[Vector2i] = []
		wet.assign(flowing.keys().filter(func(cell: Vector2i) -> bool: return not sea.has(cell)))
		layer.show_ripples(wet, water_ripple_texture)
	var open_sea: Array[Vector2i] = []
	open_sea.assign(sea.keys())
	_sea_ripples.show_ripples(open_sea, water_ripple_texture)
	_grow_surroundings()


func set_roads(cells: Dictionary[Vector2i, StringName]) -> void:
	var area := Rect2i(Vector2i.ZERO, catalog.map.size)
	var within: Dictionary[Vector2i, StringName] = {}
	for cell in cells:
		if area.has_point(cell):
			within[cell] = cells[cell]
	_roads.show_roads(within, road_styles)
	_scatter_ground()


func get_road_kind(cell: Vector2i) -> StringName:
	return _roads.kind_at(cell)


func _scatter_ground() -> void:
	var area := Rect2i(Vector2i.ZERO, catalog.map.size)
	var unpaved: Array[Vector2i] = []
	unpaved.assign(_open_cells.filter(
		func(cell: Vector2i) -> bool: return not _roads.has_road(cell)
	))
	_patches.show_scatter(unpaved, ground_patch_texture)
	_decor.show_scatter(unpaved.filter(area.has_point), ground_decor_texture)


func set_mountain_cells(cells: Array[Vector2i]) -> void:
	var area := Rect2i(Vector2i.ZERO, catalog.map.size)
	_mountain_cells.clear()
	for cell in cells:
		if area.has_point(cell):
			_mountain_cells[cell] = true
	_raise_mountain()
	_grow_surroundings()


func get_mountain_tile(cell: Vector2i) -> MountainTile:
	return _mountain_tiles.get(cell)


func show_spots(spots: Array[Dictionary]) -> void:
	var present: Dictionary[int, bool] = {}
	_spot_cells.clear()
	for spot in spots:
		var id: int = spot["id"]
		present[id] = true
		_spot_cells[spot["cell"]] = id
		_update_spot(spot)
	for id: int in _spot_views.keys():
		if not present.has(id):
			_discard(_spot_views[id])
			_spot_views.erase(id)


func get_spot_view(spot_id: int) -> SpotView:
	return _spot_views.get(spot_id)


func find_spot_at(world_position: Vector2) -> int:
	for id in _spot_views:
		if _spot_views[id].contains_point(world_position):
			return id
	return NOTHING


func sync(state: VillageState) -> void:
	_sync_mountain_joints(state.buildings)
	_sync_buildings(state.buildings)
	_sync_trees(state.trees)


func set_view_zoom(zoom: float) -> void:
	_view_zoom = zoom
	_apply_reveal()
	for id in _building_views:
		_building_views[id].set_distant(_is_distant_view())


func _is_distant_view() -> bool:
	return _view_zoom < merge_layers_zoom


func add_ground_overlay(overlay: Node2D) -> void:
	add_child(overlay)
	move_child(overlay, _entities.get_index())


func set_selected_building(building_id: int) -> void:
	_selected_building = building_id
	_apply_reveal()


func set_season(season: SeasonDefinition, immediate: bool = false) -> void:
	_tint.start(season, immediate or not _has_season)
	_has_season = true
	var changed_season := _season_id != season.id
	_season_id = season.id
	_set_snowy(season.requires_winter_clothes)
	_apply_tint()
	set_process(not _tint.is_finished())
	if changed_season and catalog != null:
		_sync_buildings(_buildings)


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
	if _water_cells.has(cell) or _sea_cells.has(cell):
		return true
	if _camp_cells.has(cell) or _mountain_cells.has(cell):
		return true
	return _tree_cells.has(cell) or _building_cells.has(cell) or _spot_cells.has(cell)


func _raise_mountain() -> void:
	for cell in _mountain_tiles:
		_discard(_mountain_tiles[cell])
	_mountain_tiles.clear()
	var rocks: Array[Vector2i] = []
	rocks.assign(_mountain_cells.keys())
	var spurs: Array[Vector2i] = []
	for rect in _joined_footprints:
		spurs.append_array(MountainShape.spur_of(rect, _mountain_cells))
	var shape := MountainShape.new(rocks, spurs, _joined_footprints)
	for cell in shape.get_cells():
		var tile := MountainTile.new()
		tile.setup(shape, cell)
		tile.rock_texture = mountain_rock_texture
		tile.ledge_texture = mountain_ledges_texture
		tile.is_snowy = _is_snowy
		_mountain_tiles[cell] = tile
		_entities.add_child(tile)
	var scree := mountain_scree_winter_texture if _is_snowy else mountain_scree_texture
	_foot_rocks.show_foot(rocks, _is_covered, scree)
	_foot_grass.show_foot(rocks, _is_covered, scree)


func _sync_mountain_joints(buildings: Array[BuildingState]) -> void:
	var footprints: Array[Rect2i] = []
	for building in buildings:
		var definition := catalog.get_building(building.definition_id)
		if definition != null and mountain_joined_buildings.has(building.definition_id):
			var rect := Rect2i(building.cell, definition.footprint)
			if not MountainShape.spur_of(rect, _mountain_cells).is_empty():
				footprints.append(rect)
	if footprints == _joined_footprints:
		return
	_joined_footprints = footprints
	_raise_mountain()


func _grow_surroundings() -> void:
	var canopies: Array[Texture2D] = [tree_canopy_texture]
	canopies.append_array(tree_canopy_variants)
	var snows: Array[Texture2D] = [tree_snow_texture]
	snows.append_array(tree_snow_variants)
	for layer in _surroundings:
		layer.clear()
		if tree_trunk_texture == null or tree_canopy_texture == null or bush_texture == null:
			continue
		for cell in layer.cells_for(catalog.map.size, surround_cells, _is_beside_water):
			if layer.is_front:
				layer.add_bush(cell, bush_texture, art_scale)
				continue
			var variant := CellNoise.value(cell, SurroundLayer.PICK_SALT) % canopies.size()
			var style := _style_named(_mixed_kind(cell))
			if style != null:
				layer.add_tree(
					cell, style.trunk, style.canopy, style.snow,
					art_scale * tree_layer_scale, style.season_tints
				)
				continue
			layer.add_tree(
				cell,
				tree_trunk_texture,
				canopies[variant],
				snows[variant % snows.size()],
				art_scale * tree_layer_scale
			)
		layer.set_foliage(_tint)
		layer.set_snowy(_is_snowy)


func _update_spot(spot: Dictionary) -> void:
	var view: SpotView = _spot_views.get(spot["id"])
	var is_new := view == null
	if is_new:
		view = SpotView.new()
		view.spot_id = spot["id"]
		view.fallback_color = spot_color
		view.art_offset = building_art_offset
		view.art_scale = art_scale
		_spot_views[view.spot_id] = view
	view.kind = spot["kind"]
	view.state = SpotView.state_of(spot["amount"], spot["maximum"])
	view.place(spot["cell"], Vector2i.ONE)
	view.texture = SpotView.texture_of(view.kind, view.state, _is_snowy)
	view.queue_redraw()
	if is_new:
		_entities.add_child(view)


func _is_covered(cell: Vector2i) -> bool:
	if _mountain_tiles.has(cell) or _water_cells.has(cell):
		return true
	return _joined_footprints.any(func(rect: Rect2i) -> bool: return rect.has_point(cell))


func _touches(cell: Vector2i, water: Dictionary[Vector2i, bool]) -> bool:
	for corner in RiverShape.CORNERS:
		if water.has(cell + corner) or water.has(cell - corner):
			return true
	return false


func _is_beside_water(cell: Vector2i) -> bool:
	for corner in RiverShape.CORNERS:
		if _is_flowing(cell + corner) or _is_flowing(cell - corner):
			return true
	return false


func _is_flowing(cell: Vector2i) -> bool:
	var size := catalog.map.size
	var nearest := cell
	if not Rect2i(Vector2i.ZERO, size).has_point(cell):
		nearest = cell.clamp(Vector2i.ZERO, size - Vector2i.ONE)
	return _water_cells.has(nearest) or _sea_cells.has(nearest) or _beach_cells.has(nearest)


func _art_suffix() -> String:
	if _is_snowy:
		return WINTER_ENDING
	return "" if _season_id.is_empty() else "_%s" % _season_id


func _apply_reveal() -> void:
	for id in _building_views:
		_building_views[id].set_revealed(id == _selected_building or _view_zoom >= reveal_zoom)


func get_placement_art(definition: BuildingDefinition) -> BuildingArt:
	return BuildingArt.layers_of(
		definition.get_level(1), definition.id, 1, definition.footprint, _art_suffix()
	)


func _dress_layers(
	view: BuildingView, building: BuildingState, definition: BuildingDefinition, footprint: Vector2i
) -> void:
	var suffix := _art_suffix()
	var number := maxi(building.level, 1)
	var level_definition := definition.get_level(number) if definition != null else null
	var art := BuildingArt.layers_of(
		level_definition, building.definition_id, number, footprint, suffix
	)
	if art == null:
		view.show_layers(null, null, Rect2())
		view.show_scaffold(false, _is_snowy)
		view.show_fence([], _is_snowy)
		view.show_animals([])
		return
	var is_building := building.is_under_construction()
	if is_building and building.level == 0:
		var stage := BuildingArt.stage_name(view.construction_stage, view.stage_count)
		var walls := BuildingArt.walls_of(
			level_definition, building.definition_id, number, footprint, suffix
		)
		if stage == "walls" and walls != null:
			view.show_layers(art.back, walls, art.front_rect)
		else:
			view.show_stage("frame" if stage == "walls" else stage, _is_snowy)
		view.show_scaffold(false, _is_snowy)
		view.show_fence([], _is_snowy)
		view.show_animals([])
		return
	view.show_layers(art.back, art.front, art.front_rect)
	view.show_fence(BuildingArt.fences_of(building.definition_id, number, footprint), _is_snowy)
	view.show_animals(BuildingArt.animals_of(building.definition_id, number, footprint))
	view.show_scaffold(is_building, _is_snowy)


func _sync_buildings(buildings: Array[BuildingState]) -> void:
	_buildings = buildings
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
		view.is_distant = _is_distant_view()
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
		and view.art_suffix == _art_suffix()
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
	view.winter_texture = _winter_for(texture)
	_dress_waterfront(view, building, footprint)
	view.art_suffix = _art_suffix()
	_dress_layers(view, building, definition, footprint)
	view.set_revealed(
		building.id == _selected_building or _view_zoom >= reveal_zoom
	)
	view.queue_redraw()
	if is_new:
		_entities.add_child(view)


func _winter_for(texture: Texture2D) -> Texture2D:
	if not _is_snowy or texture == null or texture.resource_path.is_empty():
		return null
	var path := texture.resource_path.get_basename() + WINTER_SUFFIX
	return load(path) if ResourceLoader.exists(path) else null


func _dress_waterfront(view: BuildingView, building: BuildingState, footprint: Vector2i) -> void:
	view.waterfront_side = Waterfront.NONE
	view.waterfront_texture = null
	if building.level == 0 or not waterfront_buildings.has(building.definition_id):
		return
	view.waterfront_side = Waterfront.side_of(Rect2i(building.cell, footprint), _water_cells)
	_dress_waterfront_texture(view)


func _dress_waterfront_texture(view: BuildingView) -> void:
	if view.waterfront_side == Waterfront.NONE:
		return
	if Waterfront.is_behind(view.waterfront_side):
		view.waterfront_texture = (
			waterfront_texture_back_winter if _is_snowy else waterfront_texture_back
		)
	else:
		view.waterfront_texture = (
			waterfront_texture_front_winter if _is_snowy else waterfront_texture_front
		)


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
	var style := _style_of(tree)
	if style != null and growth == TreeView.Growth.SAPLING:
		textures[growth] = style.sapling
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
		var variant := tree.id % (tree_canopy_variants.size() + 1)
		view.canopy_texture = (
			tree_canopy_texture if variant == 0 else tree_canopy_variants[variant - 1]
		)
		view.snow_texture = (
			tree_snow_texture if variant == 0 or variant > tree_snow_variants.size()
			else tree_snow_variants[variant - 1]
		)
		if style != null:
			view.style = style
			view.trunk_texture = style.trunk
			view.canopy_texture = style.canopy
			view.snow_texture = style.snow
		view.layer_scale = tree_layer_scale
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


func _style_of(tree: TreeState) -> TreeStyle:
	var kind: Variant = tree.get(&"tree_kind")
	return _style_named(_mixed_kind(tree.cell) if kind == null else StringName(kind))


func _mixed_kind(cell: Vector2i) -> StringName:
	if mixed_tree_kinds.is_empty():
		return &""
	for side in MountainShape.SIDES:
		if _beach_cells.has((cell + side).clamp(Vector2i.ZERO, catalog.map.size - Vector2i.ONE)):
			return shore_tree_kind
	return mixed_tree_kinds[CellNoise.value(cell, SurroundLayer.PICK_SALT) % mixed_tree_kinds.size()]


func _style_named(kind: StringName) -> TreeStyle:
	for style in tree_styles:
		if style.id == kind:
			return style
	return null


func _apply_tint() -> void:
	modulate = _tint.ambient
	_ground.self_modulate = _tint.ground
	_underlay.self_modulate = _tint.ground
	_patches.self_modulate = _tint.ground
	_river_grass.self_modulate = _tint.ground
	_beach_grass.self_modulate = _tint.ground
	_foot_grass.self_modulate = _tint.ground
	_roads.set_edge_tint(_tint.ground)
	for id in _tree_views:
		_tint_tree(_tree_views[id])
	for layer in _surroundings:
		layer.set_foliage(_tint)
	var horizon := _tint.ground if _sea_cells.is_empty() else sea_color
	RenderingServer.set_default_clear_color(horizon * _tint.ambient)


func _tint_tree(view: TreeView) -> void:
	if tree_canopy_texture == null:
		view.self_modulate = _tint.foliage
		return
	var colour := _tint.foliage if view.style == null else _tint.mix(view.style.season_tints)
	if view.foliage != colour:
		view.foliage = colour
		view.queue_redraw()


func _set_snowy(is_snowy: bool) -> void:
	if _is_snowy == is_snowy:
		return
	_is_snowy = is_snowy
	_decor.visible = not is_snowy
	_roads.set_snowy(is_snowy)
	for cell in _mountain_tiles:
		_mountain_tiles[cell].is_snowy = is_snowy
		_mountain_tiles[cell].queue_redraw()
	for id in _tree_views:
		_tree_views[id].is_snowy = is_snowy
		_tree_views[id].queue_redraw()
	for id in _building_views:
		var view := _building_views[id]
		view.snow_texture = _snow_for_key(view.art_key)
		view.winter_texture = _winter_for(view.texture)
		_dress_waterfront_texture(view)
		view.queue_redraw()
	var scree := mountain_scree_winter_texture if is_snowy else mountain_scree_texture
	_foot_rocks.set_atlas(scree)
	_foot_grass.set_atlas(scree)
	for layer in _surroundings:
		layer.set_snowy(is_snowy)
	for id in _spot_views:
		var spot_view := _spot_views[id]
		spot_view.texture = SpotView.texture_of(spot_view.kind, spot_view.state, is_snowy)
		spot_view.queue_redraw()


func _snow_for(building: BuildingState) -> Texture2D:
	var view: BuildingView = _building_views[building.id]
	view.art_key = "%s_%d" % [building.definition_id, building.level]
	return _snow_for_key(view.art_key)


func _snow_for_key(key: String) -> Texture2D:
	if not _is_snowy or not building_snow_paths.has(key):
		return null
	return load(building_snow_paths[key])


func _discard(node: Node) -> void:
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.queue_free()
