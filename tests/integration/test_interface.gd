extends SessionTestCase


func test_hud_shows_the_real_numbers() -> void:
	var session := start_session()
	var interface := open_interface(session)
	var simulation := session.simulation
	var foods := 0
	for definition in catalog.get_resources_in(&"food"):
		foods += simulation.get_amount(definition.id)
	assert_equal(interface.hud.get_stat_text(&"food"), str(foods), "foods are summed")
	for resource_id: StringName in UiContent.MAIN_RESOURCES:
		assert_equal(interface.hud.get_stat_text(resource_id), str(simulation.get_amount(resource_id)), String(resource_id))
	assert_false(interface.hud.stats.has(&"grain"), "separate foods stay in the warehouse")
	assert_equal(interface.hud.get_stat_text(&"villagers"), "15", "population")
	assert_false(interface.hud.stats[&"happiness"].visible, "hidden until the simulation offers it")
	assert_true(interface.hud.toolbar_buttons[Hud.ROADS].visible, "roads are offered")
	assert_equal(interface.hud.season_chip.get_value_text(), "Spring", "season")
	assert_equal(interface.hud.season_chip.entry["title"], "Spring · Year 1", "year")
	assert_true(interface.hud.season_chip.entry["hint"].begins_with("Summer in 30 min."), "next season")
	assert_ok(session.place_building(&"house", find_free_cell(simulation, &"house")), "placed")
	interface.refresh()
	assert_true(interface.hud.stats[&"wood"].entry["hint"].contains("Reserved for works: 30."), "reservation")


func test_alerts_are_ordered_limited_and_lead_somewhere() -> void:
	var session := start_session()
	for definition in catalog.get_resources_in(&"food"):
		set_amount(session.simulation, definition.id, 0)
	set_amount(session.simulation, &"firewood", 0)
	var interface := open_interface(session)
	var alerts := interface.hud.alerts
	assert_true(alerts.get_ids().size() <= AlertColumn.MAXIMUM_ENTRIES, "bounded")
	assert_equal(alerts.get_ids().slice(0, 2), [&"food", &"firewood"] as Array[StringName], "critical first")
	assert_equal(alerts.badges[0].state, IconStat.State.CRITICAL, "shape marks severity")
	alerts.badges[0].pressed.emit()
	assert_equal(interface.bubble.get_title(), "Food", "name")
	assert_equal(interface.bubble.get_hint(), "Not enough food for the next meal!", "one sentence")
	interface.bubble.action_button.pressed.emit()
	assert_false(interface.bubble.visible, "closed")
	assert_equal(interface.get_open_panel(), Hud.BUILD, "leads to the fix")
	assert_equal(interface.build_panel.category, UiContent.FOOD, "food category")


func test_supply_needs_describe_hunger_and_cold() -> void:
	var hungry := {"id": &"food", "severity": NeedsSystem.Severity.WARNING, "details": {"available": 150, "hunger_permille": 100}}
	var cold := {"id": &"firewood", "severity": NeedsSystem.Severity.WARNING, "details": {"available": 189, "cold_permille": 80}}
	assert_equal(UiText.need(catalog, hungry), "Villagers are still hungry.", "hunger")
	assert_equal(UiText.need(catalog, cold), "Villagers are feeling the cold.", "cold")


func test_jobs_page_numbers_and_limits() -> void:
	var session := start_session()
	var interface := open_interface(session)
	interface.open_panel(Hud.VILLAGERS)
	var panel := interface.overview_panel
	assert_equal(panel.page, OverviewPanel.JOBS, "jobs page")
	var row := panel.get_row(&"farmer")
	assert_true(row.minus_button.disabled, "cannot go below zero")
	var presses := 0
	while not row.plus_button.disabled and presses < 100:
		row.plus_button.stepped.emit()
		presses += 1
	assert_equal(presses, 15, "stops at the limit")
	assert_equal(row.get_count_text(), "15", "all villagers")
	assert_true(row.plus_button.disabled, "no one left")
	assert_true(panel.get_row(&"builder").plus_button.disabled, "for every profession")
	assert_false(row.minus_button.disabled, "can remove")
	assert_equal(row.get_fact_text(&"idle"), "15", "idle")
	row.minus_button.stepped.emit()
	assert_equal(row.get_count_text(), "14", "removed")
	assert_equal(interface.toasts.messages(), PackedStringArray(), "no refusals from the buttons")


