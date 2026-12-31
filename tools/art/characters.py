from svg import Svg, capsule_d, ellipse_d, smooth_d

VIEWS = ("front", "back")

SKIN = ("#FFF6EE", "#F1D9CF")
INK = "#462629"
TINT_INK = "#5E3B3A"
SHADOW = "#7A2F45"
LINE = 5

HIP_Y = -66
NECK_Y = -168


ART_SCALE = 0.625


def canvas(scale=ART_SCALE):
	return Svg(-192, -480, 384, 512, scale)


def side(view):
	return 1 if view == "front" else -1


def mirrored(points, sign):
	return [(x * sign, y) for x, y in points]


def toward(p0, p1, t):
	return (p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t)


def limb_points(view):
	s = side(view)
	return {
		"arm_near": ((-43 * s, -141), (-69 * s, -101)),
		"arm_far": ((43 * s, -142), (68 * s, -104)),
		"leg_near": ((-22 * s, -72), (-24 * s, -20)),
		"leg_far": ((20 * s, -74), (24 * s, -23)),
	}


def foot_d(view, x, y, grow=0.0):
	s = side(view)
	if view == "front":
		points = [(x - 21, y - 10), (x - 2, y - 19), (x + 19, y - 13), (x + 27, y - 1), (x + 19, y + 9), (x - 2, y + 11), (x - 19, y + 8), (x - 24, y)]
	else:
		points = [(x + 19, y - 10), (x + 2, y - 19), (x - 16, y - 14), (x - 22, y - 2), (x - 14, y + 8), (x + 2, y + 10), (x + 18, y + 7), (x + 22, y)]
	if grow:
		cx = sum(p[0] for p in points) / len(points)
		cy = sum(p[1] for p in points) / len(points)
		points = [(cx + (px - cx) * (1 + grow), cy + (py - cy) * (1 + grow)) for px, py in points]
	return smooth_d(points)


def leg_foot(view, part):
	p1 = limb_points(view)[part][1]
	return (p1[0] + 1 * side(view), -11 if part == "leg_near" else -13)


def mitten(svg, x, y, fill, line, shade):
	d = ellipse_d(x, y, 16, 16.5)
	svg.path(d, fill, line, LINE)
	svg.clip(d)
	svg.path(ellipse_d(x + 14, y + 9, 16, 16), shade)
	svg.end()
	svg.path(d, "none", line, LINE)


def body_parts(view):
	for part in ("arm_near", "arm_far"):
		p0, p1 = limb_points(view)[part]
		svg = canvas()
		svg.union([capsule_d(p0, p1, 14, 12), ellipse_d(p1[0], p1[1] + 3, 16, 16)], SKIN[0], TINT_INK, LINE)
		svg.clip(ellipse_d(p1[0], p1[1] + 3, 16, 16))
		svg.path(ellipse_d(p1[0] + 14, p1[1] + 12, 16, 16), SKIN[1])
		svg.end()
		svg.save(f"characters/{view}/{part}.svg")
	for part in ("leg_near", "leg_far"):
		p0, p1 = limb_points(view)[part]
		fx, fy = leg_foot(view, part)
		svg = canvas()
		svg.union([capsule_d(p0, p1, 18, 16), foot_d(view, fx, fy)], SKIN[0], TINT_INK, LINE)
		svg.save(f"characters/{view}/{part}.svg")
	svg = canvas()
	d = torso_d(view)
	svg.shaded(d, SKIN[0], TINT_INK, LINE, [(torso_shade(view), SKIN[1])])
	chin_shadow(svg, d)
	svg.save(f"characters/{view}/torso.svg")
	head(view)


def chin_shadow(svg, d, color=SHADOW):
	svg.clip(d)
	svg.path(ellipse_d(4, -168, 86, 24), color, opacity=0.2)
	svg.end()


def torso_points(view, grow=0.0, hem=-62, flare=0.0):
	base = [
		(-26, -176), (26, -176), (40 + grow, -152), (48 + grow + flare * 0.3, -118), (58 + grow + flare, -84),
		(54 + grow + flare, hem - 4), (30, hem + 4), (0, hem + 6), (-30, hem + 4), (-54 - grow - flare, hem - 4),
		(-58 - grow - flare, -84), (-48 - grow - flare * 0.3, -118), (-40 - grow, -152),
	]
	return mirrored(base, side(view))


def torso_d(view, grow=0.0, hem=-62, flare=0.0):
	return smooth_d(torso_points(view, grow, hem, flare), True, 0.9)


def torso_shade(view):
	return smooth_d([(28, -190), (100, -180), (100, -30), (0, -30), (24, -66), (38, -92), (32, -132)])


HEAD = [
	(0, -392), (66, -383), (111, -349), (128, -294), (130, -240), (124, -207), (104, -182), (66, -167),
	(2, -162), (-62, -166), (-102, -181), (-123, -207), (-129, -240), (-126, -296), (-108, -350), (-64, -383),
]


def head_points(view):
	return mirrored(HEAD, side(view))


def head_d(view):
	return smooth_d(head_points(view))


def head(view):
	s = side(view)
	svg = canvas()
	ex = -122 * s
	ear = ellipse_d(ex, -226, 15, 19)
	svg.path(ear, SKIN[0], TINT_INK, LINE)
	svg.curve([(ex + 1 * s, -235), (ex - 6 * s, -227), (ex, -217)], SKIN[1], 6)
	d = head_d(view)
	shade = smooth_d(mirrored([(104, -380), (170, -300), (170, -130), (-40, -130), (20, -170), (84, -180), (114, -222), (114, -300)], s))
	svg.shaded(d, SKIN[0], TINT_INK, LINE, [(shade, SKIN[1])])
	svg.save(f"characters/{view}/head.svg")
