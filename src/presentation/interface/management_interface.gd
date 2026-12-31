class_name ManagementInterface
extends CanvasLayer

signal placement_requested(definition_id: StringName)
signal placement_cancelled
signal placement_accepted
signal placement_confirmed(building_id: int)
signal building_focus_requested(building_id: int)
signal selection_cleared
signal view_changed
signal view_requested(view: StringName)
signal road_tool_changed(tool_id: StringName, is_moving: bool)

const THEME_PATH := "res://src/presentation/interface/theme/ember_theme.tres"
const DRAWER_SHIFT := Vector2(Motion.PANEL_SHIFT, 0)
const BUILDING := &"building"
const RESOURCE := &"resource"
const SUMMARY_MINIMUM_MS := 60000
const NOTICE_COOLDOWN_MS := 180000

var session: VillageSession
var root: Control
var safe_area: SafeAreaContainer
var hud: Hud
var overview_panel: OverviewPanel
var build_panel: BuildPanel
var building_panel: BuildingPanel
var resource_panel: ResourcePanel
var settings_panel: SettingsPanel
var placement_bar: PlacementBar
var road_bar: RoadBar
var road_tag: RoadTag
var road_swatches: Dictionary[StringName, Texture2D] = {}
var toasts: ToastArea
var guide: GuideCard
var bubble: InfoBubble
var confirm_dialog: ConfirmDialog
var summary_dialog: OfflineSummaryDialog
var problem_dialog: SaveProblemDialog
var catch_up_overlay: CatchUpOverlay
var quit_action: Callable

var _panels: Dictionary[StringName, SidePanel] = {}
var _open_panel: StringName = &""
var _notice_times: Dictionary[String, int] = {}
var _has_reported_save_failure: bool = false
var _refresh_timer: Timer


func _ready() -> void:
	if session == null:
		session = get_node("/root/GameSession") as VillageSession
	get_tree().quit_on_go_back = false
	if not quit_action.is_valid():
		quit_action = get_tree().quit
	_build_tree()
	_connect_session()
	if session.status == VillageSession.Status.NOT_STARTED:
		session.start()
	_on_status_changed(session.status)
	Motion.is_reduced = session.get_flag(SettingsPanel.REDUCED_MOTION)
	_show_unseen_summary()
	if session.was_recovered_from_backup:
		toasts.push(UiText.translate("toast.recovered"))
	refresh()


func open_panel(panel: StringName) -> void:
	if not _panels.has(panel) or session.simulation == null:
		return
	cancel_placement()
	close_road_tool()
	bubble.close()
	var target := _panels[panel]
	var was_open := target.visible
	for other: SidePanel in _panels.values():
		other.visible = other == target
	_open_panel = panel
	if panel == Hud.VILLAGERS:
		overview_panel.show_page(OverviewPanel.JOBS)
	elif panel == Hud.VILLAGE:
		overview_panel.show_page(OverviewPanel.SUMMARY)
	elif panel == Hud.BUILD:
		build_panel.show_category_list()
	target.refresh()
	_refresh_guide()
	view_changed.emit()
	if not was_open:
		Motion.reveal(target, DRAWER_SHIFT)


func open_road_tool() -> void:
	if session.simulation == null:
		return
	cancel_placement()
	close_panels()
	road_bar.tool_id = &""
	road_bar.is_moving = false
	for type in session.simulation.get_road_types():
		if type["is_unlocked"]:
			road_bar.tool_id = type["id"]
			break
	road_bar.visible = true
	hud.toolbar.visible = false
	road_bar.refresh(session.simulation)
	road_tag.visible = false
	_refresh_guide()
	road_tool_changed.emit(road_bar.tool_id, false)


func close_road_tool() -> void:
	if not is_road_tool_open():
		return
	road_bar.visible = false
	road_bar.tool_id = &""
	road_tag.visible = false
	hud.toolbar.visible = true
	_refresh_guide()
	road_tool_changed.emit(&"", false)