func test_village_overview_shows_people_needs_food_and_services() -> void:
	var session := start_session()
	spawn(session.simulation, &"house")
	var interface := open_interface(session)
	interface.hud.toolbar_buttons[Hud.VILLAGE].pressed.emit()
	var panel := interface.overview_panel
	var summary := session.simulation.get_population_summary()
	assert_equal(panel.people.get_text(&"total"), "15", "total")
	assert_equal(panel.people.get_text(&"unassigned"), str(summary["unassigned"]), "free")
	assert_equal(panel.people.get_text(&"housing"), "%d/%d" % [summary["housed"], summary["housing_capacity"]], "beds")
	assert_equal(panel.people.get_text(&"camping"), str(summary["camping"]), "camping")
	assert_equal(panel.services.get_text(&"health"), "0/15", "health coverage")
	assert_false(panel.needs.get_ids().is_empty(), "needs")
	panel.tabs.buttons[OverviewPanel.FOOD].pressed.emit()
	for definition in catalog.get_resources_in(&"food"):
		var expected := "%d/%d" % [session.simulation.get_amount(definition.id), session.simulation.get_capacity(definition.id)]
		assert_equal(panel.food_rows[definition.id].get_text(definition.id), expected, String(definition.id))


func test_tapping_the_campfire_opens_its_details_and_the_overview() -> void:
	var session := start_session()
	var interface := open_interface(session)
	interface.open_building(session.simulation.state.buildings.filter(func(b: BuildingState) -> bool: return b.definition_id == &"campfire")[0].id)
	assert_true(interface.building_panel.overview_button.visible, "offers the overview")
	interface.building_panel.overview_button.pressed.emit()
	assert_equal(interface.get_open_panel(), Hud.VILLAGE, "overview")


func test_holding_a_step_button_repeats() -> void:
	var session := start_session()
	var interface := open_interface(session)
	interface.open_panel(Hud.VILLAGERS)
	var button := interface.overview_panel.get_row(&"farmer").plus_button
	var steps: Array[int] = []
	button.stepped.connect(func() -> void: steps.append(1))
	button.button_down.emit()
	await (Engine.get_main_loop() as SceneTree).create_timer(1.0).timeout
	button.button_up.emit()
	button.pressed.emit()
	var held := steps.size()
	assert_true(held >= 3, "repeated: %d" % held)
	await (Engine.get_main_loop() as SceneTree).create_timer(0.4).timeout
	assert_equal(steps.size(), held, "stops on release")
	button.button_down.emit()
	button.button_up.emit()
	button.pressed.emit()
	assert_equal(steps.size(), held + 1, "a tap is one step")


func test_build_menu_highlights_what_is_missing() -> void:
	var session := start_session()
	set_amount(session.simulation, &"wood", 10)
	var interface := open_interface(session)
	interface.open_panel(Hud.BUILD)
	var panel := interface.build_panel
	var card := panel.cards[&"house"]
	assert_equal(card.availability, BuildCard.Availability.MISSING, "unavailable")
	assert_equal(card.get_status_text(), "Missing", "said in words")
	var footprint := catalog.get_building(&"house").footprint
	assert_equal(card.get_fact_texts(), PackedStringArray(["%d×%d" % [footprint.x, footprint.y], "4"]), "size and beds on the card")
	assert_equal(card.get_cost_texts(), PackedStringArray(["10/30 ✗"]), "have and need, marked without colour")
	card.pressed.emit()
	assert_equal(panel.selected_id, &"house", "selected")
	assert_true(panel.detail.build_button.disabled, "cannot build")
	assert_equal(panel.detail.get_missing_text(), "Not enough resources.\nMissing: Wood 20", "reason")
	assert_equal(panel.detail.costs.find_stat(&"wood").state, IconStat.State.UNMET, "marked")
	assert_equal(panel.detail.functions.get_text(&"houses"), "4", "houses")
	assert_equal(panel.detail.functions.get_text(&"footprint"), "3×3" if catalog.get_building(&"house").footprint.x == 3 else "2×2", "size")
	set_amount(session.simulation, &"wood", 80)
	interface.refresh()
	assert_false(panel.detail.build_button.disabled, "available")
	panel.back_button.pressed.emit()
	assert_equal(card.availability, BuildCard.Availability.AFFORDABLE, "ready")


