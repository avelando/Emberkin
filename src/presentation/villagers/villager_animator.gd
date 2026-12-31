class_name VillagerAnimator
extends RefCounted

const WALK_PERIOD := 0.6
const WALK_LEAN := 3.0
const STRIDE := 24.0
const STEP_LIFT := 3.0
const IDLE_PERIOD := 2.4
const IDLE_CYCLE := 6.0
const IDLE_VARIANTS := 5
const IDLE_START := 1.0
const IDLE_LENGTH := 3.0
const SIT_PERIOD := 3.0
const SIT_DROP := 11.5
const SIT_LEG_LENGTH := 0.82
const SIT_LEG_SPLAY := 62.0
const SIT_HIP_SPREAD := 2.0
const WARM_PERIOD := 0.7
const CHAT_PERIOD := 2.2
const WAVE_PERIOD := 0.5
const WAVE_REACH := 4.0
const HOLD_ANGLE := 34.0
const REBOUND := 0.45
const RAISED_UNTIL := 0.12
const WORK_PERIODS: Dictionary[StringName, float] = {
	&"till": 1.3,
	&"chop": 1.0,
	&"hammer": 0.55,
	&"mine": 1.2,
	&"saw": 0.9,
	&"stitch": 1.4,
	&"fish": 4.0,
	&"grind": 1.1,
	&"play": 0.9,
	&"herd": 2.2,
	&"inspect": 2.6,
	&"groom": 1.2,
	&"present": 2.4,
}


static func period_of(style: StringName) -> float:
	return WORK_PERIODS.get(style, 1.0)


static func walk(pose: VillagerPose, time: float, direction: float, is_loaded: bool) -> void:
	var phase := time / WALK_PERIOD * TAU
	var swing := sin(phase)
	var passing := cos(phase)
	var contact := swing * swing * swing * swing
	var weight := 1.3 if is_loaded else 1.0
	pose.leg_near = (19.0 if is_loaded else STRIDE) * swing
	pose.leg_far = -pose.leg_near
	pose.leg_near_lift = STEP_LIFT * maxf(passing, 0.0)
	pose.leg_far_lift = STEP_LIFT * maxf(-passing, 0.0)
	pose.bob = (0.9 - 2.6 * absf(passing)) / weight + (1.0 if is_loaded else 0.0)
	pose.squash = 0.05 * contact * weight
	pose.sway = 1.2 * passing
	pose.lean = -2.5 if is_loaded else WALK_LEAN
	pose.head_tilt = 2.5 * sin(phase - 0.7)
	var lagged := (0.9 - 2.6 * absf(cos(phase - 0.9))) / weight + (1.0 if is_loaded else 0.0)
	pose.hair_drop = (lagged - pose.bob) * 1.2
	pose.hair_angle = 5.0 * sin(phase - 1.2)
	if is_loaded:
		carry_arms(pose, 2.0 * swing)
	else:
		var arm := sin(phase - 0.3)
		pose.arm_near = -26.0 * arm
		pose.arm_far = 26.0 * arm
		pose.tool_angle += pose.arm_near * 0.5


static func carry_arms(pose: VillagerPose, jolt: float) -> void:
	pose.arm_near = -HOLD_ANGLE + jolt
	pose.arm_far = HOLD_ANGLE + jolt


static func idle(pose: VillagerPose, time: float, direction: float, variety: int) -> void:
	var breath := sin(time / IDLE_PERIOD * TAU)
	pose.bob = 0.5 * breath
	pose.squash = -0.012 * breath
	pose.arm_near = 2.5 * breath
	pose.arm_far = -2.5 * breath
	var local := fposmod(time, IDLE_CYCLE) - IDLE_START
	if local <= 0.0 or local >= IDLE_LENGTH:
		return
	var progress := local / IDLE_LENGTH
	var ease_in := minf(minf(progress, 1.0 - progress) * 4.0, 1.0)
	match posmod(int(time / IDLE_CYCLE) * 7 + variety, IDLE_VARIANTS):
		1:
			var look := sin(progress * TAU)
			pose.head_tilt = 9.0 * look
			pose.sway = 1.2 * look
			pose.hair_angle = -2.5 * cos(progress * TAU) * ease_in
		2:
			pose.arm_near = 82.0 * ease_in * direction
			pose.arm_far = -82.0 * ease_in * direction
			pose.bob = -2.0 * ease_in
			pose.squash = -0.04 * ease_in
			pose.head_tilt = 4.0 * ease_in
		3:
			var tap := absf(sin(local * 7.0))
			pose.leg_near_lift = 2.5 * tap * ease_in
			pose.leg_near = 8.0 * ease_in
			pose.head_tilt = -4.0 * ease_in
			pose.bob = -0.6 * tap * ease_in
		4:
			var rock := sin(local * 3.0) * ease_in
			pose.lean = 3.0 * rock
			pose.sway = 1.0 * rock
			pose.arm_near = 14.0 * ease_in
			pose.arm_far = -14.0 * ease_in
			pose.hair_angle = -3.0 * rock


