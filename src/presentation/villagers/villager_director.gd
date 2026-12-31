class_name VillagerDirector
extends Node

const DEFAULT_APPEARANCE := "res://src/presentation/villagers/villager_appearance.tres"

@export var appearance: VillagerAppearance
@export var settings: VillagerSettings

var navigation: VillageNavigation

var _simulation: VillageSimulation
var _map: VillageMap
var _rng := RandomNumberGenerator.new()
var _world: VillagerWorld
var _places: VillagerPlaces
var _visits: VillagerVisits
var _paths: VillagerPaths
var _brain := VillagerBrain.new()
var _actors: Dictionary[int, VillagerActor] = {}
var _decisions: Array[VillagerActor] = []
var _routes: Array[VillagerActor] = []
var _layout := 0
var _elapsed_ms := 0
var _pass := 0
var _culling_wait := 0.0


func setup(simulation: VillageSimulation, map: VillageMap, random_seed: int = 0) -> void:
	teardown()
	if appearance == null:
		appearance = load(DEFAULT_APPEARANCE) as VillagerAppearance
	if settings == null:
		settings = VillagerSettings.new()
	_simulation = simulation
	_map = map
	if random_seed != 0:
		_rng.seed = random_seed
	else:
		_rng.randomize()
	var catalog := simulation.catalog
	navigation = VillageNavigation.new(catalog.map, catalog)
	_world = VillagerWorld.new(catalog)
	_places = VillagerPlaces.new(navigation, catalog.map.size, _rng)
	_places.set_arrival_cells(catalog.map.beach_cells)
	_paths = VillagerPaths.new(navigation, settings.path_cache_limit)
	_brain.world = _world
	_brain.places = _places
	_visits = VillagerVisits.new(_world, _places, _rng)
	_brain.visits = _visits
	_brain.settings = settings
	_brain.appearance = appearance
	_brain.rng = _rng
	_brain.actors = _actors
	_simulation.event_raised.connect(_on_simulation_event)
	_layout = _world.refresh(simulation.state, simulation.get_season())
	navigation.sync(simulation.state)
	_elapsed_ms = simulation.state.elapsed_ms
	_place_everyone()
	set_process(true)


func teardown() -> void:
	if _simulation != null and _simulation.event_raised.is_connected(_on_simulation_event):
		_simulation.event_raised.disconnect(_on_simulation_event)
	if is_instance_valid(_map):
		for id in _actors:
			_map.remove_villager(id)
	_actors.clear()
	_decisions.clear()
	_routes.clear()
	_simulation = null
	set_process(false)


func place_everyone_again() -> void:
	if _simulation == null:
		return
	_refresh_world()
	_place_everyone()


func get_actor(villager_id: int) -> VillagerActor:
	return _actors.get(villager_id)


func get_actor_count() -> int:
	return _actors.size()


func greet(villager_id: int) -> void:
	var actor := get_actor(villager_id)
	if actor == null or actor.is_producing or actor.visit != null or actor.motor.is_moving():
		return
	_start_task(actor, _brain.wave(actor))


func pose_interval_for(zoom: float) -> float:
	return settings.far_pose_interval if zoom < settings.far_zoom else VillagerVisual.POSE_INTERVAL


func _ready() -> void:
	set_process(_simulation != null)


func _exit_tree() -> void:
	teardown()


func _process(delta: float) -> void:
	update(delta)


func update(delta: float) -> void:
	if _simulation == null:
		return
	_refresh_world()
	var jumped := _simulation.state.elapsed_ms - _elapsed_ms > settings.time_jump_ms
	_elapsed_ms = _simulation.state.elapsed_ms
	if jumped:
		_place_everyone()
		return
	_reconcile(false)
	for id in _actors:
		_advance_actor(_actors[id], delta)
	_run_decisions()
	_run_routes()
	_culling_wait -= delta
	if _culling_wait <= 0.0:
		_culling_wait = settings.culling_interval
		_pause_hidden_animation()


func _refresh_world() -> void:
	var layout := _world.refresh(_simulation.state, _simulation.get_season())
	if layout == _layout:
		return
	_layout = layout
	navigation.sync(_simulation.state)
	_paths.clear()
	for id in _actors:
		_adapt_to_layout(_actors[id])


func _adapt_to_layout(actor: VillagerActor) -> void:
	if actor.visit != null:
		if _world.building(actor.visit.building_id) == null:
			_relocate(actor)
		return
	if not navigation.is_walkable(actor.motor.cell()):
		_relocate(actor)
		return
	if actor.task == null:
		return
	if not _places.is_usable(actor.task.goal):
		_drop_task(actor)
	elif actor.motor.is_moving() and not actor.motor.route_is_open(navigation):
		actor.motor.stop()
		_request_route(actor)