func test_build_categories_follow_what_buildings_do() -> void:
	var session := start_session()
	var interface := open_interface(session)
	interface.open_panel(Hud.BUILD)
	var panel := interface.build_panel
	var expected: Dictionary[StringName, StringName] = {
		&"house": &"housing", &"farm": &"food", &"orchard": &"food", &"fishing_house": &"food",
		&"lumber_hut": &"materials", &"mine": &"materials", &"bandstand": &"services", &"healer_hut": &"services",
	}
	for id in expected:
		assert_equal(UiContent.build_category(catalog, catalog.get_building(id)), expected[id], String(id))
	for id: StringName in UiContent.CATEGORIES:
		if id == UiContent.ROADS or not panel.tabs.is_shown(id):
			continue
		panel.tabs.buttons[id].pressed.emit()
		assert_false(panel.get_listed_ids().is_empty(), "%s has cards" % id)
	assert_false(panel.tabs.is_shown(&"beauty"), "beauty stays hidden")
	panel.tabs.buttons[UiContent.ROADS].pressed.emit()
	assert_true(interface.is_road_tool_open(), "roads open their own tool")
	assert_equal(interface.get_open_panel(), &"", "the menu makes room")


func test_build_options_agree_with_the_simulation() -> void:
	var session := start_session()
	var simulation := session.simulation
	simulation.state.protected_stock[&"wood"] = 100
	normalize(simulation)
	for definition in catalog.buildings:
		var expected := VillageQueries.check_build_option(simulation, definition)
		var actual := simulation.check_placement(definition.id, find_free_cell(simulation, definition.id))
		assert_equal(expected.code, actual.code, String(definition.id))
		assert_equal(expected.details.get("missing"), actual.details.get("missing"), "%s missing" % definition.id)


func test_placement_flow_and_refusals() -> void:
	var session := start_session()
	var interface := open_interface(session)
	var requested: Array[StringName] = []
	var confirmed: Array[int] = []
	var cancelled: Array[bool] = []
	interface.placement_requested.connect(func(id: StringName) -> void: requested.append(id))
	interface.placement_confirmed.connect(func(id: int) -> void: confirmed.append(id))
	interface.placement_cancelled.connect(func() -> void: cancelled.append(true))
	interface.open_panel(Hud.BUILD)
	interface.build_panel.cards[&"house"].pressed.emit()
	interface.build_panel.detail.build_button.pressed.emit()
	assert_equal(requested, [&"house"] as Array[StringName], "requested")
	assert_equal(interface.get_open_panel(), &"", "panel closed")
	assert_equal(interface.placement_bar.get_prompt(), "Choose a spot for: House", "prompt")
	assert_false(interface.hud.toolbar.visible, "toolbar hidden")
	var refused := interface.confirm_placement(Vector2i(-5, -5))
	assert_code(refused, CommandResult.Code.OUT_OF_BOUNDS, "refused")
	assert_true(interface.is_placing(), "still placing")
	assert_equal(interface.toasts.messages(), PackedStringArray(["That spot is outside the village."]), "toast")
	assert_ok(interface.confirm_placement(find_free_cell(session.simulation, &"house")), "placed")
	assert_equal(confirmed.size(), 1, "confirmed")
	assert_false(interface.is_placing(), "done")
	interface.begin_placement(&"house")
	interface.placement_bar.cancel_button.pressed.emit()
	assert_equal(cancelled.size(), 1, "cancelled")


