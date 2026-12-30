class_name VillagerVisual
extends Node2D

enum Facing { FRONT, BACK }

const PARTS_ROOT: String = "res://assets/characters/"
const PART_SCALE: float = 1.0 / 3.0
const TOOL_SCALE: float = 1.0 / 2.64
const UNIT: float = 0.25
const CANVAS_ORIGIN: Vector2 = Vector2(-48.0, -112.0)
const TOOL_ORIGIN: Vector2 = Vector2(-24.0, -42.0)
const NECK: Vector2 = Vector2(0.0, -45.0)
const ARM_NEAR: Vector2 = Vector2(-9.25, -38.25)
const ARM_FAR: Vector2 = Vector2(8.75, -38.75)
const LEG_NEAR: Vector2 = Vector2(-5.75, -21.0)
const LEG_FAR: Vector2 = Vector2(5.25, -21.5)
const HAND_NEAR: Vector2 = Vector2(-16.0, -25.5)
const TOOL_REST_DEGREES: float = -32.0
const WALK_PERIOD: float = 0.6
const WORK_PERIOD: float = 0.9
const IDLE_PERIOD: float = 2.4
const BLINK_PERIOD: float = 3.2
const BLINK_LENGTH: float = 0.14

var animation: StringName = &"idle"
var playing: bool = true

var _time: float = 0.0
var _skin: Color = Color("#ffd9bd")
var _hair_color: Color = Color("#a46e48")
var _hair_style: StringName = &"short"
var _outfit: StringName = &"everyday"
var _expression: StringName = &"neutral"
var _shown_face: StringName = &""
var _tool: StringName = &""
var _winter: bool = false
var _facing: Facing = Facing.FRONT
var _mirrored: bool = false
var _rig: Node2D
var _joints: Dictionary[StringName, Node2D] = {}
var _sprites: Dictionary[StringName, Sprite2D] = {}
var _tool_joint: Node2D


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_build_rig()


func _ready() -> void:
	_refresh()


func _process(delta: float) -> void:
	if not playing:
		return
	_time += delta
	_apply_pose()


func set_appearance(skin: Color, hair_style: StringName, hair_color: Color) -> void:
	_skin = skin
	_hair_style = hair_style
	_hair_color = hair_color
	_refresh()


func set_outfit(id: StringName) -> void:
	_outfit = id
	_refresh()


func set_winter_layer(enabled: bool) -> void:
	_winter = enabled
	_refresh()


func set_facing(facing: Facing, mirrored: bool = false) -> void:
	_facing = facing
	_mirrored = mirrored
	_refresh()


func set_tool(id: StringName) -> void:
	_tool = id
	_refresh()


func set_expression(id: StringName) -> void:
	_expression = id
	_refresh()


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
	_add_joint(&"neck", [&"scarf"])
	_add_joint(&"head", [&"head_skin", &"face", &"hair_front", &"hat"])
	_tool_joint = Node2D.new()
	_joints[&"arm_near"].add_child(_tool_joint)
	_joints[&"arm_near"].move_child(_tool_joint, 0)
	var tool_sprite := _create_sprite()
	tool_sprite.scale = Vector2.ONE * TOOL_SCALE
	tool_sprite.position = TOOL_ORIGIN
	_tool_joint.add_child(tool_sprite)
	_sprites[&"tool"] = tool_sprite


func _add_joint(joint_name: StringName, sprite_names: Array[StringName]) -> void:
	var joint := Node2D.new()
	_rig.add_child(joint)
	_joints[joint_name] = joint
	for sprite_name: StringName in sprite_names:
		var sprite := _create_sprite()
		sprite.scale = Vector2.ONE * PART_SCALE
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
	var full_path := PARTS_ROOT + path + ".svg"
	sprite.texture = load(full_path) as Texture2D if not path.is_empty() and ResourceLoader.exists(full_path) else null
	sprite.self_modulate = tint