func is_road_tool_open() -> bool:
	return road_bar != null and road_bar.visible


func select_road_tool(tool_id: StringName) -> void:
	if not is_road_tool_open():
		return
	road_bar.tool_id = tool_id
	road_bar.is_moving = false
	road_bar.refresh(session.simulation)
	road_tag.visible = false
	road_tool_changed.emit(tool_id, false)


func set_road_moving(is_moving: bool) -> void:
	if not is_road_tool_open():
		return
	road_bar.is_moving = is_moving
	road_bar.refresh(session.simulation)
	road_tool_changed.emit(road_bar.tool_id, is_moving)


func show_road_plan(plan: RoadPlan, screen_position: Vector2) -> void:
	if plan == null:
		road_tag.visible = false
		return
	road_tag.show_plan(plan, screen_position)


func apply_road(plan: RoadPlan, screen_position: Vector2) -> void:
	if not plan.cells.is_empty():
		var result := session.remove_road(plan.cells) if plan.is_erasing() else session.place_road(plan.cells, plan.tool_id)
		if not result.is_ok():
			road_tag.visible = false
			return
	if plan.skipped.is_empty() and not (plan.is_erasing() and plan.cells.is_empty()):
		road_tag.visible = false
		return
	var rest := RoadPlan.new()
	rest.tool_id = plan.tool_id
	rest.skipped = plan.skipped
	road_tag.show_plan(rest, screen_position)


func toggle_panel(panel: StringName) -> void:
	if panel == Hud.ROADS:
		open_road_tool()
	elif _open_panel == panel:
		close_panels()
	else:
		open_panel(panel)


func close_panels() -> void:
	bubble.close()
	if _open_panel == &"":
		return
	var was_building := _open_panel == BUILDING
	_panels[_open_panel].visible = false
	_open_panel = &""
	_refresh_guide()
	view_changed.emit()
	if was_building:
		selection_cleared.emit()


func get_open_panel() -> StringName:
	return _open_panel


func open_building(building_id: int) -> void:
	if session.simulation == null or session.simulation.state.find_building(building_id) == null:
		return
	open_panel(BUILDING)
	building_panel.show_building(building_id)
	view_changed.emit()


func explain(anchor: Control, entry: Dictionary) -> void:
	var route: Dictionary = entry.get("route", {})
	var action := Callable()
	if not route.is_empty() and not (route.get("kind") == UiContent.ROUTE_BUILDING and route.get("target") == &""):
		action = func() -> void: follow(route)
	bubble.show_for(anchor, entry, action)


func follow(route: Dictionary) -> void:
	if session.simulation == null or route.is_empty():
		return
	bubble.close()
	match route["kind"]:
		UiContent.ROUTE_BUILD:
			open_panel(Hud.BUILD)
			build_panel.show_category(route["target"])
		UiContent.ROUTE_JOBS:
			open_panel(Hud.VILLAGERS)
		UiContent.ROUTE_RESOURCE:
			open_resource(route["target"])
		UiContent.ROUTE_BUILDING:
			_follow_building(route["target"])


func open_resource(resource_id: StringName) -> void:
	open_panel(RESOURCE)
	resource_panel.show_resource(resource_id)


func begin_placement(definition_id: StringName) -> void:
	close_panels()
	close_road_tool()
	placement_bar.definition_id = definition_id
	placement_bar.refresh(session.catalog)
	placement_bar.visible = true
	hud.toolbar.visible = false
	_refresh_guide()
	show_reach(-1)
	placement_requested.emit(definition_id)


func get_placement_definition() -> StringName:
	return placement_bar.definition_id


func is_placing() -> bool:
	return placement_bar.definition_id != &""


func confirm_placement(cell: Vector2i) -> CommandResult:
	if not is_placing():
		return CommandResult.failure(CommandResult.Code.NOT_ALLOWED)
	var result := session.place_building(placement_bar.definition_id, cell)
	if result.is_ok():
		_end_placement()
		placement_confirmed.emit(result.details["building_id"])
	return result


