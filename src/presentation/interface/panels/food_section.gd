class_name FoodSection
extends PanelSection

var stats: StatStrip
var chart: BarChart


func _init() -> void:
	super()
	stats = StatStrip.new()
	layout.add_child(stats)
	chart = BarChart.new()
	layout.add_child(chart)


func refresh(simulation: VillageSimulation, report: Dictionary) -> void:
	set_heading(&"hunger", UiText.translate("building.feeding"))
	var now: int = report["people_fed_now"]
	var full: int = report["people_fed_full_staff"]
	var share := UiText.percent(report["village_share_permille"])
	var food: StringName = report["food_id"]
	stats.show_entries([
		UiEntries.resource(simulation.catalog, food, UiText.resource_name(simulation.catalog, food)),
		UiEntries.make(&"feeds_now", UiIcons.interface(&"villagers"), str(now), "info.feeds_now", {"value": now}),
		UiEntries.make(&"feeds_full", UiIcons.interface(&"worker"), str(full), "info.feeds_full", {"value": full}),
		UiEntries.make(&"share", UiIcons.interface(&"chart"), "%d%%" % share, "info.share", {"value": share}),
	])
	var bars: Array[Dictionary] = []
	var by_season: Dictionary = report["people_fed_by_season"]
	var current := simulation.get_season().id
	for season in simulation.catalog.seasons:
		var fed: int = by_season.get(season.id, 0)
		var values := {"season": UiText.translate(season.name_key), "value": fed}
		var state := IconStat.State.CURRENT if season.id == current else IconStat.State.NONE
		var entry := UiEntries.make(season.id, UiIcons.interface(season.id), str(fed), "info.feeds_season", values, state)
		entry["value"] = fed
		bars.append(entry)
	chart.show_bars(bars)
