class_name VillagerVisual
extends Node2D

enum Facing { FRONT, BACK }

const PARTS_ROOT: String = "res://assets/characters/"
const DATA: VillagerAppearance = preload("res://src/presentation/villagers/villager_appearance.tres")
const CANVAS_WIDTH_UNITS: float = 384.0
const TOOL_SCALE: float = 1.0 / 2.64
const UNIT: float = 0.25
const CANVAS_ORIGIN: Vector2 = Vector2(-48.0, -120.0)
const TOOL_ORIGIN: Vector2 = Vector2(-24.0, -42.0)
const NECK: Vector2 = Vector2(0.0, -41.0)
const ARM_NEAR: Vector2 = Vector2(-10.75, -35.25)
const ARM_FAR: Vector2 = Vector2(10.75, -35.5)
const LEG_NEAR: Vector2 = Vector2(-5.5, -18.0)
const LEG_FAR: Vector2 = Vector2(5.0, -18.5)
const HAND_NEAR: Vector2 = Vector2(-17.25, -24.5)
const TOOL_REST_DEGREES: float = -32.0
const WALK_PERIOD: float = VillagerAnimator.WALK_PERIOD
const WORK_PERIOD: float = 0.9
const BLINK_PERIOD: float = 3.2
const BLINK_LENGTH: float = 0.14
const POSE_INTERVAL: float = 1.0 / 30.0
const CARRY_POSITION: Vector2 = Vector2(0.0, -23.0)
const CARRY_POSITION_BACK: Vector2 = Vector2(0.0, -25.0)
const CARRY_SIZE: float = 26.0
const LOAD_CANVAS: Vector2 = Vector2(160.0, 128.0)
const HEAD_CENTRE: Vector2 = Vector2(0.0, -34.0)
const LYING_HEAD: Vector2 = Vector2(0.0, -6.0)
const LYING_DEGREES: float = 52.0
const LOAD_SCALE: float = 1.3
const HAIR_STEP: float = 0.25
const UPRIGHT_EFFECT_SHIFT: Vector2 = Vector2(0.0, 66.0)
const BLANKET_ORIGIN: Vector2 = Vector2(-96.0, -24.0)
const BLANKET_WIDTH: float = 112.0
const BLANKET_COLOR: Color = Color("#8fb8d8")

var animation: StringName = &"idle"
var playing: bool = true
var pose_interval: float = POSE_INTERVAL

var _time: float = 0.0
var _look: VillagerLook = VillagerLook.new()
var _outfit: StringName = &"everyday"
var _expression: StringName = &"neutral"
var _shown_face: StringName = &""
var _shown_blink: bool = false
var _is_hatted: bool = false
var _tool: StringName = &""
var _winter: bool = false
var _profession_headwear: bool = true
var _facing: Facing = Facing.FRONT
var _mirrored: bool = false
var _rig: Node2D
var _joints: Dictionary[StringName, Node2D] = {}
var _sprites: Dictionary[StringName, Sprite2D] = {}
var _shown: Dictionary[StringName, VillagerPartLibrary.Part] = {}
var _tool_joint: Node2D
var _carry_sprite: Sprite2D
var _carried: Texture2D
var _pose_wait: float = 0.0
var _is_arm_raised: bool = false
var _is_lying: bool = false
var _is_holding: bool = false
var _pose := VillagerPose.new()
var _blanket_color: Color = BLANKET_COLOR
var _lying_scale: float = VillagerSettings.DEFAULT_SLEEPING_SCALE
var _variety: int = 0
var _behind: Node2D
var _arm_near_joint: Node2D
var _arm_far_joint: Node2D
var _leg_near_joint: Node2D
var _leg_far_joint: Node2D
var _torso_joint: Node2D
var _neck_joint: Node2D
var _head_joint: Node2D
var _carry_joint: Node2D
var _arm_near_pivot: Vector2
var _arm_far_pivot: Vector2
var _leg_near_pivot: Vector2
var _leg_far_pivot: Vector2
var _torso_pivot: Vector2
var _leg_length: float = 1.0
var _is_seated: bool = false
var _hair_offset: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_build_rig()


func _ready() -> void:
	_refresh()


func _process(delta: float) -> void:
	if not playing:
		return
	_time += delta
	_pose_wait -= delta
	if _pose_wait <= 0.0:
		_pose_wait = maxf(_pose_wait + pose_interval, 0.0)
		_apply_pose()