func test_building_panel_production_and_recipes() -> void:
	var session := start_session()
	var farm := spawn(session.simulation, &"farm")
	assert_ok(session.set_profession_count(&"farmer", 3), "farmers")
	var interface := open_interface(session)
	interface.open_building(farm.id)
	var panel := interface.building_panel
	assert_equal(panel.get_title(), "Farm", "title")
	assert_equal(panel.get_level_text(), "Level 1", "level")
	assert_equal(panel.get_status_text(), "Working", "status")
	assert_equal(panel.get_workers_text(), "3/4", "workers")
	assert_ok(session.select_recipe(farm.id, &"grow_grain"), "grain")
	interface.refresh()
	assert_equal(panel.food_section.stats.get_text(&"feeds_full"), str(session.simulation.get_feeding_report(farm.id)["people_fed_full_staff"]), "full staff")
	assert_equal(panel.food_section.chart.get_values().size(), 4, "one bar per season")
	assert_ok(session.select_recipe(farm.id, &""), "automatic again")
	interface.refresh()
	var automatic := panel.production_section.get_recipe_button(&"")
	var flax := panel.production_section.get_recipe_button(&"grow_flax")
	assert_equal(automatic.text, "✓ Automatic", "automatic by default")
	assert_true(automatic.icon != null and flax.icon != null, "recipes show pictures")
	flax.pressed.emit()
	assert_equal(farm.selected_recipe_id, &"grow_flax", "selected")
	assert_equal(flax.text, "✓ Grow flax", "marked")
	assert_equal(panel.production_section.get_current_text(), "Making: Grow flax", "current")
	pass_time(session, 60_000)
	interface.refresh()
	assert_true(is_equal_approx(snappedf(panel.production_section.get_progress(), 0.001), snappedf(session.simulation.get_production_progress(farm.id), 0.001)), "progress")
	panel.enable_button.pressed.emit()
	assert_false(farm.is_enabled, "paused")
	assert_equal(panel.get_status_text(), "Paused by you", "reason in words")
	assert_equal(panel.get_solution_text(), "Resume work below.", "how to solve it")
	assert_equal(panel.enable_button.text, "Resume work", "button")


func test_upgrade_reasons_and_cancel_with_confirmation() -> void:
	var session := start_session()
	var farm := spawn(session.simulation, &"farm", 2)
	spawn(session.simulation, &"warehouse", 2)
	var cost := catalog.get_building(&"farm").get_level(3).cost
	var cost_text := UiText.amounts(catalog, cost)
	assert_equal(cost.size(), 3, "covers a cost with several materials")
	for resource_id: StringName in cost:
		set_amount(session.simulation, resource_id, 0)
	var interface := open_interface(session)
	interface.open_building(farm.id)
	var panel := interface.building_panel
	assert_true(panel.upgrade_section.button.disabled, "unaffordable")
	assert_equal(panel.upgrade_section.get_status_text(), "Not enough resources.\nMissing: " + cost_text, "reason")
	stock_up(session.simulation, cost.keys())
	interface.refresh()
	panel.upgrade_section.button.pressed.emit()
	assert_true(farm.is_under_construction(), "upgrading")
	assert_true(panel.construction_section.visible, "work shown")
	assert_false(panel.upgrade_section.visible, "no double upgrade")
	panel.construction_section.cancel_button.pressed.emit()
	assert_true(interface.confirm_dialog.visible, "confirm")
	assert_equal(interface.confirm_dialog.get_lines(), PackedStringArray(["Freed from reserve: " + cost_text]), "returned")
	interface.confirm_dialog.keep_button.pressed.emit()
	assert_true(farm.is_under_construction(), "kept")
	panel.construction_section.cancel_button.pressed.emit()
	interface.confirm_dialog.accept_button.pressed.emit()
	assert_false(farm.is_under_construction(), "cancelled")


