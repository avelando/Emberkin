class_name VillagerBrain
extends RefCounted

const FARMER := &"farmer"
const LUMBERJACK := &"lumberjack"
const CAMP_SPREAD := 1
const CHAT_SPREAD := 3

var world: VillagerWorld
var places: VillagerPlaces
var visits: VillagerVisits
var settings: VillagerSettings
var appearance: VillagerAppearance
var rng: RandomNumberGenerator
var actors: Dictionary[int, VillagerActor]


func decide(actor: VillagerActor, villager: VillagerState) -> VillagerTask:
	var task: VillagerTask = null
	if actor.pending_cargo != &"":
		task = _haul(actor)
	if task == null and actor.is_producing:
		task = _work(actor, villager)
		if task == null:
			task = _stand(actor, settings.retry_seconds)
	if task == null and actor.is_arriving:
		task = _arrive(actor)
	if task == null:
		task = _leisure(actor, villager)
	places.claim_task(actor.villager_id, task)
	return task


func wave(actor: VillagerActor) -> VillagerTask:
	return VillagerTask.create(VillagerTask.Kind.STAND, actor.motor.cell(), settings.wave_seconds, &"wave").look_at(actor.motor.position + Vector2.ONE)


func _pick(range_seconds: Vector2) -> float:
	return rng.randf_range(range_seconds.x, range_seconds.y)


func _stand(actor: VillagerActor, seconds: float) -> VillagerTask:
	return VillagerTask.create(VillagerTask.Kind.STAND, places.nearest_free(actor.motor.cell(), actor.villager_id), seconds)


func _haul(actor: VillagerActor) -> VillagerTask:
	var cargo := actor.pending_cargo
	actor.pending_cargo = &""
	var target := world.building(actor.workplace_id) if actor.load_to_hut else world.storage_of(cargo)
	actor.load_to_hut = false
	if target == null:
		return null
	var visit := visits.pick_delivery(target, actor.villager_id)
	if visit != null:
		var delivery := VillagerTask.create(VillagerTask.Kind.HAUL, visit.outside, settings.deposit_seconds)
		delivery.cargo = world.load_of(cargo)
		return delivery.look_at(world.centre_of(target)).inside(visit)
	var cell := places.pick_beside(world.rect_of(target), actor.villager_id, actor.motor.cell(), 1, 2, 2)
	if cell == VillagerPlaces.NOWHERE:
		return null
	var task := VillagerTask.create(VillagerTask.Kind.HAUL, cell, settings.deposit_seconds).look_at(world.centre_of(target))
	task.cargo = world.load_of(cargo)
	return task


func _work(actor: VillagerActor, villager: VillagerState) -> VillagerTask:
	var post := world.building(villager.workplace_id)
	var profession := world.catalog.get_profession(villager.profession_id)
	var tool_id: StringName = appearance.tool_art_of(profession.tool_id) if profession != null else &""
	var rect := world.rect_of(post)
	var focus := world.centre_of(post)
	var cell := VillagerPlaces.NOWHERE
	var seconds := settings.work_seconds
	var tree_id := VillagerWorld.NONE
	var tree := world.tree(post.target_tree_id)
	var visit := _find_station(actor, villager, post)
	if visit != null:
		var chore := VillagerTask.create(VillagerTask.Kind.WORK, visit.outside, _pick(seconds), &"work")
		chore.tool_id = tool_id
		return chore.look_at(visit.point + _towards_viewer()).inside(visit)
	if villager.profession_id == LUMBERJACK and tree != null:
		tree_id = tree.id
		focus = VillagerMotor.cell_point(tree.cell)
		cell = places.pick_beside(Rect2i(tree.cell, Vector2i.ONE), actor.villager_id, actor.motor.cell(), 1, 2, 1)
		seconds = settings.chop_seconds
	elif villager.profession_id == FARMER:
		cell = places.pick_beside(rect, actor.villager_id, _random_corner(rect), 1, 2, 2)
		seconds = settings.roaming_work_seconds
	elif post.id == world.campfire_id and not world.is_builder(villager):
		cell = places.pick_beside(rect, actor.villager_id, _random_corner(rect.grow(3)), 3, 5, 12)
		focus = VillagerMotor.cell_point(cell) + Vector2(1.0, 0.0)
		seconds = settings.roaming_work_seconds
	else:
		cell = places.pick_beside(rect, actor.villager_id, actor.motor.cell(), 1, 2, 2)
	if cell == VillagerPlaces.NOWHERE:
		return null
	var task := VillagerTask.create(VillagerTask.Kind.WORK, cell, _pick(seconds), &"work").look_at(focus)
	task.tool_id = tool_id
	task.tree_id = tree_id
	return task


func _find_station(actor: VillagerActor, villager: VillagerState, post: BuildingState) -> VillagerVisit:
	var works_outdoors := villager.profession_id == LUMBERJACK and world.tree(post.target_tree_id) != null
	if works_outdoors or post.id == world.campfire_id or world.is_builder(villager):
		return null
	return visits.pick_work(post, actor.villager_id)


func _towards_viewer() -> Vector2:
	return Vector2.RIGHT if rng.randf() < 0.5 else Vector2.DOWN