static func sit(pose: VillagerPose, time: float) -> void:
	var breath := sin(time / SIT_PERIOD * TAU)
	pose.drop = SIT_DROP
	pose.leg_length = SIT_LEG_LENGTH
	pose.leg_near = SIT_LEG_SPLAY
	pose.leg_far = -SIT_LEG_SPLAY
	pose.leg_spread = SIT_HIP_SPREAD
	pose.is_seated = true
	pose.arm_near = -26.0 + 2.0 * breath
	pose.arm_far = 26.0 - 2.0 * breath
	pose.squash = 0.03 - 0.012 * breath
	pose.head_tilt = 4.0 * sin(time / SIT_PERIOD * PI)
	pose.hair_drop = 0.5


static func warm(pose: VillagerPose, time: float) -> void:
	var rub := sin(time / WARM_PERIOD * TAU)
	pose.arm_near = -70.0 + 9.0 * rub
	pose.arm_far = -78.0 - 9.0 * rub
	pose.lean = 5.0
	pose.bob = 1.0 + 0.4 * rub
	pose.head_tilt = 3.0


static func chat(pose: VillagerPose, time: float) -> void:
	var talk := sin(time / CHAT_PERIOD * TAU)
	var gesture := maxf(talk, 0.0)
	pose.arm_near = -68.0 * gesture + 6.0 * sin(time * 9.0) * gesture
	pose.arm_far = -55.0 * maxf(-talk, 0.0)
	pose.bob = -1.2 * absf(sin(time * 5.0)) * gesture
	pose.head_tilt = 6.0 * sin(time / CHAT_PERIOD * TAU * 2.0)
	pose.hair_angle = -0.4 * pose.head_tilt


static func wave(pose: VillagerPose, time: float, direction: float) -> void:
	var swing := sin(time / WAVE_PERIOD * TAU)
	pose.arm_near = (78.0 + 16.0 * swing) * direction
	pose.reach = -WAVE_REACH * direction
	pose.arm_far = -4.0
	pose.bob = -1.0 * absf(swing)
	pose.head_tilt = -5.0 * direction
	pose.raises_arm = true