func test_refund_previews_match_the_simulation() -> void:
	var session := start_session()
	var simulation := session.simulation
	var farm := spawn(simulation, &"farm", 2)
	set_amount(simulation, &"wood", simulation.get_capacity(&"wood") - 5)
	var preview := VillageQueries.preview_demolition(simulation, farm)
	var wood := simulation.get_amount(&"wood")
	var cloth := simulation.get_amount(&"cloth")
	assert_ok(simulation.demolish_building(farm.id), "demolished")
	assert_equal(simulation.get_amount(&"wood") - wood, preview["recovered"].get(&"wood", 0), "wood")
	assert_equal(simulation.get_amount(&"cloth") - cloth, preview["recovered"].get(&"cloth", 0), "cloth")
	assert_equal(preview["lost"].get(&"wood", 0), 7, "overflow announced")
	assert_ok(session.set_profession_count(&"builder", 2), "builders")
	assert_ok(session.place_building(&"house", find_free_cell(simulation, &"house")), "placed")
	pass_time(session, 20_000)
	var site := simulation.state.buildings.back() as BuildingState
	var cancellation := VillageQueries.preview_cancellation(simulation, site)
	var before := simulation.get_amount(&"wood")
	assert_true(site.construction.stages_consumed > 0, "some material used")
	assert_ok(simulation.cancel_construction(site.id), "cancelled")
	assert_equal(simulation.get_amount(&"wood") - before, cancellation["recovered"].get(&"wood", 0), "recovered")


func test_demolition_refusal_is_explained() -> void:
	var session := start_session()
	var house := spawn(session.simulation, &"house")
	for index in 4:
		PopulationSystem.new(SimulationContext.new(catalog, session.simulation.state), null).add_villager()
	normalize(session.simulation)
	var interface := open_interface(session)
	interface.open_building(house.id)
	interface.building_panel.demolish_button.pressed.emit()
	interface.confirm_dialog.accept_button.pressed.emit()
	assert_equal(interface.toasts.messages(), PackedStringArray(["Its residents would have nowhere to sleep."]), "toast")


func test_works_page_lists_queue_and_buildings() -> void:
	var session := start_session()
	var interface := open_interface(session)
	for index in 2:
		assert_ok(session.place_building(&"house", find_free_cell(session.simulation, &"house")), "placed")
	var focused: Array[int] = []
	interface.building_focus_requested.connect(func(id: int) -> void: focused.append(id))
	interface.open_panel(Hud.VILLAGE)
	var panel := interface.overview_panel
	panel.tabs.buttons[OverviewPanel.WORKS].pressed.emit()
	assert_equal(panel.site_rows[0].get_lines(), PackedStringArray(["House", "Waiting for builders"]), "active")
	assert_equal(panel.site_rows[1].get_lines(), PackedStringArray(["House", "Waiting"]), "queued")
	assert_equal(panel.building_buttons.size(), 3, "standing buildings")
	panel.building_buttons[0].pressed.emit()
	assert_equal(interface.get_open_panel(), ManagementInterface.BUILDING, "details")
	assert_equal(focused.size(), 1, "map asked to focus")


func test_storage_lists_its_items_and_protects_stock() -> void:
	var session := start_session()
	var interface := open_interface(session)
	var simulation := session.simulation
	interface.follow(UiContent.building_route(UiContent.WAREHOUSE))
	var storage := interface.building_panel.storage_section.stats
	for id: StringName in [&"grain", &"fish", &"fruit", &"cloth", &"winter_clothes"]:
		assert_equal(storage.get_text(id), "%d/%d" % [simulation.get_amount(id), simulation.get_capacity(id)], String(id))
	assert_false(storage.get_ids().has(&"wood"), "materials live in the stockyard")
	interface.follow(UiContent.building_route(UiContent.STOCKYARD))
	for id: StringName in UiContent.YARD_RESOURCES:
		assert_true(interface.building_panel.storage_section.stats.get_ids().has(id), String(id))
	interface.building_panel.storage_section.stats.find_stat(&"wood").pressed.emit()
	assert_equal(interface.bubble.get_title(), "Wood", "explained first")
	interface.bubble.action_button.pressed.emit()
	var panel := interface.resource_panel
	assert_equal(panel.get_title(), "Wood", "title")
	assert_equal(panel.get_stat_text(&"capacity"), str(simulation.get_capacity(&"wood")), "capacity")
	assert_true(panel.minus_button.disabled, "not below zero")
	panel.plus_button.stepped.emit()
	panel.plus_button.stepped.emit()
	assert_equal(panel.get_protected_text(), "10", "protected")
	assert_equal(simulation.state.protected_stock[&"wood"], 10, "command used")


