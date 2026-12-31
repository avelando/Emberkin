class_name VillageInteraction
extends Node

signal building_selected(building_id: int)
signal villager_selected(villager_id: int)
signal ground_tapped(cell: Vector2i)
signal placement_changed(cell: Vector2i, result: CommandResult)
signal placement_confirmed(definition_id: StringName, cell: Vector2i)
signal placement_cancelled

@export var confirm_on_ghost_tap := true

var _map: VillageMap
var _camera: VillageCamera
var _ghost: PlacementGhost
var _definition_id: StringName
var _validator: Callable
var _result: CommandResult
var _grab_offset: Vector2


func setup(map: VillageMap, camera: VillageCamera) -> void:
	_map = map
	_camera = camera
	_camera.set_map_size(map.catalog.map.size)
	_camera.claim_check = _is_on_ghost
	_camera.tapped.connect(_on_tapped)
	_camera.claimed_drag_started.connect(_on_drag_started)
	_camera.claimed_drag_moved.connect(_on_drag_moved)


func begin_placement(definition_id: StringName, validator: Callable) -> bool:
	var definition := _map.catalog.get_building(definition_id)
	if definition == null:
		return false
	_end_placement()
	_definition_id = definition_id
	_validator = validator
	_ghost = PlacementGhost.new()
	_ghost.footprint = definition.footprint
	var level := definition.get_level(1)
	_ghost.texture = level.texture if level != null else null
	_ghost.layers = _map.get_placement_art(definition)
	_ghost.art_offset = _map.building_art_offset
	_ghost.art_scale = _map.art_scale
	_map.add_child(_ghost)
	var view_cell := GridProjection.screen_to_grid(_camera.position)
	_move_ghost(_snap(view_cell - Vector2(definition.footprint) / 2.0))
	return true


func is_placing() -> bool:
	return _ghost != null


func get_placement_cell() -> Vector2i:
	return _ghost.cell if is_placing() else Vector2i.ZERO


func get_placement_result() -> CommandResult:
	return _result if is_placing() else null


func get_ghost() -> PlacementGhost:
	return _ghost


func refresh_placement() -> void:
	if not is_placing():
		return
	_result = _validator.call(_definition_id, _ghost.cell)
	_ghost.is_valid = _result.is_ok()
	_ghost.invalid_cells = _find_invalid_cells()
	_ghost.queue_redraw()
	placement_changed.emit(_ghost.cell, _result)


func confirm_placement() -> bool:
	if not is_placing():
		return false
	refresh_placement()
	if not _result.is_ok():
		return false
	var definition_id := _definition_id
	var cell := _ghost.cell
	_end_placement()
	placement_confirmed.emit(definition_id, cell)
	return true


func cancel_placement() -> void:
	if not is_placing():
		return
	_end_placement()
	placement_cancelled.emit()


func _end_placement() -> void:
	if _ghost == null:
		return
	_map.remove_child(_ghost)
	_ghost.queue_free()
	_ghost = null
	_result = null


func _find_invalid_cells() -> Dictionary[Vector2i, bool]:
	var blocked: Dictionary[Vector2i, bool] = {}
	var all_cells: Dictionary[Vector2i, bool] = {}
	for x in _ghost.footprint.x:
		for y in _ghost.footprint.y:
			var cell := _ghost.cell + Vector2i(x, y)
			all_cells[cell] = true
			if _map.is_cell_blocked(cell):
				blocked[cell] = true
	if _result.is_ok():
		return {}
	return blocked if not blocked.is_empty() else all_cells


func _snap(grid_position: Vector2) -> Vector2i:
	var cell := Vector2i(grid_position.round())
	var lowest := Vector2i.ONE - _ghost.footprint
	return cell.clamp(lowest, _map.catalog.map.size - Vector2i.ONE)


func _move_ghost(cell: Vector2i) -> void:
	_ghost.cell = cell
	refresh_placement()


func _is_on_ghost(world_position: Vector2) -> bool:
	return is_placing() and _ghost.contains_point(world_position)


func _on_drag_started(world_position: Vector2) -> void:
	if is_placing():
		_grab_offset = Vector2(_ghost.cell) - GridProjection.screen_to_grid(world_position)


func _on_drag_moved(world_position: Vector2) -> void:
	if not is_placing():
		return
	var cell := _snap(GridProjection.screen_to_grid(world_position) + _grab_offset)
	if cell != _ghost.cell:
		_move_ghost(cell)


func _on_tapped(world_position: Vector2) -> void:
	if is_placing():
		_tap_while_placing(world_position)
		return
	var villager_id := _map.find_villager_at(world_position)
	var building_id := _map.find_building_at(world_position)
	if villager_id != VillageMap.NOTHING and building_id != VillageMap.NOTHING:
		var villager_depth := _map.get_villager_node(villager_id).position.y
		if _map.get_building_view(building_id).position.y > villager_depth:
			villager_id = VillageMap.NOTHING
	_map.set_selected_building(building_id if villager_id == VillageMap.NOTHING else VillageMap.NOTHING)
	if villager_id != VillageMap.NOTHING:
		villager_selected.emit(villager_id)
	elif building_id != VillageMap.NOTHING:
		building_selected.emit(building_id)
	else:
		var spot_id := _map.find_spot_at(world_position)
		if spot_id != VillageMap.NOTHING:
			ground_tapped.emit(_map.get_spot_view(spot_id).cell)
			return
		ground_tapped.emit(GridProjection.screen_to_cell(world_position))


func _tap_while_placing(world_position: Vector2) -> void:
	if _ghost.contains_point(world_position):
		if confirm_on_ghost_tap:
			confirm_placement()
		return
	var centre := GridProjection.screen_to_grid(world_position)
	_move_ghost(_snap(centre - Vector2(_ghost.footprint) / 2.0))
