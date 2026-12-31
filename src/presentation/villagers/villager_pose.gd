class_name VillagerPose
extends RefCounted

var bob := 0.0
var drop := 0.0
var sway := 0.0
var squash := 0.0
var lean := 0.0
var head_tilt := 0.0
var tool_angle := 0.0
var reach := 0.0
var arm_near := 0.0
var arm_far := 0.0
var leg_near := 0.0
var leg_far := 0.0
var leg_near_lift := 0.0
var leg_far_lift := 0.0
var leg_length := 1.0
var leg_spread := 0.0
var is_seated := false
var hair_angle := 0.0
var hair_drop := 0.0
var raises_arm := false


func reset(rest_tool_angle: float) -> void:
	bob = 0.0
	drop = 0.0
	sway = 0.0
	squash = 0.0
	lean = 0.0
	head_tilt = 0.0
	tool_angle = rest_tool_angle
	reach = 0.0
	arm_near = 0.0
	arm_far = 0.0
	leg_near = 0.0
	leg_far = 0.0
	leg_near_lift = 0.0
	leg_far_lift = 0.0
	leg_length = 1.0
	leg_spread = 0.0
	is_seated = false
	hair_angle = 0.0
	hair_drop = 0.0
	raises_arm = false