func test_house_panel_shows_residents_needs_and_materials() -> void:
	var session := start_session()
	var house := spawn(session.simulation, &"house")
	var interface := open_interface(session)
	interface.open_building(house.id)
	var section := interface.building_panel.household_section
	var report := session.simulation.get_household_report(house.id)
	assert_equal(section.residents.get_text(&"residents"), "%d/%d" % [report["residents"], report["capacity"]], "residents")
	for need: Dictionary in report["needs"]:
		var expected := IconStat.State.MET if need["is_met"] else IconStat.State.UNMET
		assert_equal(section.needs.find_stat(need["id"]).state, expected, String(need["id"]))
	assert_equal(section.materials.get_ids().size(), report["materials"].size(), "materials")
	assert_false(interface.building_panel.upgrade_section.visible, "no manual upgrade")


func test_the_guide_points_at_the_next_step_and_stays_dismissed() -> void:
	var session := start_session()
	var interface := open_interface(session)
	assert_equal(interface.guide.step_id, &"farm", "first a farm")
	interface.guide.show_button.pressed.emit()
	assert_equal(interface.get_open_panel(), Hud.BUILD, "points at the menu")
	assert_equal(interface.build_panel.selected_id, &"farm", "at the farm")
	assert_false(interface.guide.visible, "never in the way of a panel")
	interface.close_panels()
	spawn(session.simulation, &"farm")
	interface.refresh()
	assert_equal(interface.guide.step_id, &"farmers", "then farmers")
	assert_ok(session.set_profession_count(&"farmer", 2), "farmers")
	interface.refresh()
	assert_equal(interface.guide.step_id, &"house", "then a house")
	interface.guide.dismiss_button.pressed.emit()
	assert_false(interface.guide.visible, "dismissed")
	var again := open_interface(session)
	assert_false(again.guide.visible, "remembered")
	again.open_panel(Hud.SETTINGS)
	again.settings_panel.guide_button.pressed.emit()
	assert_true(again.guide.visible, "can come back")


func test_icons_explain_themselves_and_never_block() -> void:
	var session := start_session()
	var interface := open_interface(session)
	var tree := Engine.get_main_loop() as SceneTree
	interface.hud.stats[&"food"].pressed.emit()
	assert_equal(interface.bubble.get_title(), "Food", "name")
	assert_false(interface.bubble.get_hint().is_empty(), "sentence")
	await tree.process_frame
	assert_equal(_blockers(interface.root, interface.root.size / 2.0), PackedStringArray(), "the map stays free")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = interface.root.size / 2.0
	interface.bubble._input(press)
	assert_false(interface.bubble.visible, "one tap anywhere closes it")


func test_reduced_motion_is_remembered() -> void:
	var session := start_session()
	var interface := open_interface(session)
	interface.open_panel(Hud.SETTINGS)
	interface.settings_panel.motion_button.pressed.emit()
	assert_true(Motion.is_reduced and session.get_flag(SettingsPanel.REDUCED_MOTION), "stored")
	interface.settings_panel.motion_button.pressed.emit()
	assert_false(Motion.is_reduced, "restored")


func test_refresh_stays_cheap_with_a_full_village() -> void:
	var session := start_session()
	var simulation := session.simulation
	for definition_id: StringName in [&"farm", &"house", &"house", &"house", &"lumber_hut", &"orchard"]:
		spawn(simulation, definition_id)
	var population := PopulationSystem.new(SimulationContext.new(catalog, simulation.state), null)
	while simulation.state.villagers.size() < 120:
		population.add_villager()
	normalize(simulation)
	var interface := open_interface(session)
	for panel: StringName in [&"", Hud.VILLAGERS, Hud.VILLAGE, Hud.BUILD]:
		if panel != &"":
			interface.open_panel(panel)
		interface.refresh()
		var started := Time.get_ticks_usec()
		for index in 20:
			interface.refresh()
		var average := (Time.get_ticks_usec() - started) / 20000.0
		print("PERF interface refresh with 120 villagers %s: %.2f ms" % [panel, average])
		assert_true(average < 25.0, "%s %.2f ms" % [panel, average])


