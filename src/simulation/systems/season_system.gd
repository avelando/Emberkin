class_name SeasonSystem
extends RefCounted

var _context: SimulationContext


func _init(context: SimulationContext) -> void:
	_context = context


func get_remaining_ms() -> int:
	return _context.get_season().duration_seconds * 1000 - _context.state.season_elapsed_ms


func get_time_to_next_event() -> int:
	var remaining := get_remaining_ms()
	var warning := _context.catalog.balance.season_warning_seconds * 1000
	if remaining > warning:
		return remaining - warning
	return maxi(1, remaining)


func resolve() -> void:
	var remaining := get_remaining_ms()
	if remaining <= 0:
		_change_season()
	elif remaining == _context.catalog.balance.season_warning_seconds * 1000:
		_context.raise_event(SimulationEvent.Kind.SEASON_WARNING, {"season_id": _context.get_next_season().id, "remaining_ms": remaining})


func _change_season() -> void:
	var state := _context.state
	var previous := _context.get_season()
	state.season_index = (state.season_index + 1) % _context.catalog.seasons.size()
	state.season_elapsed_ms = 0
	if state.season_index == 0:
		state.year += 1
	var current := _context.get_season()
	_context.raise_event(SimulationEvent.Kind.SEASON_CHANGED, {"season_id": current.id, "year": state.year})
	if previous.requires_winter_clothes and not current.requires_winter_clothes:
		_wear_out_clothes()


func _wear_out_clothes() -> void:
	var clothed: Array[VillagerState] = []
	for villager in _context.state.villagers:
		if villager.has_winter_clothes:
			clothed.append(villager)
	var permille := _context.catalog.balance.winter_clothes_wear_out_permille
	var worn_out := (clothed.size() * permille + SimulationContext.PERMILLE - 1) / SimulationContext.PERMILLE
	for index in worn_out:
		clothed[index].has_winter_clothes = false
	if worn_out > 0:
		_context.raise_event(SimulationEvent.Kind.CLOTHES_WORN_OUT, {"count": worn_out})
