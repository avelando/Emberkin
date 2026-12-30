class_name StrategyLibrary
extends RefCounted

const IDS: PackedStringArray = ["passive", "careless", "sensible", "planner", "offline", "exploiter", "only_food", "only_timber", "only_firewood"]


static func create(strategy_id: String) -> BalanceStrategy:
	match strategy_id:
		"passive":
			return BalanceStrategy.new()
		"careless":
			return CarelessStrategy.new()
		"sensible":
			return SensibleStrategy.new()
		"planner":
			return PlannerStrategy.new()
		"offline":
			return OfflineStrategy.new()
		"exploiter":
			return ExploiterStrategy.new()
		"only_food":
			return SingleResourceStrategy.new(strategy_id, &"farm", &"farmer", &"grow_grain")
		"only_timber":
			return SingleResourceStrategy.new(strategy_id, &"lumber_hut", &"lumberjack", &"fell_timber")
		"only_firewood":
			return SingleResourceStrategy.new(strategy_id, &"lumber_hut", &"lumberjack", &"split_firewood")
	return null