func test_one_panel_at_a_time_and_back_button() -> void:
	var session := start_session()
	var interface := open_interface(session)
	interface.hud.toolbar_buttons[Hud.BUILD].pressed.emit()
	interface.hud.toolbar_buttons[Hud.SETTINGS].pressed.emit()
	assert_false(interface.build_panel.visible, "replaced")
	assert_true(interface.settings_panel.visible, "open")
	interface.go_back()
	assert_false(interface.settings_panel.visible, "closed")
	interface.go_back()
	assert_equal(quit_requests, 1, "leaves the game")


func test_long_absence_shows_a_summary() -> void:
	var session := start_session()
	assert_ok(session.set_profession_count(&"builder", 2), "builders")
	assert_ok(session.place_building(&"house", find_free_cell(session.simulation, &"house")), "placed")
	var interface := open_interface(session)
	session.enter_background()
	clock.sleep(3600)
	session.return_from_background()
	assert_true(interface.catch_up_overlay.visible, "progress screen")
	run_catch_up(session)
	assert_false(interface.catch_up_overlay.visible, "done")
	assert_true(interface.summary_dialog.visible, "summary")
	var lines := interface.summary_dialog.get_lines()
	assert_equal(lines[0], "You were away for 1 h.", "time away")
	assert_true(lines.has("• House · level 1"), "work finished: %s" % lines)
	assert_false(interface.summary_dialog.gains.get_ids().is_empty() and interface.summary_dialog.losses.get_ids().is_empty(), "stock changes")


func test_short_absence_is_silent() -> void:
	var session := start_session()
	var interface := open_interface(session)
	session.enter_background()
	clock.sleep(10)
	session.return_from_background()
	run_catch_up(session)
	assert_false(interface.summary_dialog.visible, "no dialog")


func test_events_become_toasts() -> void:
	var session := start_session()
	assert_ok(session.set_profession_count(&"builder", 2), "builders")
	assert_ok(session.place_building(&"house", find_free_cell(session.simulation, &"house")), "placed")
	var interface := open_interface(session)
	var seen: Array[String] = []
	session.event_raised.connect(func(_event: SimulationEvent) -> void: seen.append_array(interface.toasts.messages()))
	pass_time(session, 120_000)
	assert_true(seen.has("House is ready! Level 1."), "completion announced")


func test_corrupted_save_dialog_requires_two_taps() -> void:
	sandbox.write("village.save", "broken")
	var session := new_session()
	var interface := open_interface(session)
	var dialog := interface.problem_dialog
	assert_true(dialog.visible, "shown")
	assert_false(interface.safe_area.visible, "no village behind")
	assert_equal(dialog.get_title(), "The saved village could not be read", "title")
	dialog.new_village_button.pressed.emit()
	assert_true(session.simulation == null, "first tap only asks")
	dialog.new_village_button.pressed.emit()
	assert_equal(session.status, VillageSession.Status.RUNNING, "started")
	assert_false(dialog.visible, "closed")
	assert_true(interface.safe_area.visible, "village")


func test_newer_save_dialog_offers_no_new_village() -> void:
	sandbox.write("village.save", SaveEnvelope.compose({}, 99, 10, 10))
	var interface := open_interface(new_session())
	assert_true(interface.problem_dialog.visible, "shown")
	assert_false(interface.problem_dialog.new_village_button.visible, "no new village")
	interface.problem_dialog.quit_button.pressed.emit()
	assert_equal(quit_requests, 1, "can close")


func test_language_switch_updates_the_screen() -> void:
	var session := start_session()
	var interface := open_interface(session)
	interface.open_panel(Hud.SETTINGS)
	interface.settings_panel.language_buttons["pt_BR"].pressed.emit()
	assert_equal(interface.settings_panel.get_title(), "Ajustes", "panel")
	assert_equal(interface.hud.stats[&"villagers"].entry["title"], "Habitantes", "hud")
	assert_equal(interface.hud.season_chip.entry["title"], "Primavera · Ano 1", "season")
	interface.open_panel(Hud.BUILD)
	assert_equal(interface.build_panel.get_title(), "Moradia", "build")
	interface.settings_panel.language_buttons["en"].pressed.emit()
	assert_equal(interface.build_panel.get_title(), "Housing", "back to English")