static func work(pose: VillagerPose, style: StringName, time: float, direction: float) -> void:
	var phase := fposmod(time / period_of(style), 1.0)
	var is_front := direction > 0.0
	match style:
		&"till":
			var strike := _strike(phase)
			pose.arm_near = lerpf(48.0, -52.0, strike) * direction
			pose.arm_far = lerpf(-20.0, 46.0, strike) * direction
			pose.tool_angle = lerpf(-20.0, 138.0, strike) * direction
			pose.bob = 2.4 * strike
			pose.squash = 0.04 * strike
			pose.raises_arm = strike < RAISED_UNTIL
			pose.lean = lerpf(-3.0, 9.0, strike)
			pose.head_tilt = lerpf(-3.0, 7.0, strike)
		&"chop":
			var strike := _strike(phase)
			pose.arm_near = lerpf(72.0, -68.0, strike) * direction
			pose.arm_far = lerpf(44.0, -30.0, strike) * direction
			pose.tool_angle = lerpf(-70.0, 92.0, strike) * direction
			pose.sway = lerpf(-3.0, 3.0, strike) * direction
			pose.lean = lerpf(-7.0, 6.0, strike) * direction
			pose.head_tilt = lerpf(-5.0, 5.0, strike) * direction
			pose.squash = 0.03 * strike
			pose.raises_arm = strike < RAISED_UNTIL
		&"hammer":
			var tap := _strike(phase)
			pose.arm_near = lerpf(18.0, -58.0, tap) * direction
			pose.arm_far = 40.0 * direction
			pose.tool_angle = lerpf(-24.0, 100.0, tap) * direction
			pose.bob = 1.2 * tap
			pose.head_tilt = 5.0 * direction
			pose.lean = 3.0
		&"mine":
			var strike := _strike(phase)
			pose.arm_near = lerpf(132.0 if is_front else -132.0, -55.0, strike)
			pose.arm_far = lerpf(-96.0, 34.0, strike) * direction
			pose.tool_angle = lerpf(-96.0 if is_front else 96.0, 116.0, strike)
			pose.bob = lerpf(-3.0, 3.0, strike)
			pose.squash = lerpf(-0.03, 0.07, strike)
			pose.lean = lerpf(-8.0, 10.0, strike)
			pose.head_tilt = lerpf(-6.0, 9.0, strike)
			pose.hair_drop = lerpf(1.2, -1.2, strike)
			pose.raises_arm = strike < RAISED_UNTIL
		&"saw":
			var stroke := sin(phase * TAU * 2.0)
			pose.arm_near = (-54.0 + 24.0 * stroke) * direction
			pose.arm_far = 44.0 * direction
			pose.tool_angle = (96.0 + 6.0 * stroke) * direction
			pose.bob = 1.4 * absf(stroke)
			pose.lean = 6.0
			pose.head_tilt = 3.0 * stroke
		&"stitch":
			var pull := maxf(sin(phase * TAU), 0.0)
			var nimble := sin(phase * TAU * 4.0)
			pose.arm_near = (-52.0 + 5.0 * nimble) * direction
			pose.arm_far = (46.0 - 96.0 * pull) * direction
			pose.tool_angle = (64.0 + 16.0 * nimble) * direction
			pose.head_tilt = (7.0 - 6.0 * pull) * direction
			pose.bob = 0.8 * (1.0 - pull)
		&"fish":
			var cast := clampf(phase / 0.16, 0.0, 1.0)
			var bite := maxf(sin((phase - 0.78) / 0.16 * PI), 0.0) if phase > 0.78 and phase < 0.94 else 0.0
			var drift := sin(phase * TAU * 3.0)
			pose.arm_near = (lerpf(60.0, -52.0, cast) + 3.0 * drift + 34.0 * bite) * direction
			pose.arm_far = (lerpf(0.0, 40.0, cast) - 14.0 * bite) * direction
			pose.tool_angle = (lerpf(-46.0, 44.0, cast) + 4.0 * drift - 32.0 * bite) * direction
			pose.lean = lerpf(-4.0, 2.0, cast) - 6.0 * bite
			pose.bob = 0.5 * drift - 1.5 * bite
			pose.head_tilt = 3.0 * drift
		&"grind":
			var turn := phase * TAU * 2.0
			pose.arm_near = (-52.0 + 10.0 * sin(turn)) * direction
			pose.arm_far = (52.0 + 10.0 * cos(turn)) * direction
			pose.tool_angle = (20.0 + 26.0 * cos(turn)) * direction
			pose.reach = 2.0 * cos(turn)
			pose.bob = 1.0 + 0.8 * sin(turn)
			pose.head_tilt = 5.0 * sin(turn - 0.8)
			pose.lean = 4.0
		&"play":
			var strum := sin(phase * TAU * 3.0)
			pose.arm_near = (-52.0 + 16.0 * strum) * direction
			pose.arm_far = -62.0 * direction
			pose.tool_angle = 48.0 * direction
			pose.bob = -1.4 * absf(sin(phase * TAU))
			pose.head_tilt = 6.0 * sin(phase * TAU)
			pose.sway = 1.5 * sin(phase * TAU)
			pose.hair_angle = -3.0 * sin(phase * TAU - 0.8)
		&"herd":
			var call := sin(phase * TAU)
			var beckon := maxf(sin(phase * TAU * 3.0), 0.0) * maxf(-call, 0.0)
			pose.arm_near = (64.0 + 30.0 * maxf(call, 0.0)) * direction
			pose.arm_far = (-20.0 - 74.0 * beckon) * direction
			pose.tool_angle = (-42.0 + 26.0 * maxf(call, 0.0) * sin(phase * TAU * 2.0)) * direction
			pose.sway = 1.6 * call
			pose.bob = -1.2 * maxf(call, 0.0)
			pose.head_tilt = 6.0 * call
			pose.raises_arm = true
		&"inspect":
			var raise := clampf(sin(phase * TAU) * 1.8 + 0.6, 0.0, 1.0)
			pose.arm_near = lerpf(-30.0, -112.0, raise) * direction
			pose.arm_far = 30.0 * direction
			pose.tool_angle = lerpf(40.0, 8.0, raise) * direction
			pose.reach = 3.0 * raise * direction
			pose.lean = 6.0 * raise
			pose.head_tilt = -7.0 * raise * direction
			pose.raises_arm = raise > 0.5
		&"groom":
			var stroke := sin(phase * TAU * 2.0)
			var snip := maxf(sin(phase * TAU * 6.0), 0.0)
			pose.arm_near = (104.0 + 22.0 * stroke) * direction
			pose.arm_far = (-70.0 - 16.0 * snip) * direction
			pose.tool_angle = (-30.0 + 20.0 * stroke) * direction
			pose.reach = -3.0 * direction
			pose.bob = -1.0 * absf(stroke)
			pose.head_tilt = -6.0 * direction + 2.0 * stroke
			pose.raises_arm = true
		&"present":
			var show := sin(phase * TAU)
			pose.arm_near = (44.0 + 14.0 * show) * direction
			pose.arm_far = (-24.0 - 40.0 * maxf(show, 0.0)) * direction
			pose.tool_angle = (6.0 * show) * direction
			pose.sway = 2.0 * show
			pose.lean = -3.0 * show
			pose.head_tilt = 8.0 * sin(phase * TAU - 0.9)
			pose.hair_angle = -3.0 * show
			pose.raises_arm = true


static func _strike(phase: float) -> float:
	if phase < 0.55:
		return lerpf(REBOUND, -0.06, smoothstep(0.0, 0.45, phase))
	if phase < 0.68:
		return lerpf(-0.06, 1.0, ease((phase - 0.55) / 0.13, 2.0))
	if phase < 0.8:
		return 1.0
	return lerpf(1.0, REBOUND, smoothstep(0.8, 1.0, phase))
