class_name PlannerStrategy
extends BalanceStrategy

const WAREHOUSE: StringName = &"warehouse"
const UPGRADE_ORDER: Array[StringName] = [&"warehouse", &"sawmill", &"mine", &"stockyard", &"farm", &"fishing_house", &"lumber_hut", &"textile_workshop", &"campfire", &"builder_workshop", &"orchard", &"bandstand", &"healer_hut"]

var _needs_cloth: bool = false


func get_id() -> String:
	return "planner"


func get_wait_ms() -> int:
	return 2 * MINUTE_MS


func act() -> void:
	actions.gather()
	_plan_construction()
	_staff()


func _plan_construction() -> void:
	for definition_id: StringName in [&"farm", &"lumber_hut", &"fishing_house"]:
		if actions.count(definition_id) == 0:
			actions.place(definition_id)
	if actions.count(&"farm") == 0 or actions.count(&"lumber_hut") == 0:
		return
	var limit := 1 + actions.get_best_level(&"builder_workshop")
	if actions.count_sites() >= limit:
		return
	if actions.count(&"house") == 0:
		actions.place(&"house")
		return
	if actions.count(&"textile_workshop") == 0 and actions.count_full_houses() > 0 and actions.place(&"textile_workshop").is_ok():
		return
	if actions.build_material_chain():
		return
	if actions.count(&"bandstand") == 0 and actions.count_full_houses() > 0:
		if actions.place(&"bandstand").is_ok():
			return
	if actions.count_evolved(2) > 0:
		for definition_id: StringName in [&"orchard", &"healer_hut"]:
			if actions.count(definition_id) == 0 and actions.place(definition_id).is_ok():
				return
	for definition_id: StringName in [&"bandstand", &"healer_hut"]:
		var profession := actions.simulation.catalog.get_building(definition_id).profession_id
		if actions.count(definition_id) > 0 and actions.get_slots(profession) < actions.get_service_workers(definition_id):
			if actions.upgrade(definition_id) or actions.place(definition_id).is_ok():
				return
	if actions.get_slots(actions.FARMER) - _get_orchard_slots() < _count_grain_farmers_wanted():
		actions.place(&"farm")
		return
	if actions.get_slots(actions.FISHER) < _count_fishers_wanted():
		actions.place(&"fishing_house")
		return
	if actions.get_slots(actions.LUMBERJACK) < _count_lumberjacks_wanted():
		actions.place(&"lumber_hut")
		return
	if actions.count(&"textile_workshop") == 0:
		actions.place(&"textile_workshop")
		return
	if actions.count(&"builder_workshop") == 0 and actions.get_population() >= 18:
		actions.place(&"builder_workshop")
		return
	var population := actions.get_population()
	if population + 4 >= actions.get_house_capacity() and population < actions.simulation.catalog.balance.max_population:
		actions.place(&"house")
		return
	_upgrade_something()


func _upgrade_something() -> bool:
	_needs_cloth = false
	var order := UPGRADE_ORDER.duplicate()
	order.sort_custom(func(a: StringName, b: StringName) -> bool: return actions.get_best_level(a) < actions.get_best_level(b))
	for definition_id: StringName in order:
		if actions.count(definition_id) == 0:
			continue
		if actions.upgrade(definition_id):
			return true
		var obstacle := actions.find_upgrade_obstacle(definition_id)
		if obstacle != null and obstacle.details.has("missing") and obstacle.details["missing"].has(&"cloth"):
			_needs_cloth = true
	return false


func _count_food_workers(definition_id: StringName, recipe_id: StringName, food_id: StringName, share: float) -> int:
	var season := actions.simulation.get_season()
	var next := actions.simulation.get_next_season()
	var rate := actions.get_rate_per_worker(definition_id, recipe_id, food_id, season)
	if rate <= 0.0 or share <= 0.0:
		return 0
	var factor := 1.2
	if actions.get_fill(food_id) < 0.6 or next.requires_winter_clothes:
		factor = 1.6
	elif actions.get_fill(food_id) > 0.9:
		factor = 0.8
	return ceili(actions.get_food_demand_per_minute() * share * factor / rate)


func _get_shares() -> Dictionary:
	var winter := actions.simulation.get_season().requires_winter_clothes
	var picks := actions.count(&"orchard") > 0 and not winter
	var fish := 0.6 if winter else 0.35
	var fruit := 0.2 if picks else 0.0
	return {&"grain": 1.0 - fish - fruit, &"fish": fish, &"fruit": fruit}


func _count_grain_farmers_wanted() -> int:
	return clampi(_count_food_workers(&"farm", &"grow_grain", &"grain", _get_shares()[&"grain"]), 2, actions.get_population() / 2)


func _count_fishers_wanted() -> int:
	return clampi(_count_food_workers(&"fishing_house", &"catch_fish", &"fish", _get_shares()[&"fish"]), 2, actions.get_population() / 3)