func show_placement_result(result: CommandResult) -> void:
	if not is_placing():
		return
	placement_bar.refresh(session.catalog)
	placement_bar.show_validity(result.is_ok(), describe_result(result))


func cancel_placement() -> void:
	if not is_placing():
		return
	_end_placement()
	placement_cancelled.emit()


func get_free_width() -> float:
	return safe_area.get_global_rect().end.x - safe_area.right_margin() - UiMetrics.DRAWER_WIDTH


func show_reach(people: int) -> void:
	placement_bar.show_reach(people)
	building_panel.reach_people = people
	if _open_panel == BUILDING:
		building_panel.refresh()


func show_collection(result: CommandResult) -> void:
	if result.is_ok():
		toasts.push(UiText.translate("toast.collected", {
			"count": result.details["amount"],
			"name": UiText.resource_name(session.catalog, result.details["resource_id"]),
		}))


func describe_result(result: CommandResult) -> String:
	return UiText.describe_result(session.catalog, result)


func go_back() -> void:
	if session.status != VillageSession.Status.RUNNING:
		_quit()
	elif bubble.visible:
		bubble.close()
	elif confirm_dialog.visible:
		confirm_dialog.close()
	elif summary_dialog.visible:
		summary_dialog.close()
	elif is_placing():
		cancel_placement()
	elif is_road_tool_open():
		close_road_tool()
	elif _open_panel != &"":
		close_panels()
	else:
		_quit()


func refresh() -> void:
	if session.simulation == null:
		return
	hud.refresh()
	if is_road_tool_open():
		road_bar.refresh(session.simulation)
	_refresh_guide()
	if _open_panel != &"":
		_panels[_open_panel].refresh()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _show_unseen_summary() -> void:
	if session.status == VillageSession.Status.RUNNING and session.offline_summary != null and not summary_dialog.visible:
		_on_absence_applied(session.offline_summary, session.offline_window)


func _build_tree() -> void:
	root = Control.new()
	root.name = "Root"
	root.theme = load(THEME_PATH) as Theme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	root.add_child(TranslationWatcher.new(_on_locale_changed))
	safe_area = SafeAreaContainer.new()
	safe_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(safe_area)
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_area.add_child(stage)
	hud = Hud.new()
	hud.bind(session)
	hud.panel_requested.connect(toggle_panel)
	hud.view_requested.connect(func(view: StringName) -> void: view_requested.emit(view))
	stage.add_child(hud)
	_build_panels(stage)
	_build_overlays(stage)
	bubble = InfoBubble.new()
	stage.add_child(bubble)
	_refresh_timer = Timer.new()
	_refresh_timer.wait_time = UiMetrics.REFRESH_INTERVAL_SECONDS
	_refresh_timer.autostart = true
	_refresh_timer.timeout.connect(refresh)
	add_child(_refresh_timer)


func _build_panels(stage: Control) -> void:
	overview_panel = OverviewPanel.new()
	build_panel = BuildPanel.new()
	building_panel = BuildingPanel.new()
	resource_panel = ResourcePanel.new()
	settings_panel = SettingsPanel.new()
	_panels = {
		Hud.VILLAGERS: overview_panel,
		Hud.VILLAGE: overview_panel,
		Hud.BUILD: build_panel,
		BUILDING: building_panel,
		RESOURCE: resource_panel,
		Hud.SETTINGS: settings_panel,
	}
	for panel: SidePanel in [overview_panel, build_panel, building_panel, resource_panel, settings_panel]:
		panel.bind(session)
		panel.visible = false
		panel.anchor_left = 1.0
		panel.anchor_right = 1.0
		panel.anchor_bottom = 1.0
		panel.offset_left = -UiMetrics.DRAWER_WIDTH
		panel.close_requested.connect(close_panels)
		stage.add_child(panel)
	build_panel.placement_requested.connect(begin_placement)
	build_panel.roads_requested.connect(open_road_tool)
	overview_panel.building_selected.connect(_on_building_selected)
	settings_panel.preferences_changed.connect(_refresh_guide)


