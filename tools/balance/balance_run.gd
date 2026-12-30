class_name BalanceRun
extends RefCounted

const MINUTE_MS := 60_000

var simulation: VillageSimulation
var strategy: BalanceStrategy
var metrics: BalanceMetrics

var _until_action_ms: int = 0
var _reaction_delays := RandomNumberGenerator.new()


func _init(village: VillageSimulation, player: BalanceStrategy) -> void:
	simulation = village
	strategy = player
	strategy.setup(simulation)
	_reaction_delays.seed = village.state.random_seed
	metrics = BalanceMetrics.new(simulation)
	metrics.record_levels()


static func start(catalog: GameCatalog, strategy_id: String, random_seed: int) -> BalanceRun:
	return BalanceRun.new(VillageSimulation.create_new(catalog, random_seed), StrategyLibrary.create(strategy_id))


func play(minutes: int) -> void:
	for minute in minutes:
		if _until_action_ms <= 0:
			strategy.act()
			_until_action_ms = strategy.get_wait_ms() + _reaction_delays.randi_range(0, 1) * MINUTE_MS
		simulation.advance(MINUTE_MS)
		_until_action_ms -= MINUTE_MS
		metrics.sample()


func take_over_worst_state(player_id: String) -> BalanceRun:
	var decoded := VillageStateCodec.decode(metrics.worst_state)
	return BalanceRun.new(VillageSimulation.restore(simulation.catalog, decoded.state), StrategyLibrary.create(player_id))


func play_until_recovered(limit_minutes: int) -> int:
	var calm := 0
	for minute in limit_minutes:
		play(1)
		calm = calm + 1 if is_healthy() else 0
		if calm >= 10:
			return minute + 1
	return -1


func is_healthy() -> bool:
	var population := simulation.state.villagers.size()
	return (
		simulation.state.hunger_permille == 0
		and simulation.state.cold_permille <= 100
		and simulation.get_available(&"food") >= population
	)
