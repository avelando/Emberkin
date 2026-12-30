class_name SeasonCard
extends PanelContainer

var _title: Label
var _progress: ProgressBar
var _next: Label
var _preview: Label


func _init() -> void:
	theme_type_variation = EmberTheme.HUD_CARD
	custom_minimum_size.x = UiMetrics.SEASON_CARD_WIDTH
	var layout := UiBuild.column(0)
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(layout)
	_title = UiBuild.label(EmberTheme.HEADING)
	_progress = UiBuild.progress()
	_next = UiBuild.label(EmberTheme.SMALL)
	_preview = UiBuild.label(EmberTheme.SMALL)
	for node: Control in [_title, _progress, _next, _preview]:
		layout.add_child(node)


func refresh(simulation: VillageSimulation) -> void:
	var season := simulation.get_season()
	var next := simulation.get_next_season()
	var remaining := simulation.get_season_remaining_ms()
	_title.text = "%s · %s" % [UiText.translate(season.name_key), UiText.translate("hud.year", {"year": simulation.state.year})]
	_progress.value = 1.0 - float(remaining) / float(season.duration_seconds * UiText.MILLISECONDS_PER_SECOND)
	_next.text = UiText.translate("hud.next_season", {
		"season": UiText.translate(next.name_key),
		"time": UiText.duration(remaining),
	})
	_preview.text = UiText.translate(_preview_key(season, next))


func get_lines() -> PackedStringArray:
	return [_title.text, _next.text, _preview.text]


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