func set_appearance(skin: Color, hair_style: StringName, hair_color: Color) -> void:
	var look := _look.duplicate_look()
	look.skin = skin
	look.hair_style = hair_style
	look.hair_color = hair_color
	set_look(look)


func set_look(look: VillagerLook) -> void:
	if look.matches(_look):
		return
	_look = look.duplicate_look()
	_variety = posmod(hash([look.skin, look.hair_style, look.hair_color, look.eyes, look.mouth]), 1000)
	_refresh()


func set_outfit(id: StringName) -> void:
	if id == _outfit:
		return
	_outfit = id
	_refresh()


func set_profession_headwear(enabled: bool) -> void:
	if enabled == _profession_headwear:
		return
	_profession_headwear = enabled
	_refresh()


func set_winter_layer(enabled: bool) -> void:
	if enabled == _winter:
		return
	_winter = enabled
	_refresh()


func set_facing(facing: Facing, mirrored: bool = false) -> void:
	if facing == _facing and mirrored == _mirrored:
		return
	_facing = facing
	_mirrored = mirrored
	_refresh()


func set_tool(id: StringName) -> void:
	if id == _tool:
		return
	_tool = id
	_refresh()


func set_expression(id: StringName) -> void:
	if id == _expression:
		return
	_expression = id
	_apply_pose()


func set_carried(texture: Texture2D) -> void:
	if texture == _carried:
		return
	_carried = texture
	_carry_sprite.texture = texture
	_carry_sprite.region_enabled = false
	_carry_sprite.material = null
	if texture != null:
		_carry_sprite.centered = true
		_carry_sprite.offset = Vector2.ZERO
		_carry_sprite.position = Vector2.ZERO
		_carry_sprite.scale = Vector2.ONE * (CARRY_SIZE / maxf(texture.get_width(), 1.0))
	_apply_pose()


func set_load(id: StringName) -> void:
	if id == &"":
		set_carried(null)
		return
	var part := VillagerPartLibrary.fetch(PARTS_ROOT + "loads/%s.svg" % id)
	_carried = part.view
	_show_part(_carry_sprite, part, VillagerPartLibrary.Mode.COLOR)
	_carry_sprite.centered = false
	_carry_sprite.offset = part.offset
	_carry_sprite.position = LOAD_CANVAS * UNIT * LOAD_SCALE * -0.5
	_carry_sprite.scale = Vector2.ONE * (LOAD_CANVAS.x * UNIT * LOAD_SCALE / maxf(part.full_size.x, 1.0))
	_apply_pose()


func lie_down(feet: Vector2, blanket_color: Color = BLANKET_COLOR, lying_scale: float = VillagerSettings.DEFAULT_SLEEPING_SCALE) -> void:
	_blanket_color = blanket_color
	_lying_scale = lying_scale
	set_facing(Facing.FRONT, feet.x > feet.y)
	play(&"sleep")
	_tint_blanket()


func set_phase(time: float) -> void:
	_time = time
	_pose_wait = fposmod(time, POSE_INTERVAL)
	_apply_pose()


func get_tool() -> StringName:
	return _tool


func get_outfit() -> StringName:
	return _outfit


func get_expression() -> StringName:
	return _expression


func get_look() -> VillagerLook:
	return _look.duplicate_look()


func is_hat_shown() -> bool:
	return _is_hatted


func get_part_texture(sprite_name: StringName) -> Texture2D:
	var part: VillagerPartLibrary.Part = _shown.get(sprite_name)
	if part == null:
		return null
	VillagerPartLibrary.flush()
	return part.view


func get_carried() -> Texture2D:
	return _carried


func is_winter_layer_shown() -> bool:
	return _winter


func play(animation_name: StringName) -> void:
	if animation != animation_name:
		animation = animation_name
		_time = 0.0
	playing = true
	_apply_pose()


func pose(animation_name: StringName, time: float) -> void:
	animation = animation_name
	_time = time
	playing = false
	_apply_pose()