func _refresh() -> void:
	var view := "front" if _facing == Facing.FRONT else "back"
	var outfit_path := "outfits/%s/%s/" % [_outfit, view]
	var winter_path := "outfits/winter/%s/" % view
	for limb: String in ["arm_near", "arm_far", "leg_near", "leg_far"]:
		_set_part(StringName(limb + "_skin"), "%s/%s" % [view, limb], _skin)
		_set_part(StringName(limb + "_outfit"), outfit_path + limb)
	for limb: String in ["arm_near", "arm_far"]:
		_set_part(StringName(limb + "_winter"), winter_path + limb if _winter else "")
	_set_part(&"torso_skin", "%s/torso" % view, _skin)
	_set_part(&"torso_outfit", outfit_path + "torso")
	_set_part(&"torso_winter", winter_path + "torso" if _winter else "")
	_set_part(&"scarf", winter_path + "scarf" if _winter else "")
	_set_part(&"head_skin", "%s/head" % view, _skin)
	_set_part(&"hair_behind", "%s/hair_%s_behind" % [view, _hair_style], _hair_color)
	_set_part(&"hair_front", "%s/hair_%s_front" % [view, _hair_style], _hair_color)
	_set_part(&"hat", (winter_path if _winter else outfit_path) + "hat")
	_set_part(&"tool", "tools/%s" % _tool if _tool != &"" else "")
	_shown_face = &""
	_set_part(&"face", "")
	_rig.scale.x = -1.0 if _mirrored else 1.0
	_rig.move_child(_joints[&"behind"], 0 if _facing == Facing.FRONT else _rig.get_child_count() - 1)
	for joint_name: StringName in _joints:
		var pivot := _pivot(joint_name)
		for child: Node in _joints[joint_name].get_children():
			if child is Sprite2D:
				(child as Sprite2D).position = CANVAS_ORIGIN - pivot
	_tool_joint.position = _sided(HAND_NEAR - ARM_NEAR)
	_apply_pose()


func _set_face(expression: StringName) -> void:
	if _facing != Facing.FRONT or _shown_face == expression:
		return
	_shown_face = expression
	_set_part(&"face", "faces/%s" % expression)


func _apply_pose() -> void:
	var direction := 1.0 if _facing == Facing.FRONT else -1.0
	var bob := 0.0
	var squash := 0.0
	var head_tilt := 0.0
	var angles: Dictionary[StringName, float] = {&"arm_near": 0.0, &"arm_far": 0.0, &"leg_near": 0.0, &"leg_far": 0.0}
	var tool_world := TOOL_REST_DEGREES * direction
	match animation:
		&"walk":
			var swing := sin(_time / WALK_PERIOD * TAU)
			angles[&"leg_near"] = 26.0 * swing
			angles[&"leg_far"] = -26.0 * swing
			angles[&"arm_near"] = -20.0 * swing
			angles[&"arm_far"] = 24.0 * swing
			bob = -2.6 * absf(swing)
			squash = 0.025 * (1.0 - absf(swing))
			head_tilt = 2.0 * swing
			tool_world += angles[&"arm_near"] * 0.5
		&"work":
			var phase := fposmod(_time / WORK_PERIOD, 1.0)
			if _tool == &"scissors" or _tool == &"":
				var fiddle := sin(phase * TAU * 2.0)
				angles[&"arm_near"] = (-48.0 + 14.0 * fiddle) * direction
				angles[&"arm_far"] = (-30.0 - 12.0 * fiddle) * direction
				tool_world = (55.0 + 18.0 * fiddle) * direction
				bob = 0.8 * absf(fiddle)
				head_tilt = 4.0 * direction
			else:
				var strike := _strike_curve(phase)
				var wind_arm := 82.0 if _facing == Facing.FRONT else -84.0
				var hit_arm := -55.0 if _facing == Facing.FRONT else -45.0
				var wind_tool := -64.0 if _facing == Facing.FRONT else 62.0
				angles[&"arm_near"] = lerpf(wind_arm, hit_arm, strike)
				angles[&"arm_far"] = -35.0 * strike * direction
				tool_world = lerpf(wind_tool, 112.0, strike)
				bob = 2.0 * strike
				squash = 0.05 * strike
				head_tilt = lerpf(-4.0, 6.0, strike)
		_:
			var breath := sin(_time / IDLE_PERIOD * TAU)
			bob = 0.5 * breath
			squash = -0.012 * breath
			angles[&"arm_near"] = 2.5 * breath
			angles[&"arm_far"] = -2.5 * breath
	for joint_name: StringName in _joints:
		var joint := _joints[joint_name]
		var is_leg := joint_name == &"leg_near" or joint_name == &"leg_far"
		joint.position = _pivot(joint_name) + Vector2(0.0, 0.0 if is_leg else bob)
		joint.rotation_degrees = angles.get(joint_name, 0.0)
	_joints[&"torso"].scale = Vector2(1.0 + squash, 1.0 - squash)
	_joints[&"head"].rotation_degrees = head_tilt
	_joints[&"behind"].rotation_degrees = head_tilt
	_tool_joint.rotation_degrees = tool_world - angles[&"arm_near"]
	var blinking := _expression == &"neutral" and animation == &"idle" and playing and fposmod(_time, BLINK_PERIOD) > BLINK_PERIOD - BLINK_LENGTH
	_set_face(&"closed" if blinking else _expression)


func _strike_curve(phase: float) -> float:
	if phase < 0.55:
		return 0.0 if phase < 0.2 else -0.06 * sin((phase - 0.2) / 0.35 * PI)
	if phase < 0.68:
		return ease((phase - 0.55) / 0.13, 2.0)
	if phase < 0.8:
		return 1.0
	return 1.0 - smoothstep(0.8, 1.0, phase)
