class_name SeasonChip
extends IconStat

var _progress: ProgressBar


func _init() -> void:
	super(false, UiMetrics.ICON_CHIP, EmberTheme.CHIP)
	custom_minimum_size.x = UiMetrics.SEASON_WIDTH
	_progress = UiBuild.progress()
	_progress.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_progress.offset_left = UiMetrics.LARGE_GAP
	_progress.offset_right = -UiMetrics.LARGE_GAP
	_progress.offset_top = -UiMetrics.PROGRESS_HEIGHT - UiMetrics.GAP
	_progress.offset_bottom = -UiMetrics.GAP
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_progress)


func refresh(simulation: VillageSimulation) -> void:
	var season := simulation.get_season()
	var next := simulation.get_next_season()
	var remaining := simulation.get_season_remaining_ms()
	_progress.value = 1.0 - float(remaining) / float(season.duration_seconds * UiText.MILLISECONDS_PER_SECOND)
	var values := {
		"season": UiText.translate(season.name_key),
		"year": simulation.state.year,
		"next": UiText.translate(next.name_key),
		"time": UiText.duration(remaining),
		"preview": UiText.translate(_preview_key(season, next)),
	}
	show_entry(UiEntries.make(season.id, UiIcons.interface(season.id), UiText.translate(season.name_key), "info.season", values))


func get_progress() -> float:
	return _progress.value


func _preview_key(season: SeasonDefinition, next: SeasonDefinition) -> String:
	if next.requires_winter_clothes and not season.requires_winter_clothes:
		return "hud.preview.winter_clothes"
	if next.firewood_per_ten_villagers > season.firewood_per_ten_villagers:
		return "hud.preview.more_firewood"
	if next.firewood_per_ten_villagers < season.firewood_per_ten_villagers:
		return "hud.preview.less_firewood"
	return "hud.preview.same_firewood"