func _build_overlays(stage: Control) -> void:
	placement_bar = PlacementBar.new()
	placement_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	placement_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	placement_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	placement_bar.cancel_pressed.connect(cancel_placement)
	placement_bar.confirm_pressed.connect(func() -> void: placement_accepted.emit())
	stage.add_child(placement_bar)
	road_bar = RoadBar.new()
	road_bar.swatches = road_swatches
	road_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	road_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	road_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	road_bar.tool_chosen.connect(select_road_tool)
	road_bar.moving_toggled.connect(set_road_moving)
	road_bar.details_requested.connect(explain)
	road_bar.close_pressed.connect(close_road_tool)
	stage.add_child(road_bar)
	road_tag = RoadTag.new()
	stage.add_child(road_tag)
	var notices := UiBuild.column()
	notices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notices.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notices.grow_horizontal = Control.GROW_DIRECTION_BOTH
	notices.offset_top = UiMetrics.TOP_BAR_HEIGHT + UiMetrics.SCREEN_MARGIN
	stage.add_child(notices)
	guide = GuideCard.new()
	guide.follow_requested.connect(follow)
	guide.dismissed.connect(_dismiss_guide)
	notices.add_child(guide)
	toasts = ToastArea.new()
	toasts.custom_minimum_size.x = UiMetrics.GUIDE_WIDTH
	notices.add_child(toasts)
	confirm_dialog = ConfirmDialog.new()
	summary_dialog = OfflineSummaryDialog.new()
	problem_dialog = SaveProblemDialog.new()
	catch_up_overlay = CatchUpOverlay.new()
	for dialog: ModalDialog in [confirm_dialog, summary_dialog, catch_up_overlay, problem_dialog]:
		root.add_child(dialog)
	building_panel.confirmation_requested.connect(confirm_dialog.ask)
	problem_dialog.retry_chosen.connect(session.retry_load)
	problem_dialog.new_village_chosen.connect(session.start_new_village)
	problem_dialog.quit_chosen.connect(_quit)


func _connect_session() -> void:
	session.status_changed.connect(_on_status_changed)
	session.village_opened.connect(_on_village_opened)
	session.catch_up_progressed.connect(catch_up_overlay.show_progress)
	session.absence_applied.connect(_on_absence_applied)
	session.event_raised.connect(_on_event_raised)
	session.command_finished.connect(_on_command_finished)
	session.save_finished.connect(_on_save_finished)


func _end_placement() -> void:
	placement_bar.definition_id = &""
	placement_bar.visible = false
	hud.toolbar.visible = true
	_refresh_guide()
	view_changed.emit()


func _quit() -> void:
	session.flush()
	quit_action.call()


func _on_status_changed(status: VillageSession.Status) -> void:
	var has_village := session.simulation != null and status != VillageSession.Status.NEEDS_DECISION
	safe_area.visible = has_village
	if status == VillageSession.Status.NEEDS_DECISION:
		problem_dialog.show_problem(session.save_problem)
	else:
		problem_dialog.close()
	if status == VillageSession.Status.CATCHING_UP:
		catch_up_overlay.show_progress(0.0)
		catch_up_overlay.open()
		confirm_dialog.close()
	else:
		catch_up_overlay.close()
	refresh()


func _follow_building(definition_id: StringName) -> void:
	for building in session.simulation.state.buildings:
		if building.definition_id == definition_id:
			open_building(building.id)
			building_focus_requested.emit(building.id)
			return
	if session.catalog.get_building(definition_id) != null:
		open_panel(Hud.BUILD)
		build_panel.show_detail(definition_id)


func _refresh_guide() -> void:
	if guide == null or session.simulation == null:
		return
	var is_quiet := _open_panel != &"" or is_placing() or is_road_tool_open() or session.get_flag(SettingsPanel.GUIDE_DISMISSED)
	guide.show_step({} if is_quiet else UiContent.guide_step(session.simulation))