func _build_rig() -> void:
	_rig = Node2D.new()
	add_child(_rig)
	_add_joint(&"behind", [&"hair_behind"])
	_add_joint(&"arm_far", [&"arm_far_skin", &"arm_far_outfit", &"arm_far_winter"])
	_add_joint(&"leg_far", [&"leg_far_skin", &"leg_far_outfit"])
	_add_joint(&"leg_near", [&"leg_near_skin", &"leg_near_outfit"])
	_add_joint(&"torso", [&"torso_skin", &"torso_outfit", &"torso_winter"])
	_add_joint(&"arm_near", [&"arm_near_skin", &"arm_near_outfit", &"arm_near_winter"])
	_add_joint(&"neck", [&"neck_accessory", &"scarf"])
	_add_joint(&"head", [
		&"head_skin", &"blush", &"eye_accent", &"eye_iris", &"eye_lines", &"mouth_accent", &"mouth",
		&"hair_front", &"hair_top", &"brows", &"accessory", &"hat", &"effect",
	])
	_tool_joint = Node2D.new()
	_joints[&"arm_near"].add_child(_tool_joint)
	_joints[&"arm_near"].move_child(_tool_joint, 0)
	var tool_sprite := _create_sprite()
	tool_sprite.scale = Vector2.ONE * TOOL_SCALE
	tool_sprite.position = TOOL_ORIGIN
	_tool_joint.add_child(tool_sprite)
	_sprites[&"tool"] = tool_sprite
	var carry_joint := Node2D.new()
	_rig.add_child(carry_joint)
	_rig.move_child(carry_joint, _joints[&"neck"].get_index())
	_joints[&"carry"] = carry_joint
	_carry_sprite = Sprite2D.new()
	carry_joint.add_child(_carry_sprite)
	_add_joint(&"bed", [&"blanket"])
	_joints[&"bed"].visible = false
	_behind = _joints[&"behind"]
	_arm_near_joint = _joints[&"arm_near"]
	_arm_far_joint = _joints[&"arm_far"]
	_leg_near_joint = _joints[&"leg_near"]
	_leg_far_joint = _joints[&"leg_far"]
	_torso_joint = _joints[&"torso"]
	_neck_joint = _joints[&"neck"]
	_head_joint = _joints[&"head"]
	_carry_joint = _joints[&"carry"]


func _add_joint(joint_name: StringName, sprite_names: Array[StringName]) -> void:
	var joint := Node2D.new()
	_rig.add_child(joint)
	_joints[joint_name] = joint
	for sprite_name: StringName in sprite_names:
		var sprite := _create_sprite()
		joint.add_child(sprite)
		_sprites[sprite_name] = sprite


func _create_sprite() -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	return sprite


func _sided(point: Vector2) -> Vector2:
	if _facing == Facing.BACK:
		return Vector2(-point.x, point.y)
	return point


func _pivot(joint_name: StringName) -> Vector2:
	match joint_name:
		&"arm_near":
			return _sided(ARM_NEAR)
		&"arm_far":
			return _sided(ARM_FAR)
		&"leg_near":
			return _sided(LEG_NEAR)
		&"leg_far":
			return _sided(LEG_FAR)
		&"torso":
			return Vector2(0.0, LEG_NEAR.y)
		_:
			return NECK


func _set_part(sprite_name: StringName, path: String, tint: Color = Color.WHITE, mode: VillagerPartLibrary.Mode = VillagerPartLibrary.Mode.COLOR) -> void:
	var sprite := _sprites[sprite_name]
	var part := VillagerPartLibrary.fetch(PARTS_ROOT + path + ".svg") if not path.is_empty() else null
	if part == null or part.view == null:
		sprite.texture = null
		_shown.erase(sprite_name)
		return
	_shown[sprite_name] = part
	if part.is_luminance and mode == VillagerPartLibrary.Mode.COLOR:
		mode = VillagerPartLibrary.Mode.LUMA
	_show_part(sprite, part, mode, tint)
	if sprite_name != &"tool" and sprite_name != &"blanket" and part.full_size.x > 0:
		sprite.scale = Vector2.ONE * (UNIT * CANVAS_WIDTH_UNITS / part.full_size.x)


func _show_part(sprite: Sprite2D, part: VillagerPartLibrary.Part, mode: VillagerPartLibrary.Mode, tint: Color = Color.WHITE) -> void:
	sprite.texture = VillagerPartLibrary.sheet()
	sprite.material = VillagerPartLibrary.material()
	sprite.region_enabled = true
	sprite.region_rect = VillagerPartLibrary.region_of(part, mode, tint)
	sprite.offset = part.offset