func _reconcile(place_directly: bool) -> void:
	_pass += 1
	var villagers := _simulation.state.villagers
	for villager in villagers:
		var actor: VillagerActor = _actors.get(villager.id)
		if actor == null:
			actor = _create_actor(villager)
			_read_villager(actor, villager)
			if place_directly:
				_place(actor)
			else:
				_walk_in(actor)
		else:
			_read_villager(actor, villager)
		actor.seen = _pass
	if _actors.size() == villagers.size():
		return
	for id: int in _actors.keys():
		if _actors[id].seen != _pass:
			_remove_actor(id)


func _create_actor(villager: VillagerState) -> VillagerActor:
	var actor := VillagerActor.new(villager.id)
	actor.look_like(villager, appearance, settings.villager_scale)
	actor.mood_time = _rng.randf() * settings.mood_period_seconds
	actor.visual.set_phase(_rng.randf() * settings.mood_period_seconds)
	_actors[villager.id] = actor
	_map.add_villager(villager.id, actor)
	return actor


func _remove_actor(id: int) -> void:
	var actor := _actors[id]
	_actors.erase(id)
	_places.release(id)
	_decisions.erase(actor)
	_routes.erase(actor)
	_map.remove_villager(id)


func _read_villager(actor: VillagerActor, villager: VillagerState) -> void:
	var producing := _world.is_producing(villager)
	var profession := _world.catalog.get_profession(villager.profession_id)
	var workplace := _world.building(villager.workplace_id)
	var headwear := workplace != null and workplace.level >= settings.headwear_level
	actor.dress(villager, appearance, profession.outfit_id if profession != null else &"", _world.needs_winter_layer(villager), headwear)
	var changed_post := actor.profession_id != villager.profession_id or actor.workplace_id != villager.workplace_id
	var changed := changed_post or actor.is_producing != producing
	actor.profession_id = villager.profession_id
	actor.workplace_id = villager.workplace_id
	actor.is_producing = producing
	if actor.task == null:
		return
	if changed_post:
		actor.pending_cargo = &""
		actor.load_to_hut = false
		_drop_task(actor)
	elif changed and actor.task.kind != VillagerTask.Kind.HAUL:
		_drop_task(actor)
	elif actor.task.kind == VillagerTask.Kind.WORK and actor.task.tree_id != VillagerWorld.NONE:
		if _world.building(actor.workplace_id).target_tree_id != actor.task.tree_id:
			_drop_task(actor)


func _place_everyone() -> void:
	_places.clear()
	_decisions.clear()
	_routes.clear()
	for id in _actors:
		var actor := _actors[id]
		actor.task = null
		actor.is_queued = false
		actor.is_waiting_for_route = false
		actor.is_arriving = false
		actor.pending_cargo = &""
	for id in _actors:
		var villager := _simulation.state.find_villager(id)
		if villager != null:
			_read_villager(_actors[id], villager)
			_place(_actors[id])
	_reconcile(true)


func _place(actor: VillagerActor) -> void:
	var villager := _simulation.state.find_villager(actor.villager_id)
	actor.step_outside()
	actor.motor.place(_places.random_near(_world.village_centre(), settings.stroll_radius, actor.villager_id))
	var task := _brain.decide(actor, villager)
	if task.kind == VillagerTask.Kind.CHAT:
		_places.release(actor.villager_id)
		task = VillagerTask.create(VillagerTask.Kind.STAND, actor.motor.cell(), settings.retry_seconds)
		_places.claim(actor.villager_id, task.goal)
	actor.place_for(task)
	actor.sync_screen_position()
	actor.task = task
	_perform(actor)
	actor.time_left = _rng.randf_range(0.0, task.duration)


func _walk_in(actor: VillagerActor) -> void:
	actor.motor.place(_places.arrival_cell(actor.villager_id))
	actor.sync_screen_position()
	actor.is_arriving = true
	actor.fade_in(settings.fade_seconds)
	actor.show_standing()
	_queue_decision(actor)


func _advance_actor(actor: VillagerActor, delta: float) -> void:
	actor.advance_fade(delta)
	actor.mood_time += delta
	var task := actor.task
	if task == null:
		_queue_decision(actor)
	elif actor.is_performing:
		_advance_performance(actor, delta)
	elif not actor.is_waiting_for_route:
		_advance_travel(actor, delta)
	_update_mood(actor)