func _count_pickers_wanted() -> int:
	return mini(_count_food_workers(&"orchard", &"grow_fruit", &"fruit", _get_shares()[&"fruit"]), actions.get_population() / 6)


func _get_orchard_slots() -> int:
	var slots := 0
	for building in actions.find_buildings(&"orchard"):
		slots += actions.simulation.catalog.get_building(&"orchard").get_level(maxi(1, building.level)).worker_slots
	return slots


func _count_lumberjacks_wanted() -> int:
	var simulation := actions.simulation
	var season := simulation.get_season()
	var next := simulation.get_next_season()
	var demand := actions.get_firewood_demand_per_minute(season)
	if next.requires_winter_clothes:
		demand = actions.get_firewood_demand_per_minute(next)
	var split := actions.get_rate_per_worker(&"lumber_hut", &"split_firewood", &"firewood", season)
	var felling := actions.get_rate_per_worker(&"lumber_hut", &"fell_timber", &"wood", season)
	var wanted := ceili(demand * 1.3 / split + demand / 3.0 / felling)
	if actions.get_fill(&"wood") < 0.6:
		wanted += 3
	elif actions.get_fill(&"wood") > 0.9 and actions.get_fill(&"firewood") > 0.9:
		wanted -= 1
	return clampi(wanted, 2, maxi(2, actions.get_population() / 3))


func _count_tailors_wanted() -> int:
	var slots := actions.get_slots(actions.TAILOR, false)
	var unclothed: int = actions.simulation.get_population_summary()["without_winter_clothes"]
	if unclothed > 0 or _needs_cloth or actions.get_fill(&"cloth") < 0.25 or actions.get_fill(&"winter_clothes") < 0.3:
		return slots
	return 0


func _staff() -> void:
	var targets := {actions.BUILDER: mini(actions.get_builder_demand(), 8)}
	var grain_farmers := _count_grain_farmers_wanted()
	if _wants_fiber_farm():
		grain_farmers += actions.simulation.catalog.get_building(&"farm").get_level(maxi(1, actions.get_best_level(&"farm"))).worker_slots
	actions.pause_surplus(&"farm", grain_farmers)
	targets[actions.FARMER] = mini(grain_farmers + _count_pickers_wanted(), actions.get_slots(actions.FARMER, false))
	targets[actions.FISHER] = mini(_count_fishers_wanted(), actions.get_slots(actions.FISHER, false))
	for definition_id: StringName in [&"bandstand", &"healer_hut"]:
		var profession := actions.simulation.catalog.get_building(definition_id).profession_id
		targets[profession] = mini(actions.get_service_workers(definition_id), actions.get_slots(profession, false)) if actions.count(definition_id) > 0 else 0
	targets[actions.LUMBERJACK] = mini(_count_lumberjacks_wanted(), actions.get_slots(actions.LUMBERJACK, false))
	targets[actions.TAILOR] = _count_tailors_wanted()
	actions.add_material_targets(targets)
	var population := actions.get_population()
	var spare := population - _sum(targets)
	var gatherers := actions.simulation.get_worker_slots(actions.find_buildings(&"campfire")[0].id)
	if spare < gatherers:
		targets[actions.BUILDER] = maxi(mini(2, targets[actions.BUILDER]), targets[actions.BUILDER] - (gatherers - spare))
	actions.assign(targets)
	_choose_recipes()


func _sum(targets: Dictionary) -> int:
	var total := 0
	for amount: int in targets.values():
		total += amount
	return total


func _wants_fiber_farm() -> bool:
	var unclothed: int = actions.simulation.get_population_summary()["without_winter_clothes"]
	return (
		actions.count(&"textile_workshop") > 0
		and actions.get_fill(&"fiber") < 0.3
		and actions.count(&"farm") > 1
		and not actions.simulation.get_season().requires_winter_clothes
		and actions.get_fill(&"grain") > 0.3
		and (unclothed > 0 or _needs_cloth)
	)


func _choose_recipes() -> void:
	var farms := actions.find_buildings(&"farm")
	var unclothed: int = actions.simulation.get_population_summary()["without_winter_clothes"]
	var season := actions.simulation.get_season()
	var fiber_farms := 1 if _wants_fiber_farm() else 0
	for index in farms.size():
		if farms[index].level == 0:
			continue
		var recipe: StringName = &"grow_flax" if index < fiber_farms else &""
		if recipe == &"" and season.requires_winter_clothes:
			recipe = &"grow_grain"
		if farms[index].selected_recipe_id != recipe:
			actions.simulation.select_recipe(farms[index].id, recipe)
	var winter_near := season.requires_winter_clothes or actions.simulation.get_next_season().requires_winter_clothes
	var cloth_recipe: StringName = &"weave_cloth" if _needs_cloth and (unclothed == 0 or not winter_near) else &""
	actions.select_recipe(&"textile_workshop", cloth_recipe)