func _refresh() -> void:
	var view := "front" if _facing == Facing.FRONT else "back"
	var outfit_path := "outfits/%s/%s/" % [_outfit, view]
	var winter_path := "outfits/winter/%s/" % view
	for limb: String in ["arm_near", "arm_far", "leg_near", "leg_far"]:
		_set_part(StringName(limb + "_skin"), "%s/%s" % [view, limb], _look.skin)
		_set_part(StringName(limb + "_outfit"), outfit_path + limb)
	for limb: String in ["arm_near", "arm_far"]:
		_set_part(StringName(limb + "_winter"), winter_path + limb if _winter else "", DATA.winter_coat_of(_outfit), VillagerPartLibrary.Mode.FROST)
	_set_part(&"torso_skin", "%s/torso" % view, _look.skin)
	_set_part(&"torso_outfit", outfit_path + "torso")
	_set_part(&"torso_winter", winter_path + "torso" if _winter else "", DATA.winter_coat_of(_outfit), VillagerPartLibrary.Mode.FROST)
	_set_part(&"scarf", winter_path + "scarf" if _winter else "", DATA.winter_scarf_of(_outfit), VillagerPartLibrary.Mode.FROST)
	_set_part(&"head_skin", "%s/head" % view, _look.skin)
	var hat_path := "" if _is_lying else _hat_path(outfit_path, winter_path)
	if hat_path == winter_path + "hat":
		_set_part(&"hat", hat_path, DATA.winter_hat_of(_outfit if _profession_headwear else DATA.default_outfit), VillagerPartLibrary.Mode.FROST)
	else:
		_set_part(&"hat", hat_path)
	_is_hatted = _sprites[&"hat"].texture != null
	_set_hair(view)
	_set_accessory(view)
	_set_part(&"tool", "tools/%s" % _tool if _tool != &"" and not _is_lying else "")
	_shown_face = &""
	_clear_face()
	_rig.scale = Vector2(-1.0 if _mirrored else 1.0, 1.0)
	var is_front := _facing == Facing.FRONT
	_order_joints()
	_hair_offset = 0.0
	for joint_name: StringName in _joints:
		if joint_name == &"carry" or joint_name == &"bed":
			continue
		var pivot := _pivot(joint_name)
		for child: Node in _joints[joint_name].get_children():
			if child is Sprite2D:
				(child as Sprite2D).position = CANVAS_ORIGIN - pivot
	_sprites[&"effect"].rotation = 0.0
	_arm_near_pivot = _pivot(&"arm_near")
	_arm_far_pivot = _pivot(&"arm_far")
	_leg_near_pivot = _pivot(&"leg_near")
	_leg_far_pivot = _pivot(&"leg_far")
	_torso_pivot = _pivot(&"torso")
	_tool_joint.position = _sided(HAND_NEAR - ARM_NEAR)
	_apply_pose()


func _order_joints() -> void:
	var order: Array[StringName] = [&"arm_far", &"leg_far", &"leg_near", &"torso", &"arm_near", &"neck", &"head"]
	if _is_holding and _facing == Facing.FRONT:
		order = [&"leg_far", &"leg_near", &"torso", &"carry", &"arm_far", &"arm_near", &"neck", &"head"]
	elif _is_holding:
		order.push_front(&"carry")
	else:
		order.insert(4, &"carry")
	if _is_seated and _facing == Facing.FRONT:
		for leg: StringName in [&"leg_far", &"leg_near"]:
			order.erase(leg)
			order.insert(order.find(&"arm_near"), leg)
	if _facing == Facing.FRONT:
		order.push_front(&"behind")
	else:
		order.append(&"behind")
	if _is_arm_raised:
		order.erase(&"arm_near")
		order.insert(order.find(&"head") + 1, &"arm_near")
	order.append(&"bed")
	for index in order.size():
		_rig.move_child(_joints[order[index]], index)


func _hat_path(outfit_path: String, winter_path: String) -> String:
	if not _winter:
		return outfit_path + "hat" if _profession_headwear else ""
	if _profession_headwear and ResourceLoader.exists(PARTS_ROOT + outfit_path + "winter_hat.svg"):
		return outfit_path + "winter_hat"
	return winter_path + "hat"


