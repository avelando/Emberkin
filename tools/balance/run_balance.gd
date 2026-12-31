extends SceneTree

const CATALOG_PATH := "res://data/catalog.tres"
const OFFLINE_HORIZON_FACTOR := 6


func _initialize() -> void:
	var catalog := load(CATALOG_PATH) as GameCatalog
	var years := int(_read_option("--years=", "4"))
	var output := _read_option("--out=", OS.get_user_data_dir())
	var year_minutes := _get_year_minutes(catalog)
	for job in _read_option("--jobs=", "sensible:1").split(","):
		var parts := job.split(":")
		var factor := OFFLINE_HORIZON_FACTOR if parts[0] == "offline" else 1
		_run_job(catalog, parts[0], int(parts[1]), years * factor * year_minutes, year_minutes, output)
	quit()


func _run_job(catalog: GameCatalog, strategy_id: String, random_seed: int, minutes: int, year_minutes: int, output: String) -> void:
	var run := BalanceRun.start(catalog, strategy_id, random_seed)
	run.play(minutes)
	run.metrics.finish()
	var report := _describe(run)
	report["strategy"] = strategy_id
	report["seed"] = random_seed
	var recovery := run.take_over_worst_state("sensible")
	var start_population := recovery.simulation.state.villagers.size()
	report["recovery_minutes"] = recovery.play_until_recovered(year_minutes * 2)
	report["recovery_from_minute"] = run.metrics.worst_minute
	report["recovery_population"] = start_population
	var file := FileAccess.open(output.path_join("%s_%d.json" % [strategy_id, random_seed]), FileAccess.WRITE)
	file.store_string(JSON.stringify(report))
	print("done %s seed %d" % [strategy_id, random_seed])


func _describe(run: BalanceRun) -> Dictionary:
	var metrics := run.metrics
	var state := run.simulation.state
	var stocks := {}
	for id in BalanceMetrics.TRACKED:
		stocks[id] = run.simulation.get_amount(id)
	return {
		"population": state.villagers.size(),
		"house_levels": _count_house_levels(state),
		"peak_population": metrics.peak_population,
		"stocks": stocks,
		"mean_comfort": metrics.comfort_total / maxi(1, metrics.minutes),
		"minimum_comfort": metrics.minimum_comfort,
		"idle_share": metrics.idle_total / maxi(1, metrics.minutes),
		"shortages": metrics.shortages,
		"blocked_minutes": metrics.blocked_minutes,
		"milestones": metrics.milestones,
		"seasons": metrics.seasons,
		"series": metrics.series,
		"winter_clothing": metrics.winter_clothing,
		"quiet_minutes_first_hour": metrics.longest_quiet_minutes_first_hour,
		"command_gain": run.strategy.command_gain,
	}


func _count_house_levels(state: VillageState) -> Dictionary:
	var levels := {}
	for building in state.buildings:
		if building.definition_id == &"house" and building.level > 0:
			var key := str(building.level)
			levels[key] = levels.get(key, 0) + 1
	return levels


func _get_year_minutes(catalog: GameCatalog) -> int:
	var seconds := 0
	for season in catalog.seasons:
		seconds += season.duration_seconds
	return seconds / 60


func _read_option(prefix: String, fallback: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.trim_prefix(prefix)
	return fallback
