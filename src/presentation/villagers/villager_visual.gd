class_name VillagerVisual
extends Node2D

enum Facing { FRONT, BACK }

const PARTS_ROOT: String = "res://assets/characters/"
const DATA: VillagerAppearance = preload("res://src/presentation/villagers/villager_appearance.tres")
const CANVAS_WIDTH_UNITS: float = 384.0
const WINTER_SHADER: Shader = preload("res://src/presentation/villagers/villager_winter.gdshader")
const HAIR_SHADER: Shader = preload("res://src/presentation/villagers/villager_hair.gdshader")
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
const WALK_PERIOD: float = 0.6
const WORK_PERIOD: float = 0.9
const IDLE_PERIOD: float = 2.4
const BLINK_PERIOD: float = 3.2
const BLINK_LENGTH: float = 0.14
const POSE_INTERVAL: float = 1.0 / 30.0
const SIT_PERIOD: float = 3.0
const WARM_PERIOD: float = 0.7
const CHAT_PERIOD: float = 2.2
const WAVE_PERIOD: float = 0.5
const WALK_LEAN_DEGREES: float = 3.5
const SIT_DROP: float = 9.0
const WAVE_REACH: float = 4.0
const CARRY_POSITION: Vector2 = Vector2(7.0, -25.0)
const CARRY_POSITION_BACK: Vector2 = Vector2(16.0, -27.0)
const CARRY_SIZE: float = 30.0

static var _winter_material: ShaderMaterial
static var _hair_materials: Dictionary[bool, ShaderMaterial] = {}

var animation: StringName = &"idle"
var playing: bool = true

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
var _tool_joint: Node2D
var _carry_sprite: Sprite2D
var _carried: Texture2D
var _pose_wait: float = 0.0
var _is_arm_raised: bool = false
var _arm_near_angle: float = 0.0
var _arm_far_angle: float = 0.0
var _leg_near_angle: float = 0.0
var _leg_far_angle: float = 0.0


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
		_pose_wait = maxf(_pose_wait + POSE_INTERVAL, 0.0)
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
	if texture != null:
		_carry_sprite.scale = Vector2.ONE * (CARRY_SIZE / maxf(texture.get_width(), 1.0))
	_apply_pose()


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
	return _sprites[sprite_name].texture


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


func _set_part(sprite_name: StringName, path: String, tint: Color = Color.WHITE) -> void:
	var sprite := _sprites[sprite_name]
	if path.is_empty():
		sprite.texture = null
		return
	var part := VillagerPartLibrary.fetch(PARTS_ROOT + path + ".svg")
	sprite.texture = part.texture
	sprite.offset = part.offset
	sprite.self_modulate = tint
	if sprite_name != &"tool" and part.full_size.x > 0:
		sprite.scale = Vector2.ONE * (UNIT * CANVAS_WIDTH_UNITS / part.full_size.x)


func _set_winter_part(sprite_name: StringName, path: String, tint: Color) -> void:
	if _winter_material == null:
		_winter_material = ShaderMaterial.new()
		_winter_material.shader = WINTER_SHADER
	_sprites[sprite_name].material = _winter_material
	_set_part(sprite_name, path, tint)


func _refresh() -> void:
	var view := "front" if _facing == Facing.FRONT else "back"
	var outfit_path := "outfits/%s/%s/" % [_outfit, view]
	var winter_path := "outfits/winter/%s/" % view
	for limb: String in ["arm_near", "arm_far", "leg_near", "leg_far"]:
		_set_part(StringName(limb + "_skin"), "%s/%s" % [view, limb], _look.skin)
		_set_part(StringName(limb + "_outfit"), outfit_path + limb)
	for limb: String in ["arm_near", "arm_far"]:
		_set_winter_part(StringName(limb + "_winter"), winter_path + limb if _winter else "", DATA.winter_coat_of(_outfit))
	_set_part(&"torso_skin", "%s/torso" % view, _look.skin)
	_set_part(&"torso_outfit", outfit_path + "torso")
	_set_winter_part(&"torso_winter", winter_path + "torso" if _winter else "", DATA.winter_coat_of(_outfit))
	_set_winter_part(&"scarf", winter_path + "scarf" if _winter else "", DATA.winter_scarf_of(_outfit))
	_set_part(&"head_skin", "%s/head" % view, _look.skin)
	var hat_path := _hat_path(outfit_path, winter_path)
	if hat_path == winter_path + "hat":
		_set_winter_part(&"hat", hat_path, DATA.winter_hat_of(_outfit if _profession_headwear else DATA.default_outfit))
	else:
		_sprites[&"hat"].material = null
		_set_part(&"hat", hat_path)
	_is_hatted = _sprites[&"hat"].texture != null
	_set_hair(view)
	_set_accessory(view)
	_set_part(&"tool", "tools/%s" % _tool if _tool != &"" else "")
	_shown_face = &""
	_clear_face()
	_rig.scale.x = -1.0 if _mirrored else 1.0
	var is_front := _facing == Facing.FRONT
	_raise_near_arm(false)
	_rig.move_child(_joints[&"behind"], 0 if is_front else _rig.get_child_count() - 1)
	_rig.move_child(_joints[&"carry"], 0)
	if is_front:
		_rig.move_child(_joints[&"carry"], _joints[&"neck"].get_index() - 1)
	for joint_name: StringName in _joints:
		if joint_name == &"carry":
			continue
		var pivot := _pivot(joint_name)
		for child: Node in _joints[joint_name].get_children():
			if child is Sprite2D:
				(child as Sprite2D).position = CANVAS_ORIGIN - pivot
	_tool_joint.position = _sided(HAND_NEAR - ARM_NEAR)
	_apply_pose()