func _set_hair(view: String) -> void:
	for layer: String in ["behind", "front", "top"]:
		var mode := VillagerPartLibrary.Mode.CAPPED_HAIR if _is_hatted and layer != "top" else VillagerPartLibrary.Mode.HAIR
		var path := "%s/hair/%s_%s" % [view, _look.hair_style, layer]
		_set_part(StringName("hair_" + layer), "" if _is_hatted and layer == "top" else path, _look.hair_color, mode)


func _set_accessory(view: String) -> void:
	_set_part(&"accessory", "")
	_set_part(&"neck_accessory", "")
	var accessory := _look.accessory
	if accessory == null or _is_lying or accessory.excluded_hair.has(_look.hair_style):
		return
	if _is_hatted and DATA.slots_hidden_by_hat.has(accessory.slot):
		return
	if _winter and DATA.slots_hidden_by_winter.has(accessory.slot):
		return
	var sprite_name := &"neck_accessory" if accessory.slot == &"neck" else &"accessory"
	_set_part(sprite_name, "%s/accessories/%s" % [view, accessory.id])


func _clear_face() -> void:
	for sprite_name: StringName in [&"blush", &"eye_accent", &"eye_iris", &"eye_lines", &"mouth_accent", &"mouth", &"brows", &"effect"]:
		_set_part(sprite_name, "")


func _set_face(expression_id: StringName, blinking: bool) -> void:
	if _facing != Facing.FRONT or (_shown_face == expression_id and _shown_blink == blinking):
		return
	_shown_face = expression_id
	_shown_blink = blinking
	var expression := DATA.expression_of(expression_id)
	if expression == null:
		expression = DATA.expression_of(&"neutral")
	var eyes := _look.eyes if expression.eyes == &"" else expression.eyes
	if blinking:
		eyes = &"closed"
	_set_part(&"eye_iris", "faces/eyes/%s_iris" % eyes, _look.eye_color)
	_set_part(&"eye_lines", "faces/eyes/%s_lines" % eyes)
	_set_part(&"eye_accent", "faces/eyes/%s_accent" % eyes, DATA.lid_accent_of(_look.skin))
	var mouth := _look.mouth if expression.mouth == &"" else expression.mouth
	_set_part(&"mouth_accent", "faces/mouths/%s_accent" % mouth, DATA.lip_accent_of(_look.skin))
	_set_part(&"mouth", "faces/mouths/%s" % mouth)
	_set_part(&"blush", "faces/blush/%s" % expression.blush)
	_set_part(&"brows", "faces/brows/%s" % expression.brows if expression.brows != &"" else "", DATA.brow_color_of(_look.hair_color))
	_set_part(&"effect", "faces/effects/%s" % expression.effect if expression.effect != &"" else "")