func _random_corner(rect: Rect2i) -> Vector2i:
	return Vector2i(rng.randi_range(rect.position.x - 1, rect.end.x), rng.randi_range(rect.position.y - 1, rect.end.y))


func _arrive(actor: VillagerActor) -> VillagerTask:
	return _at_fire(actor, VillagerTask.Kind.ARRIVE, &"wave", settings.wave_seconds)


func _leisure(actor: VillagerActor, villager: VillagerState) -> VillagerTask:
	var cold := world.is_freezing() or world.state.cold_permille >= settings.cold_reaction_permille
	var fire_weight := settings.fire_weight + (settings.cold_fire_bonus if cold else 0.0)
	var previous := actor.task.kind if actor.task != null else VillagerTask.Kind.STAND
	var roll := rng.randf() * (settings.stroll_weight + settings.chat_weight + fire_weight + settings.rest_weight)
	var task: VillagerTask = null
	if roll < settings.stroll_weight:
		if previous == VillagerTask.Kind.STROLL:
			return _stand(actor, _pick(settings.stroll_pause_seconds))
		task = _stroll(actor)
	elif roll < settings.stroll_weight + settings.chat_weight:
		task = _chat(actor)
	elif roll < settings.stroll_weight + settings.chat_weight + fire_weight:
		var animation: StringName = &"warm" if cold else &"sit"
		var kind := VillagerTask.Kind.WARM if cold else VillagerTask.Kind.SIT
		task = _at_fire(actor, kind, animation, _pick(settings.leisure_seconds))
	else:
		task = _rest(actor, villager)
	return task if task != null else _stroll(actor)


func _stroll(actor: VillagerActor) -> VillagerTask:
	var around_village := rng.randf() < settings.village_stroll_chance
	var centre := world.village_centre() if around_village else actor.motor.cell()
	var cell := places.random_near(centre, settings.stroll_radius, actor.villager_id)
	return VillagerTask.create(VillagerTask.Kind.STROLL, cell, _pick(settings.stroll_pause_seconds))


func _at_fire(actor: VillagerActor, kind: VillagerTask.Kind, animation: StringName, seconds: float) -> VillagerTask:
	var fire := world.building(world.campfire_id)
	if fire == null or places.count_claims(world.rect_of(fire).grow(settings.fire_reach)) >= settings.fire_capacity:
		return null
	var cell := places.pick_beside(world.rect_of(fire), actor.villager_id, _random_corner(world.rect_of(fire)), 1, settings.fire_reach, 8)
	if cell == VillagerPlaces.NOWHERE:
		return null
	return VillagerTask.create(kind, cell, seconds, animation).look_at(world.centre_of(fire))


func _rest(actor: VillagerActor, villager: VillagerState) -> VillagerTask:
	var home := world.building(villager.home_id)
	var bed := visits.pick_bed(home, actor.villager_id)
	if bed != null:
		return VillagerTask.create(VillagerTask.Kind.REST, bed.outside, _pick(settings.sleep_seconds), &"sleep").inside(bed)
	var cell := VillagerPlaces.NOWHERE
	if home != null:
		cell = places.pick_beside(world.rect_of(home), actor.villager_id, actor.motor.cell(), 1, 2, 2)
	elif not world.catalog.map.camp_cells.is_empty():
		var camp := world.catalog.map.camp_cells
		cell = places.random_near(camp[actor.villager_id % camp.size()], CAMP_SPREAD, actor.villager_id)
	if cell == VillagerPlaces.NOWHERE:
		return null
	var focus := VillagerMotor.cell_point(cell) + Vector2(rng.randf(), 1.0 - rng.randf())
	return VillagerTask.create(VillagerTask.Kind.REST, cell, _pick(settings.rest_seconds), &"sit").look_at(focus)


func _chat(actor: VillagerActor) -> VillagerTask:
	var partner: VillagerActor = null
	var closest := settings.chat_partner_radius * settings.chat_partner_radius + 1
	for id in actors:
		var other := actors[id]
		if other == actor or other.is_producing or other.is_arriving or other.task == null:
			continue
		if other.task.kind != VillagerTask.Kind.STAND and other.task.kind != VillagerTask.Kind.STROLL:
			continue
		var distance := (other.motor.cell() - actor.motor.cell()).length_squared()
		if distance < closest:
			partner = other
			closest = distance
	if partner == null:
		return null
	var meeting := places.random_near((partner.motor.cell() + actor.motor.cell()) / 2, CHAT_SPREAD, partner.villager_id)
	var beside := _neighbour_of(meeting, actor.villager_id)
	if beside == VillagerPlaces.NOWHERE:
		return null
	var seconds := _pick(settings.chat_seconds)
	var task := VillagerTask.create(VillagerTask.Kind.CHAT, beside, seconds, &"chat").look_at(VillagerMotor.cell_point(meeting))
	task.partner_id = partner.villager_id
	task.companion = VillagerTask.create(VillagerTask.Kind.CHAT, meeting, seconds, &"chat").look_at(VillagerMotor.cell_point(beside))
	task.companion.partner_id = actor.villager_id
	return task


func _neighbour_of(cell: Vector2i, villager_id: int) -> Vector2i:
	for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		if places.is_free(cell + side, villager_id):
			return cell + side
	return VillagerPlaces.NOWHERE
