class_name PlannerStrategy
extends BalanceStrategy

const WAREHOUSE: StringName = &"warehouse"
const UPGRADE_ORDER: Array[StringName] = [&"warehouse", &"farm", &"lumber_hut", &"textile_workshop", &"campfire", &"builder_workshop", &"house"]

var _needs_cloth: bool = false


func get_id() -> String:
	return "planner"


func get_wait_ms() -> int:
	return 2 * MINUTE_MS


func act() -> void:
	_plan_construction()
	_staff()


func _plan_construction() -> void:
	for definition_id: StringName in [&"farm", &"lumber_hut"]:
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
	if actions.get_slots(actions.FARMER) < _count_farmers_wanted():
		actions.place(&"farm")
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
	if _upgrade_something():
		return
	var population := actions.get_population()
	if population + 2 >= actions.get_shelter() and population < actions.simulation.catalog.balance.max_population:
		if not _upgrade_house():
			actions.place(&"house")


func _upgrade_house() -> bool:
	return actions.count(&"house") >= 6 and actions.upgrade(&"house")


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


func _count_farmers_wanted() -> int:
	var simulation := actions.simulation
	var season := simulation.get_season()
	var next := simulation.get_next_season()
	var level := actions.get_best_level(&"farm")
	var demand := actions.get_food_demand_per_minute()
	var reference := season
	if season.requires_winter_clothes:
		reference = next
	var rate := actions.get_rate_per_worker(&"grow_grain", &"food", reference, level)
	var factor := 1.15
	if actions.get_fill(&"food") < 0.6 or next.requires_winter_clothes:
		factor = 1.6
	elif actions.get_fill(&"food") > 0.9:
		factor = 0.9
	if season.requires_winter_clothes:
		factor = 1.6
	var wanted := ceili(demand * factor / maxf(0.1, rate))
	if season.requires_winter_clothes and actions.get_fill(&"food") < 0.5:
		wanted = ceili(wanted * 1.3)
	return clampi(wanted, 2, actions.get_population() * 3 / 5)


func _count_lumberjacks_wanted() -> int:
	var simulation := actions.simulation
	var season := simulation.get_season()
	var next := simulation.get_next_season()
	var level := actions.get_best_level(&"lumber_hut")
	var demand := actions.get_firewood_demand_per_minute(season)
	if next.requires_winter_clothes:
		demand = actions.get_firewood_demand_per_minute(next)
	var split := actions.get_rate_per_worker(&"split_firewood", &"firewood", season, level)
	var felling := actions.get_rate_per_worker(&"fell_timber", &"wood", season, level)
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
	targets[actions.FARMER] = mini(_count_farmers_wanted(), actions.get_slots(actions.FARMER, false))
	targets[actions.LUMBERJACK] = mini(_count_lumberjacks_wanted(), actions.get_slots(actions.LUMBERJACK, false))
	targets[actions.TAILOR] = _count_tailors_wanted()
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


func _choose_recipes() -> void:
	var farms := actions.find_buildings(&"farm")
	var unclothed: int = actions.simulation.get_population_summary()["without_winter_clothes"]
	var fiber_short := actions.count(&"textile_workshop") > 0 and actions.get_fill(&"fiber") < 0.3
	var season := actions.simulation.get_season()
	var fiber_farms := 0
	if fiber_short and not season.requires_winter_clothes and actions.get_fill(&"food") > 0.3 and (unclothed > 0 or _needs_cloth):
		fiber_farms = 1
	for index in farms.size():
		if farms[index].level == 0:
			continue
		var recipe: StringName = &"grow_flax" if index < fiber_farms and farms.size() > 1 else &""
		if recipe == &"" and season.requires_winter_clothes:
			recipe = &"grow_grain"
		if farms[index].selected_recipe_id != recipe:
			actions.simulation.select_recipe(farms[index].id, recipe)
	var winter_near := season.requires_winter_clothes or actions.simulation.get_next_season().requires_winter_clothes
	var cloth_recipe: StringName = &"weave_cloth" if _needs_cloth and (unclothed == 0 or not winter_near) else &""
	actions.select_recipe(&"textile_workshop", cloth_recipe)