func _apply_pose() -> void:
	var lying := animation == &"sleep"
	if lying != _is_lying:
		_set_lying(lying)
		return
	if _is_lying:
		_apply_lying_pose()
		return
	var direction := 1.0 if _facing == Facing.FRONT else -1.0
	var pose_state := _pose
	pose_state.reset(TOOL_REST_DEGREES * direction)
	match animation:
		&"walk":
			VillagerAnimator.walk(pose_state, _time, direction, false)
		&"carry":
			VillagerAnimator.walk(pose_state, _time, direction, true)
		&"work":
			VillagerAnimator.work(pose_state, DATA.work_style_of(_tool), _time, direction)
		&"sit":
			VillagerAnimator.sit(pose_state, _time)
		&"warm":
			VillagerAnimator.warm(pose_state, _time)
		&"chat":
			VillagerAnimator.chat(pose_state, _time)
		&"wave":
			VillagerAnimator.wave(pose_state, _time, direction)
		_:
			VillagerAnimator.idle(pose_state, _time, direction, _variety)
	var holding := _carried != null
	if holding and animation != &"carry":
		VillagerAnimator.carry_arms(pose_state, 0.0)
	var raised := pose_state.raises_arm and not holding and (_facing == Facing.FRONT or animation == &"wave")
	if holding != _is_holding or raised != _is_arm_raised or pose_state.is_seated != _is_seated:
		_is_seated = pose_state.is_seated
		_is_holding = holding
		_is_arm_raised = raised
		_order_joints()
	var upper := Vector2(pose_state.sway, pose_state.bob + pose_state.drop)
	var drop := pose_state.drop
	_behind.position = NECK + upper + Vector2(0.0, pose_state.hair_drop)
	_behind.rotation_degrees = pose_state.head_tilt + pose_state.hair_angle
	_arm_far_joint.position = _arm_far_pivot + upper
	_arm_far_joint.rotation_degrees = pose_state.arm_far
	_leg_far_joint.position = _leg_far_pivot + Vector2(pose_state.leg_spread * direction, drop - pose_state.leg_far_lift)
	_leg_far_joint.rotation_degrees = pose_state.leg_far
	_leg_near_joint.position = _leg_near_pivot + Vector2(-pose_state.leg_spread * direction, drop - pose_state.leg_near_lift)
	_leg_near_joint.rotation_degrees = pose_state.leg_near
	_torso_joint.position = _torso_pivot + upper
	_torso_joint.scale = Vector2(1.0 + pose_state.squash, 1.0 - pose_state.squash)
	_arm_near_joint.position = _arm_near_pivot + Vector2(upper.x + pose_state.reach, upper.y)
	_arm_near_joint.rotation_degrees = pose_state.arm_near
	_neck_joint.position = NECK + upper
	_head_joint.position = NECK + upper
	_head_joint.rotation_degrees = pose_state.head_tilt
	if pose_state.leg_length != _leg_length:
		_leg_length = pose_state.leg_length
		_leg_near_joint.scale = Vector2(1.0, _leg_length)
		_leg_far_joint.scale = Vector2(1.0, _leg_length)
	if absf(pose_state.hair_drop - _hair_offset) > HAIR_STEP:
		_sway_hair(pose_state.hair_drop)
	if holding:
		_carry_joint.position = (CARRY_POSITION if _facing == Facing.FRONT else CARRY_POSITION_BACK) + upper
	_carry_joint.visible = holding
	_rig.rotation_degrees = -pose_state.lean if _mirrored else pose_state.lean
	if _tool != &"":
		_tool_joint.rotation_degrees = pose_state.tool_angle - pose_state.arm_near
	_show_expression(_expression)


func _sway_hair(amount: float) -> void:
	_hair_offset = amount
	var rest := CANVAS_ORIGIN - NECK
	_sprites[&"hair_front"].position = rest + Vector2(0.0, amount * 0.6)
	_sprites[&"hair_top"].position = rest + Vector2(0.0, amount * 1.4)


func _show_expression(expression_id: StringName) -> void:
	var expression := DATA.expression_of(expression_id)
	var keeps_own_eyes := expression == null or expression.eyes == &""
	var blinking := keeps_own_eyes and playing and fposmod(_time, BLINK_PERIOD) > BLINK_PERIOD - BLINK_LENGTH
	_set_face(expression_id, blinking)


func _set_lying(lying: bool) -> void:
	_is_lying = lying
	_is_holding = false
	_is_arm_raised = false
	_is_seated = false
	_hair_offset = 0.0
	for joint_name: StringName in [&"arm_far", &"leg_far", &"leg_near", &"torso", &"arm_near", &"neck"]:
		_joints[joint_name].visible = not lying
	_joints[&"carry"].visible = false
	_joints[&"bed"].visible = lying
	if lying:
		_tint_blanket()
	_refresh()


func _tint_blanket() -> void:
	_set_part(&"blanket", "bed/blanket", _blanket_color)
	var blanket := _sprites[&"blanket"]
	blanket.position = BLANKET_ORIGIN
	blanket.scale = Vector2.ONE * (BLANKET_WIDTH / maxf(_shown[&"blanket"].full_size.x, 1.0))


func _apply_lying_pose() -> void:
	var breath := sin(_time / VillagerAnimator.SIT_PERIOD * TAU)
	var angle := deg_to_rad(LYING_DEGREES + 1.5 * breath)
	var neck := LYING_HEAD - HEAD_CENTRE.rotated(angle)
	for joint_name: StringName in [&"behind", &"head"]:
		_joints[joint_name].position = neck
		_joints[joint_name].rotation = angle
	_joints[&"bed"].scale = Vector2(1.0, 1.0 + 0.02 * breath)
	_rig.rotation = 0.0
	_rig.scale = Vector2(-_lying_scale if _mirrored else _lying_scale, _lying_scale)
	_show_expression(&"sleeping")
	var effect := _sprites[&"effect"]
	effect.rotation = -angle
	effect.position = (UPRIGHT_EFFECT_SHIFT + CANVAS_ORIGIN - neck).rotated(-angle)