func _hat_path(outfit_path: String, winter_path: String) -> String:
	if not _winter:
		return outfit_path + "hat" if _profession_headwear else ""
	if _profession_headwear and ResourceLoader.exists(PARTS_ROOT + outfit_path + "winter_hat.svg"):
		return outfit_path + "winter_hat"
	return winter_path + "hat"


func _set_hair(view: String) -> void:
	for layer: String in ["behind", "front", "top"]:
		var sprite_name := StringName("hair_" + layer)
		var is_capped := _is_hatted and layer != "top"
		_sprites[sprite_name].material = _hair_material(is_capped)
		var path := "%s/hair/%s_%s" % [view, _look.hair_style, layer]
		_set_part(sprite_name, "" if _is_hatted and layer == "top" else path, _look.hair_color)


func _hair_material(capped: bool) -> ShaderMaterial:
	if not _hair_materials.has(capped):
		var material_of_hair := ShaderMaterial.new()
		material_of_hair.shader = HAIR_SHADER
		material_of_hair.set_shader_parameter(&"capped", capped)
		_hair_materials[capped] = material_of_hair
	return _hair_materials[capped]


func _set_accessory(view: String) -> void:
	_set_part(&"accessory", "")
	_set_part(&"neck_accessory", "")
	var accessory := _look.accessory
	if accessory == null or accessory.excluded_hair.has(_look.hair_style):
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
	var direction := 1.0 if _facing == Facing.FRONT else -1.0
	var bob := 0.0
	var drop := 0.0
	var sway := 0.0
	var squash := 0.0
	var lean := 0.0
	var head_tilt := 0.0
	var tool_world := TOOL_REST_DEGREES * direction
	var reach := 0.0
	_arm_near_angle = 0.0
	_arm_far_angle = 0.0
	_leg_near_angle = 0.0
	_leg_far_angle = 0.0
	match animation:
		&"walk", &"carry":
			var swing := sin(_time / WALK_PERIOD * TAU)
			var lift := absf(swing)
			var is_loaded := animation == &"carry"
			_leg_near_angle = (20.0 if is_loaded else 27.0) * swing
			_leg_far_angle = -_leg_near_angle
			_arm_near_angle = -48.0 + 3.0 * swing if is_loaded else -22.0 * swing
			_arm_far_angle = -62.0 - 3.0 * swing if is_loaded else 26.0 * swing
			bob = -2.6 * lift + (1.0 if is_loaded else 0.0)
			squash = 0.045 * (1.0 - lift) * (1.0 - lift)
			sway = 0.8 * swing
			lean = -2.0 if is_loaded else WALK_LEAN_DEGREES
			head_tilt = 2.5 * sin(_time / WALK_PERIOD * TAU - 0.6)
			tool_world += _arm_near_angle * 0.5
		&"work":
			var phase := fposmod(_time / WORK_PERIOD, 1.0)
			var style := DATA.work_style_of(_tool) if _tool != &"" else &"fiddle"
			if style == &"play":
				var strum := sin(phase * TAU * 3.0)
				_arm_near_angle = (-52.0 + 16.0 * strum) * direction
				_arm_far_angle = -62.0 * direction
				tool_world = 48.0 * direction
				bob = -1.4 * absf(sin(phase * TAU))
				head_tilt = 6.0 * sin(phase * TAU)
			elif style == &"hold":
				var drift := sin(phase * TAU)
				_arm_near_angle = (-50.0 + 4.0 * drift) * direction
				_arm_far_angle = (-40.0 + 3.0 * drift) * direction
				tool_world = (38.0 + 5.0 * drift) * direction
				bob = 0.5 * drift
				head_tilt = 3.0 * drift
			elif style == &"saw":
				var stroke := sin(phase * TAU * 2.0)
				_arm_near_angle = (-54.0 + 24.0 * stroke) * direction
				_arm_far_angle = -48.0 * direction
				tool_world = (96.0 + 6.0 * stroke) * direction
				bob = 1.4 * absf(stroke)
				lean = 6.0
				head_tilt = 3.0 * stroke
			elif style == &"fiddle":
				var fiddle := sin(phase * TAU * 2.0)
				_arm_near_angle = (-48.0 + 14.0 * fiddle) * direction
				_arm_far_angle = (-30.0 - 12.0 * fiddle) * direction
				tool_world = (55.0 + 18.0 * fiddle) * direction
				bob = 0.8 * absf(fiddle)
				head_tilt = 4.0 * direction
				lean = 2.0
			else:
				var strike := _strike_curve(phase)
				var wind_arm := 82.0 if _facing == Facing.FRONT else -84.0
				var hit_arm := -55.0 if _facing == Facing.FRONT else -45.0
				var wind_tool := -64.0 if _facing == Facing.FRONT else 62.0
				_arm_near_angle = lerpf(wind_arm, hit_arm, strike)
				_arm_far_angle = -35.0 * strike * direction
				tool_world = lerpf(wind_tool, 112.0, strike)
				bob = 2.0 * strike
				squash = 0.05 * strike
				lean = lerpf(-4.0, 7.0, strike)
				head_tilt = lerpf(-4.0, 6.0, strike)
		&"sit":
			var breath := sin(_time / SIT_PERIOD * TAU)
			drop = SIT_DROP
			_leg_near_angle = -72.0
			_leg_far_angle = -62.0
			_arm_near_angle = -26.0 + 2.0 * breath
			_arm_far_angle = -18.0 - 2.0 * breath
			squash = 0.02 - 0.012 * breath
			head_tilt = 3.0 * breath
		&"warm":
			var rub := sin(_time / WARM_PERIOD * TAU)
			_arm_near_angle = -70.0 + 9.0 * rub
			_arm_far_angle = -78.0 - 9.0 * rub
			lean = 5.0
			bob = 1.0 + 0.4 * rub
			head_tilt = 3.0
		&"chat":
			var talk := sin(_time / CHAT_PERIOD * TAU)
			var gesture := maxf(talk, 0.0)
			_arm_near_angle = -68.0 * gesture + 6.0 * sin(_time * 9.0) * gesture
			_arm_far_angle = -55.0 * maxf(-talk, 0.0)
			bob = -1.2 * absf(sin(_time * 5.0)) * gesture
			head_tilt = 6.0 * sin(_time / CHAT_PERIOD * TAU * 2.0)
		&"wave":
			var wave := sin(_time / WAVE_PERIOD * TAU)
			_arm_near_angle = (78.0 + 16.0 * wave) * direction
			reach = -WAVE_REACH * direction
			_arm_far_angle = -4.0
			bob = -1.0 * absf(wave)
			head_tilt = -5.0 * direction
		_:
			var breath := sin(_time / IDLE_PERIOD * TAU)
			bob = 0.5 * breath
			squash = -0.012 * breath
			_arm_near_angle = 2.5 * breath
			_arm_far_angle = -2.5 * breath
	if _carried != null and animation != &"carry":
		_arm_near_angle = -48.0
		_arm_far_angle = -62.0
	var upper := Vector2(sway, bob + drop)
	var lower := Vector2(0.0, drop)
	_pose_joint(&"behind", upper, head_tilt)
	_pose_joint(&"arm_far", upper, _arm_far_angle)
	_pose_joint(&"leg_far", lower, _leg_far_angle)
	_pose_joint(&"leg_near", lower, _leg_near_angle)
	_pose_joint(&"torso", upper, 0.0)
	_pose_joint(&"arm_near", upper + Vector2(reach, 0.0), _arm_near_angle)
	_pose_joint(&"neck", upper, 0.0)
	_pose_joint(&"head", upper, head_tilt)
	_joints[&"torso"].scale = Vector2(1.0 + squash, 1.0 - squash)
	_joints[&"carry"].position = (CARRY_POSITION if _facing == Facing.FRONT else CARRY_POSITION_BACK) + upper
	_joints[&"carry"].visible = _carried != null
	_rig.rotation_degrees = -lean if _mirrored else lean
	_tool_joint.rotation_degrees = tool_world - _arm_near_angle
	var expression := DATA.expression_of(_expression)
	var keeps_own_eyes := expression == null or expression.eyes == &""
	var blinking := keeps_own_eyes and playing and fposmod(_time, BLINK_PERIOD) > BLINK_PERIOD - BLINK_LENGTH
	_set_face(_expression, blinking)
	_raise_near_arm(animation == &"wave")


func _raise_near_arm(raised: bool) -> void:
	if raised == _is_arm_raised:
		return
	_is_arm_raised = raised
	var arm := _joints[&"arm_near"]
	var above := _joints[&"head"] if raised else _joints[&"neck"]
	var target := above.get_index()
	if not raised and arm.get_index() < target:
		target -= 1
	_rig.move_child(arm, target)


func _pose_joint(joint_name: StringName, offset: Vector2, angle: float) -> void:
	var joint := _joints[joint_name]
	joint.position = _pivot(joint_name) + offset
	joint.rotation_degrees = angle


func _strike_curve(phase: float) -> float:
	if phase < 0.55:
		return 0.0 if phase < 0.2 else -0.06 * sin((phase - 0.2) / 0.35 * PI)
	if phase < 0.68:
		return ease((phase - 0.55) / 0.13, 2.0)
	if phase < 0.8:
		return 1.0
	return 1.0 - smoothstep(0.8, 1.0, phase)