func _advance_travel(actor: VillagerActor, delta: float) -> void:
	var before := actor.motor.position
	var step := actor.motor.advance(settings.walk_speed * delta, navigation)
	if step == VillagerMotor.Step.BLOCKED:
		_replan(actor)
		return
	if step != VillagerMotor.Step.IDLE:
		actor.sync_screen_position()
		actor.face(actor.motor.heading)
		actor.show_walking()
	if step == VillagerMotor.Step.ARRIVED or (step == VillagerMotor.Step.IDLE and actor.motor.cell() == actor.task.goal):
		_finish_route(actor)
		return
	if actor.motor.position.distance_to(before) < settings.walk_speed * delta * 0.25:
		actor.stall_time += delta
	else:
		actor.stall_time = 0.0
	if actor.stall_time >= settings.stall_seconds:
		_replan(actor)


func _finish_route(actor: VillagerActor) -> void:
	if actor.is_leaving:
		actor.step_outside()
		_request_route(actor)
	elif actor.task.visit != null and actor.visit != actor.task.visit:
		actor.visit = actor.task.visit
		actor.motor.follow_points(actor.visit.way_in())
	else:
		_perform(actor)


func _replan(actor: VillagerActor) -> void:
	actor.stall_time = 0.0
	actor.replans += 1
	actor.motor.stop()
	actor.show_standing()
	if actor.replans > settings.replans_before_relocation:
		_relocate(actor)
	else:
		_request_route(actor)


func _relocate(actor: VillagerActor) -> void:
	_places.release(actor.villager_id)
	actor.step_outside()
	var cell := _places.nearest_free(actor.motor.cell(), actor.villager_id)
	actor.motor.place(cell)
	actor.sync_screen_position()
	actor.fade_in(settings.fade_seconds)
	actor.relocations += 1
	_drop_task(actor)


func _perform(actor: VillagerActor) -> void:
	var task := actor.task
	actor.motor.stop()
	actor.is_performing = true
	actor.time_left = task.duration
	actor.stall_time = 0.0
	actor.replans = 0
	actor.is_arriving = false
	if task.has_focus:
		actor.face(task.focus - actor.motor.position)
	if task.animation == &"sleep" and actor.visit != null:
		actor.lie_down(settings.blanket_colors)
		return
	var animation: StringName = &"idle" if task.kind == VillagerTask.Kind.CHAT else task.animation
	actor.show_standing(animation, task.tool_id)


func _advance_performance(actor: VillagerActor, delta: float) -> void:
	var task := actor.task
	if task.kind == VillagerTask.Kind.CHAT and not _advance_chat(actor, delta):
		return
	actor.time_left -= delta
	if actor.time_left > 0.0:
		return
	if task.kind == VillagerTask.Kind.WORK and task.tree_id != VillagerWorld.NONE:
		actor.pending_cargo = &"wood"
		actor.load_to_hut = true
	_drop_task(actor)


func _advance_chat(actor: VillagerActor, delta: float) -> bool:
	var partner: VillagerActor = _actors.get(actor.task.partner_id)
	var is_coming := (
		partner != null
		and partner.task != null
		and partner.task.kind == VillagerTask.Kind.CHAT
		and partner.task.partner_id == actor.villager_id
	)
	if not is_coming:
		_drop_task(actor)
		return false
	if partner.is_performing:
		actor.show_standing(&"chat")
		return true
	actor.show_standing()
	actor.time_left -= delta / maxf(settings.chat_wait_seconds, 1.0) * actor.task.duration
	if actor.time_left <= 0.0:
		_drop_task(actor)
	return false


func _update_mood(actor: VillagerActor) -> void:
	actor.visual.set_expression(_mood_of(actor))


func _mood_of(actor: VillagerActor) -> StringName:
	var reacting := fmod(actor.mood_time, settings.mood_period_seconds) < settings.mood_reaction_seconds
	var state := _simulation.state
	var animation := actor.visual.animation
	var is_exposed := _world.is_freezing() and not actor.visual.is_winter_layer_shown()
	if reacting and (is_exposed or state.cold_permille >= settings.cold_reaction_permille):
		return &"cold"
	if reacting and state.hunger_permille >= settings.sad_hunger_permille:
		return &"sad"
	if reacting and state.hunger_permille >= settings.hunger_reaction_permille:
		return &"hungry"
	if animation == &"wave" and actor.task != null and actor.task.duration - actor.time_left < settings.surprise_seconds:
		return &"surprised"
	if animation == &"chat" or animation == &"wave" or animation == &"warm":
		return &"happy"
	if animation == &"sleep":
		return &"sleeping"
	if animation == &"sit":
		return &"happy" if reacting else &"sleeping"
	if reacting and animation == &"work":
		return &"effort"
	if reacting and animation == &"carry":
		return &"tired"
	return &"neutral"