func test_command_feedback_in_both_languages() -> void:
	var missing: Dictionary[StringName, int] = {&"wood": 20, &"cloth": 4}
	var result := CommandResult.failure(CommandResult.Code.INSUFFICIENT_RESOURCES, {"missing": missing})
	assert_equal(UiText.describe_result(catalog, result), "Not enough resources.\nMissing: Wood 20, Cloth 4", "english")
	TranslationServer.set_locale("pt_BR")
	assert_equal(UiText.describe_result(catalog, result), "Faltam recursos.\nFaltam: Madeira 20, Tecido 4", "portuguese")
	var required := CommandResult.failure(CommandResult.Code.REQUIREMENT_NOT_MET, {"required": {&"warehouse": 2}})
	assert_equal(UiText.describe_result(catalog, required), "Ainda falta um requisito.\nRequer: Armazém nível 2", "requirement")
	var camp := CommandResult.failure(CommandResult.Code.BLOCKED_TERRAIN, {"reason": "camp"})
	assert_equal(UiText.describe_result(catalog, camp), "O acampamento precisa desse espaço.", "reason")


func test_the_village_stays_touchable_around_the_interface() -> void:
	var session := start_session()
	var interface := open_interface(session)
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	await tree.process_frame
	var screen := interface.root.size
	for point: Vector2 in [screen / 2.0, Vector2(screen.x - 250.0, screen.y / 2.0), Vector2(screen.x / 2.0, screen.y - 40.0 - UiMetrics.TOUCH_TARGET * 2)]:
		assert_equal(_blockers(interface.root, point), PackedStringArray(), "free at %s of %s" % [point, screen])
	interface.open_panel(Hud.BUILD)
	await tree.process_frame
	await tree.process_frame
	assert_equal(_blockers(interface.root, screen / 2.0), PackedStringArray(), "a panel leaves the middle free")
	assert_false(_blockers(interface.root, Vector2(screen.x - 250.0, screen.y / 2.0)).is_empty(), "and covers its side")


func test_a_summary_from_before_the_interface_is_still_shown() -> void:
	start_session()
	clock.sleep(3600)
	var session := start_session()
	run_catch_up(session)
	var interface := open_interface(session)
	assert_true(interface.summary_dialog.visible, "shown")


func test_touch_targets_and_safe_area() -> void:
	var session := start_session()
	var interface := open_interface(session)
	spawn(session.simulation, &"farm")
	for panel: StringName in [Hud.BUILD, Hud.VILLAGERS, Hud.VILLAGE, Hud.SETTINGS]:
		interface.open_panel(panel)
	interface.follow(UiContent.building_route(&"farm"))
	interface.follow(UiContent.building_route(UiContent.WAREHOUSE))
	for node in interface.root.find_children("*", "Button", true, false):
		var button := node as Button
		var smallest := button.get_combined_minimum_size()
		assert_true(minf(smallest.x, smallest.y) >= UiMetrics.TOUCH_TARGET, "%s %s" % [button.text, smallest])
	var insets := SafeAreaContainer.compute_insets(Rect2i(132, 0, 2268, 1017), Vector2i(2400, 1080), Vector2(1600, 720))
	assert_equal(insets, Vector4(88, 0, 0, 42), "notch and home bar")
	interface.safe_area.apply_insets(insets)
	assert_equal(interface.safe_area.get_theme_constant(&"margin_left"), 100, "margin applied")


func _blockers(node: Node, point: Vector2) -> PackedStringArray:
	var names: PackedStringArray = []
	var control := node as Control
	if control != null:
		if not control.visible:
			return names
		if control.mouse_filter != Control.MOUSE_FILTER_IGNORE and control.get_global_rect().has_point(point):
			names.append(control.get_class())
	for child in node.get_children():
		names.append_array(_blockers(child, point))
	return names


func test_houses_offer_no_manual_upgrade() -> void:
	var session := start_session()
	var house := spawn(session.simulation, &"house")
	var interface := open_interface(session)
	interface.open_building(house.id)
	assert_false(interface.building_panel.upgrade_section.visible, "no upgrade button")
	var refused := session.upgrade_building(house.id)
	assert_code(refused, CommandResult.Code.NOT_ALLOWED, "refused")
	assert_equal(interface.toasts.messages(), PackedStringArray(["Houses grow on their own when their needs are met."]), "reason in words")