func _dismiss_guide() -> void:
	session.set_flag(SettingsPanel.GUIDE_DISMISSED, true)
	_refresh_guide()


func _on_village_opened(_simulation: VillageSimulation) -> void:
	_notice_times.clear()
	if session.was_recovered_from_backup:
		toasts.push(UiText.translate("toast.recovered"))


func _on_absence_applied(summary: OfflineSummary, window: OfflineWindow) -> void:
	if summary.elapsed_ms >= SUMMARY_MINIMUM_MS:
		summary_dialog.show_summary(session.simulation, summary, window)
	elif window.clock_went_backwards:
		toasts.push(UiText.translate("toast.clock_backwards"))
	refresh()


func _on_building_selected(building_id: int) -> void:
	open_building(building_id)
	building_focus_requested.emit(building_id)


func _on_command_finished(_command: StringName, result: CommandResult) -> void:
	if not result.is_ok():
		toasts.push(describe_result(result))
	refresh.call_deferred()


func _on_save_finished(result: SaveResult) -> void:
	if result.is_ok():
		_has_reported_save_failure = false
	elif not _has_reported_save_failure:
		_has_reported_save_failure = true
		toasts.push(UiText.translate("toast.save_failed"))


func _on_event_raised(event: SimulationEvent) -> void:
	var message := _describe_event(event)
	if not message.is_empty():
		toasts.push(message)


func _describe_event(event: SimulationEvent) -> String:
	var simulation := session.simulation
	var catalog := simulation.catalog
	var details := event.details
	match event.kind:
		SimulationEvent.Kind.CONSTRUCTION_COMPLETED:
			var building := simulation.state.find_building(details["building_id"])
			if building != null:
				return UiText.translate("toast.construction_completed", {
					"name": UiText.building_name(catalog, building.definition_id),
					"level": details["level"],
				})
		SimulationEvent.Kind.HOUSE_EVOLVED:
			return UiText.translate("toast.house_evolved", {"level": details["level"]})
		SimulationEvent.Kind.VILLAGER_ARRIVED:
			var villager := simulation.state.find_villager(details["villager_id"])
			if villager != null:
				return UiText.translate("toast.villager_arrived", {"name": villager.given_name})
		SimulationEvent.Kind.SEASON_CHANGED:
			return UiText.translate("toast.season_changed", {
				"season": UiText.season_name(catalog, details["season_id"]),
				"year": details["year"],
			})
		SimulationEvent.Kind.SEASON_WARNING:
			return UiText.translate("toast.season_warning", {
				"season": UiText.season_name(catalog, details["season_id"]),
				"time": UiText.duration(details["remaining_ms"]),
			})
		SimulationEvent.Kind.CLOTHES_WORN_OUT:
			return UiText.translate("toast.clothes_worn", {"count": details["count"]})
		SimulationEvent.Kind.RESOURCE_SHORTAGE:
			if _is_notice_due("shortage.%s" % details["resource_id"], event.at_ms):
				return UiText.translate("toast.shortage", {"name": UiText.resource_name(catalog, details["resource_id"])})
		SimulationEvent.Kind.STORAGE_FULL:
			var building := simulation.state.find_building(details["building_id"])
			if building != null and _is_notice_due("full.%s" % building.definition_id, event.at_ms):
				return UiText.translate("toast.storage_full", {"name": UiText.building_name(catalog, building.definition_id)})
	return ""


func _is_notice_due(key: String, at_ms: int) -> bool:
	if _notice_times.has(key) and at_ms - _notice_times[key] < NOTICE_COOLDOWN_MS:
		return false
	_notice_times[key] = at_ms
	return true


func _on_locale_changed() -> void:
	toasts.clear()
	bubble.close()
	road_tag.visible = false
	if session.status == VillageSession.Status.NEEDS_DECISION:
		problem_dialog.refresh()
	if session.simulation == null:
		return
	placement_bar.refresh(session.catalog)
	if summary_dialog.visible:
		summary_dialog.refresh(session.simulation)
	confirm_dialog.close()
	refresh()