func _start_task(actor: VillagerActor, task: VillagerTask) -> void:
	actor.task = task
	actor.is_performing = false
	actor.stall_time = 0.0
	actor.replans = 0
	_places.claim_task(actor.villager_id, task)
	_request_route(actor)


func _drop_task(actor: VillagerActor) -> void:
	actor.task = null
	actor.is_performing = false
	actor.is_waiting_for_route = false
	actor.is_leaving = false
	actor.motor.stop()
	actor.show_standing()
	_queue_decision(actor)


func _queue_decision(actor: VillagerActor) -> void:
	if not actor.is_queued:
		actor.is_queued = true
		_decisions.append(actor)


func _request_route(actor: VillagerActor) -> void:
	actor.is_waiting_for_route = true
	if not _routes.has(actor):
		_routes.append(actor)


func _run_decisions() -> void:
	var budget := settings.decisions_per_frame
	while budget > 0 and not _decisions.is_empty():
		var actor: VillagerActor = _decisions.pop_front()
		actor.is_queued = false
		if actor.task != null:
			continue
		var villager := _simulation.state.find_villager(actor.villager_id)
		if villager == null:
			continue
		var task := _brain.decide(actor, villager)
		if task.companion != null:
			var partner: VillagerActor = _actors[task.partner_id]
			partner.motor.stop()
			partner.show_standing()
			_start_task(partner, task.companion)
		_start_task(actor, task)
		budget -= 1


func _run_routes() -> void:
	var budget := settings.paths_per_frame
	while budget > 0 and not _routes.is_empty():
		var actor: VillagerActor = _routes.pop_front()
		if actor.task == null or not actor.is_waiting_for_route:
			continue
		actor.is_waiting_for_route = false
		if actor.visit != null:
			_route_from_inside(actor)
			continue
		budget -= 1
		var path := _paths.find(actor.motor.cell(), actor.task.goal)
		if path.is_empty():
			_relocate(actor)
			continue
		actor.motor.follow(path, navigation, settings.corner_radius, settings.path_clearance)


func _route_from_inside(actor: VillagerActor) -> void:
	var next := actor.task.visit
	if next != null and next.building_id == actor.visit.building_id:
		actor.motor.follow_points(actor.visit.way_across(next))
		actor.visit = next
		return
	var cell := _visits.find_outside(_world.building(actor.visit.building_id), actor.visit.entrance)
	if cell == VillagerPlaces.NOWHERE:
		_relocate(actor)
		return
	actor.motor.follow_points(actor.visit.way_out(actor.motor.position, cell))
	actor.is_leaving = true


func _pause_hidden_animation() -> void:
	if not _map.is_inside_tree():
		return
	var viewport := _map.get_viewport()
	var to_local := (viewport.get_canvas_transform() * _map.get_global_transform()).affine_inverse()
	var view := (to_local * viewport.get_visible_rect()).grow(settings.culling_margin)
	var interval := pose_interval_for(viewport.get_canvas_transform().get_scale().x)
	for id in _actors:
		var actor := _actors[id]
		actor.visual.set_process(view.has_point(actor.position))
		actor.visual.pose_interval = interval


func _on_simulation_event(event: SimulationEvent) -> void:
	if event.kind != SimulationEvent.Kind.RESOURCE_PRODUCED or event.at_ms - _elapsed_ms > settings.time_jump_ms:
		return
	var cargo: StringName = &""
	var resources: Dictionary = event.details.get("resources", {})
	for resource_id: StringName in resources:
		if resources[resource_id] > 0:
			cargo = resource_id
			break
	if cargo == &"":
		return
	var building_id: int = event.details.get("building_id", VillagerWorld.NONE)
	var haulers := settings.haulers_per_delivery
	for id in _actors:
		var actor := _actors[id]
		if haulers == 0:
			return
		if actor.workplace_id != building_id or actor.pending_cargo != &"":
			continue
		if actor.task == null or actor.task.kind != VillagerTask.Kind.WORK:
			continue
		actor.pending_cargo = cargo
		actor.load_to_hut = false
		haulers -= 1
		_drop_task(actor)
