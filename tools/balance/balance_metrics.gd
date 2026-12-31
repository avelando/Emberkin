class_name BalanceMetrics
extends RefCounted

const MINUTE_MS := 60_000
const SERIES_EVERY_MINUTES := 10
const TRACKED: Array[StringName] = [&"grain", &"fish", &"fruit", &"wood", &"firewood", &"fiber", &"cloth", &"winter_clothes", &"plank", &"stone", &"iron"]

var milestones: Dictionary = {}
var shortages: Dictionary = {}
var blocked_minutes: Dictionary = {}
var seasons: Array[Dictionary] = []
var series: Array[PackedStringArray] = []
var winter_clothing: Array[Dictionary] = []
var longest_quiet_minutes_first_hour: float = 0.0
var minutes: int = 0
var comfort_total: int = 0
var minimum_comfort: int = 1000
var idle_total: float = 0.0
var peak_population: int = 0
var worst_score: int = -1
var worst_state: Dictionary = {}
var worst_minute: int = 0

var _simulation: VillageSimulation
var _season: Dictionary = {}
var _last_progress_ms: int = 0


func _init(simulation: VillageSimulation) -> void:
	_simulation = simulation
	_simulation.event_raised.connect(_on_event)
	_open_season()


func sample() -> void:
	minutes += 1
	var state := _simulation.state
	var comfort := _simulation.get_comfort_permille()
	var summary := _simulation.get_population_summary()
	comfort_total += comfort
	minimum_comfort = mini(minimum_comfort, comfort)
	peak_population = maxi(peak_population, summary["total"])
	idle_total += float(summary["idle"] + maxi(0, summary["unassigned"] - _count_gatherers())) / summary["total"]
	for building in state.buildings:
		if building.block_reason != BuildingState.BlockReason.NONE:
			var reason: String = BuildingState.BlockReason.keys()[building.block_reason]
			blocked_minutes[reason] = blocked_minutes.get(reason, 0) + 1
	_season["minimum_food"] = mini(_season["minimum_food"], get_available_food())
	_season["minimum_firewood"] = mini(_season["minimum_firewood"], _simulation.get_available(&"firewood"))
	_season["maximum_hunger"] = maxi(_season["maximum_hunger"], state.hunger_permille)
	_season["maximum_cold"] = maxi(_season["maximum_cold"], state.cold_permille)
	_season["comfort_total"] += comfort
	_season["minutes"] += 1
	var score := state.hunger_permille + state.cold_permille + (1000 - comfort)
	score += maxi(0, 100 - get_available_food() - _simulation.get_amount(&"wood"))
	if score > worst_score:
		worst_score = score
		worst_minute = minutes
		worst_state = VillageStateCodec.encode(state)
	if minutes % SERIES_EVERY_MINUTES == 0:
		_record_series(comfort, summary)


func record_levels() -> void:
	var minute := _simulation.state.elapsed_ms / float(MINUTE_MS)
	for building in _simulation.state.buildings:
		for level in range(1, building.level + 1):
			var key := "%s:%d" % [building.definition_id, level]
			if not milestones.has(key):
				milestones[key] = snappedf(minute, 0.1)


func finish() -> void:
	_close_season()
	_mark_progress(mini(_simulation.state.elapsed_ms, 60 * MINUTE_MS))


func get_available_food() -> int:
	var total := 0
	for food_id in VillageActions.FOODS:
		total += _simulation.get_available(food_id)
	return total


func _count_gatherers() -> int:
	for building in _simulation.state.buildings:
		if building.definition_id == &"campfire":
			return _simulation.get_workers(building.id).size()
	return 0


func _on_event(event: SimulationEvent) -> void:
	match event.kind:
		SimulationEvent.Kind.RESOURCE_SHORTAGE:
			var id := String(event.details["resource_id"])
			shortages[id] = shortages.get(id, 0) + 1
		SimulationEvent.Kind.CONSTRUCTION_COMPLETED, SimulationEvent.Kind.HOUSE_EVOLVED:
			record_levels()
			_mark_progress(event.at_ms)
		SimulationEvent.Kind.VILLAGER_ARRIVED:
			_mark_progress(event.at_ms)
		SimulationEvent.Kind.SEASON_CHANGED:
			if event.details["season_id"] == &"winter":
				var summary := _simulation.get_population_summary()
				winter_clothing.append({"year": event.details["year"], "population": summary["total"], "unclothed": summary["without_winter_clothes"]})
			_close_season()
			_open_season()


func _mark_progress(at_ms: int) -> void:
	if at_ms <= 60 * MINUTE_MS:
		longest_quiet_minutes_first_hour = maxf(longest_quiet_minutes_first_hour, (at_ms - _last_progress_ms) / float(MINUTE_MS))
		_last_progress_ms = at_ms


func _open_season() -> void:
	_season = {
		"year": _simulation.state.year,
		"season": String(_simulation.get_season().id),
		"start_food": get_available_food(),
		"start_firewood": _simulation.get_amount(&"firewood"),
		"minimum_food": get_available_food(),
		"minimum_firewood": _simulation.get_available(&"firewood"),
		"maximum_hunger": 0,
		"maximum_cold": 0,
		"comfort_total": 0,
		"minutes": 0,
	}


func _close_season() -> void:
	if _season.get("minutes", 0) > 0:
		_season["population"] = _simulation.state.villagers.size()
		seasons.append(_season)
	_season = {}


func _record_series(comfort: int, summary: Dictionary) -> void:
	var state := _simulation.state
	var row := PackedStringArray([str(minutes), str(state.year), String(_simulation.get_season().id), str(summary["total"])])
	for id in TRACKED:
		row.append(str(_simulation.get_amount(id)))
	row.append_array([str(comfort), str(state.hunger_permille), str(state.cold_permille), str(summary["idle"]), str(summary["without_winter_clothes"])])
	series.append(row)
