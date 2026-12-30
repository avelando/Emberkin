from svg import ellipse_d, smooth_d
from characters import canvas, INK, SHADOW

CENTRE = 8
EYE_GAP = 59
EYE_Y = -231
MOUTH = (CENTRE + 1, -188)
BROW_Y = -281
EYE_SIDES = (-1, 1)

WHITE = "#FFFDF8"
LID_SHADE = "#C9B4C2"
LIP_TINT = "#F7A29C"

SHAPES = {
	"round": {"rx": 24, "top": 29, "bottom": 29, "tilt": 0, "flat": 0.0, "lash": "flick", "lid": 8},
	"tall": {"rx": 20, "top": 33, "bottom": 31, "tilt": 0, "flat": 0.0, "lash": "flick", "lid": 8},
	"almond": {"rx": 27, "top": 22, "bottom": 23, "tilt": 5, "flat": 0.0, "lash": "wing", "lid": 8},
	"droopy": {"rx": 25, "top": 27, "bottom": 27, "tilt": -7, "flat": 0.15, "lash": "drop", "lid": 8},
	"sharp": {"rx": 26, "top": 22, "bottom": 25, "tilt": 10, "flat": 0.25, "lash": "wing", "lid": 9},
	"calm": {"rx": 25, "top": 19, "bottom": 29, "tilt": 0, "flat": 0.95, "lash": "flick", "lid": 9},
	"lashed": {"rx": 24, "top": 28, "bottom": 28, "tilt": 3, "flat": 0.0, "lash": "three", "lid": 8},
	"starry": {"rx": 25, "top": 31, "bottom": 30, "tilt": 2, "flat": 0.0, "lash": "flick", "lid": 8, "star": True},
	"button": {"rx": 16, "top": 22, "bottom": 22, "tilt": 0, "flat": 0.0, "lash": "none", "lid": 0, "solid": True},
	"wide": {"rx": 25, "top": 31, "bottom": 31, "tilt": 0, "flat": 0.0, "lash": "none", "lid": 6, "iris": 0.66},
	"half": {"rx": 25, "top": 9, "bottom": 27, "tilt": -3, "flat": 1.0, "lash": "flick", "lid": 9},
	"teary": {"rx": 24, "top": 26, "bottom": 29, "tilt": -8, "flat": 0.1, "lash": "drop", "lid": 8, "wet": True},
}


EYE_SIZE = 1.12


def face_canvas():
	return canvas()


def eye_centre(sign):
	return (CENTRE + EYE_GAP * sign + (2 if sign > 0 else 0), EYE_Y)


def eye_scale(sign):
	return 0.94 if sign > 0 else 1.0


def sized(name):
	shape = dict(SHAPES[name])
	for key in ("rx", "top", "bottom"):
		shape[key] *= EYE_SIZE
	return shape


def outline(shape, sign):
	cx, cy = eye_centre(sign)
	rx = shape["rx"] * eye_scale(sign)
	top, bottom, flat = shape["top"], shape["bottom"], shape["flat"]

	def at(u, v):
		return (cx + u * rx * sign, cy + v - shape["tilt"] * u)

	shoulder = 0.72 + 0.24 * flat
	upper = [at(-1, -top * 0.15), at(-0.72, -top * shoulder), at(0, -top), at(0.72, -top * shoulder), at(1, -top * 0.15)]
	lower = [at(0.78, bottom * 0.68), at(0, bottom), at(-0.78, bottom * 0.68)]
	return upper, lower, at


def eye_path(shape, sign):
	upper, lower, _ = outline(shape, sign)
	return smooth_d(upper + lower, True, 0.95)


def iris_box(shape, sign):
	cx, cy = eye_centre(sign)
	scale = shape.get("iris", 0.86)
	rx = shape["rx"] * eye_scale(sign) * scale
	ry = max(shape["bottom"], shape["top"]) * (scale + 0.08)
	return (cx - 2 * sign, cy + 2, rx, ry)


def eye_white(name):
	shape = sized(name)
	svg = face_canvas()
	if not shape.get("solid"):
		for sign in EYE_SIDES:
			d = eye_path(shape, sign)
			cx, cy = eye_centre(sign)
			svg.path(d, WHITE)
			svg.clip(d)
			svg.path(ellipse_d(cx, cy - shape["top"], shape["rx"] * 1.3, 13), LID_SHADE, opacity=0.55)
			svg.end()
	svg.save(f"characters/faces/eyes/{name}_white.svg")


def eye_iris(name):
	shape = sized(name)
	svg = face_canvas()
	paint = svg.gradient([(0, "#6B6B6B"), (0.45, "#A9A9A9"), (0.62, "#E2E2E2"), (1, "#FFFFFF")])
	for sign in EYE_SIDES:
		svg.clip(eye_path(shape, sign))
		if shape.get("solid"):
			svg.path(eye_path(shape, sign), paint)
		else:
			x, y, rx, ry = iris_box(shape, sign)
			svg.ellipse(x, y, rx, ry, paint, "#636363", 4.5)
			svg.curve([(x - rx * 0.55, y + ry * 0.45), (x, y + ry * 0.72), (x + rx * 0.55, y + ry * 0.45)], "#FFFFFF", 6)
		svg.end()
	svg.save(f"characters/faces/eyes/{name}_iris.svg")


def lid_line(svg, shape, sign):
	upper, lower, at = outline(shape, sign)
	width = shape["lid"]
	points = [(x, y - 1) for x, y in upper]
	svg.curve(points, INK, width)
	svg.curve(points[1:4], INK, width + 4)
	kind = shape["lash"]
	top = shape["top"]
	if kind == "flick":
		svg.line([at(0.92, -top * 0.35), at(1.22, -top * 0.5 - 4)], INK, 6)
	elif kind == "wing":
		svg.line([at(0.8, -top * 0.5), at(1.34, -top * 0.55 - 7)], INK, 7)
	elif kind == "drop":
		svg.line([at(0.94, -top * 0.2), at(1.24, 2)], INK, 6)
	elif kind == "three":
		for u, v, du, dv in ((0.9, -0.45, 1.34, -0.66), (0.66, -0.78, 0.98, -1.18), (0.3, -0.96, 0.44, -1.42)):
			svg.line([at(u, top * v), at(du, top * dv)], INK, 5.5)


def eye_lines(name):
	shape = sized(name)
	svg = face_canvas()
	for sign in EYE_SIDES:
		x, y, rx, ry = iris_box(shape, sign)
		cx, cy = eye_centre(sign)
		if not shape.get("solid"):
			svg.clip(eye_path(shape, sign))
			svg.ellipse(x, y - 2, rx * 0.46, ry * 0.46, "#2A1420", opacity=0.9)
			svg.end()
			_, lower, _ = outline(shape, sign)
			svg.curve(lower, INK, 3, 0.55)
		hx = cx - shape["rx"] * 0.36
		hy = cy - min(shape["top"] * 0.34, 10) + (4 if shape["flat"] > 0.9 else 0)
		if shape.get("solid"):
			svg.ellipse(cx, cy, shape["rx"], shape["bottom"], "none", INK, 5)
			svg.ellipse(cx, cy - 3, shape["rx"] * 0.9, shape["bottom"] * 0.8, INK)
			svg.ellipse(cx - 5, cy - 8, 5.5, 7, "#FFFFFF")
			svg.circle(cx + 5, cy + 8, 2.5, "#FFFFFF")
		elif shape.get("star"):
			svg.path(star_d(hx + 1, hy - 1, 12), "#FFFFFF")
			svg.path(star_d(cx + shape["rx"] * 0.34, cy + 12, 6), "#FFFFFF")
		else:
			svg.ellipse(hx, hy, 8, 9.5, "#FFFFFF")
			svg.circle(cx + shape["rx"] * 0.34, cy + 12, 4.2, "#FFFFFF")
		if shape.get("wet"):
			svg.circle(cx - shape["rx"] * 0.05, cy + 17, 3.2, "#FFFFFF")
			svg.curve([(cx - 16, cy + 22), (cx, cy + 28), (cx + 16, cy + 22)], "#CDEBFF", 6)
		if shape["lid"]:
			lid_line(svg, shape, sign)
	svg.save(f"characters/faces/eyes/{name}_lines.svg")


def star_d(x, y, r):
	k = r * 0.22
	return (
		f"M{x:.1f} {y - r:.1f} Q{x + k:.1f} {y - k:.1f} {x + r:.1f} {y:.1f} Q{x + k:.1f} {y + k:.1f} {x:.1f} {y + r:.1f} "
		f"Q{x - k:.1f} {y + k:.1f} {x - r:.1f} {y:.1f} Q{x - k:.1f} {y - k:.1f} {x:.1f} {y - r:.1f} Z"
	)


def closed_eyes(name):
	svg = face_canvas()
	for sign in EYE_SIDES:
		cx, cy = eye_centre(sign)
		svg.glow(cx, cy + 4, 34, 18, LIP_TINT, 0.16)
		if name == "closed":
			svg.curve([(cx - 23, cy), (cx, cy + 12), (cx + 23, cy)], INK, 8.5)
			svg.line([(cx + 20 * sign, cy + 4), (cx + 29 * sign, cy + 9)], INK, 5.5)
		elif name == "joy":
			svg.curve([(cx - 23, cy + 8), (cx, cy - 12), (cx + 23, cy + 8)], INK, 9)
			svg.line([(cx + 21 * sign, cy + 5), (cx + 30 * sign, cy + 2)], INK, 5.5)
		else:
			svg.line([(cx + 20 * sign, cy - 14), (cx - 15 * sign, cy), (cx + 20 * sign, cy + 13)], INK, 8)
	svg.save(f"characters/faces/eyes/{name}_lines.svg")


def open_mouth(svg, d, tongue_box, teeth=None):
	svg.path(d, "#93324A", INK, 4.5)
	svg.clip(d)
	svg.ellipse(*tongue_box, "#F4868F")
	if teeth:
		svg.path(teeth, "#FFF9F2")
	svg.end()
	svg.path(d, "none", INK, 4.5)


def mouth(name):
	x, y = MOUTH
	svg = face_canvas()
	svg.glow(x, y + 3, 20, 12, LIP_TINT, 0.3)
	if name == "smile":
		svg.curve([(x - 11, y - 3), (x, y + 4), (x + 11, y - 3)], INK, 5.5)
	elif name == "cat":
		svg.curve([(x - 15, y - 4), (x - 8, y + 3), (x, y - 3)], INK, 5)
		svg.curve([(x, y - 3), (x + 8, y + 3), (x + 15, y - 4)], INK, 5)
	elif name == "dot":
		svg.line([(x - 4, y), (x + 4, y)], INK, 6)
	elif name == "parted":
		d = f"M{x - 10} {y - 4} Q{x} {y - 7} {x + 10} {y - 4} Q{x + 8} {y + 10} {x} {y + 10} Q{x - 8} {y + 10} {x - 10} {y - 4} Z"
		open_mouth(svg, d, (x, y + 10, 8, 5))
	elif name == "pout":
		svg.ellipse(x, y + 1, 8, 6.5, "#E8707E", INK, 4)
		svg.ellipse(x - 2, y - 1, 2.6, 2, "#FFD5D8")
	elif name == "smirk":
		svg.curve([(x - 12, y + 1), (x + 2, y + 3), (x + 13, y - 6)], INK, 5.5)
	elif name == "grin":
		d = f"M{x - 17} {y - 5} Q{x} {y - 2} {x + 17} {y - 5} Q{x + 13} {y + 15} {x} {y + 15} Q{x - 13} {y + 15} {x - 17} {y - 5} Z"
		open_mouth(svg, d, (x, y + 15, 13, 8), f"M{x - 20} {y - 8} H{x + 20} V{y + 1} Q{x} {y + 3} {x - 20} {y + 1} Z")
	elif name == "tongue":
		svg.path(f"M{x - 2} {y} Q{x - 1} {y + 13} {x + 7} {y + 12} Q{x + 14} {y + 10} {x + 12} {y - 1} Z", "#F4868F", INK, 4)
		svg.curve([(x - 13, y - 4), (x, y + 1), (x + 13, y - 4)], INK, 5.5)
	elif name == "tooth":
		svg.path(f"M{x + 1} {y} h9 v7 q-4.5 3 -9 0 Z", "#FFF9F2", INK, 3.5)
		svg.curve([(x - 13, y - 5), (x, y + 1), (x + 13, y - 5)], INK, 5.5)
	elif name == "wavy":
		svg.curve([(x - 14, y + 1), (x - 7, y - 3), (x, y + 1), (x + 7, y - 3), (x + 14, y + 1)], INK, 4.5)
	elif name == "beam":
		d = f"M{x - 20} {y - 7} Q{x} {y - 4} {x + 20} {y - 7} Q{x + 17} {y + 18} {x} {y + 19} Q{x - 17} {y + 18} {x - 20} {y - 7} Z"
		open_mouth(svg, d, (x, y + 19, 15, 10))
	elif name == "frown":
		svg.curve([(x - 10, y + 5), (x, y - 2), (x + 10, y + 5)], INK, 5.5)
	elif name == "gasp":
		open_mouth(svg, ellipse_d(x, y + 2, 9, 12), (x, y + 14, 8, 6))
	elif name == "snore":
		open_mouth(svg, ellipse_d(x + 2, y + 2, 6.5, 7.5), (x + 2, y + 10, 6, 4))
	elif name == "chatter":
		d = smooth_d([(x - 15, y - 2), (x - 6, y - 6), (x + 6, y - 2), (x + 15, y - 6), (x + 13, y + 7), (x, y + 9), (x - 13, y + 7)], True, 0.6)
		svg.path(d, "#FFF9F2", INK, 4.5)
		svg.line([(x - 12, y + 2), (x + 12, y + 1)], INK, 2.5)
	elif name == "grit":
		d = f"M{x - 14} {y - 5} Q{x} {y - 8} {x + 14} {y - 5} Q{x + 15} {y + 7} {x + 9} {y + 8} Q{x} {y + 6} {x - 9} {y + 8} Q{x - 15} {y + 7} {x - 14} {y - 5} Z"
		svg.path(d, "#FFF9F2", INK, 4.5)
		svg.line([(x - 12, y + 1), (x + 12, y + 1)], INK, 2.5)
	elif name == "drool":
		d = f"M{x - 12} {y - 4} Q{x} {y - 6} {x + 12} {y - 4} Q{x + 9} {y + 11} {x} {y + 11} Q{x - 9} {y + 11} {x - 12} {y - 4} Z"
		open_mouth(svg, d, (x, y + 11, 9, 6))
		svg.path(f"M{x + 9} {y + 1} q8 10 3 15 q-8 3 -8 -5 q1 -6 5 -10 Z", "#BFE4FF", "#4E7FA8", 3)
	svg.save(f"characters/faces/mouths/{name}.svg")


MOUTHS = (
	"smile", "cat", "dot", "parted", "pout", "smirk", "grin", "tongue", "tooth", "wavy", "beam",
	"frown", "gasp", "snore", "chatter", "grit", "drool",
)


def brows(name):
	svg = face_canvas()
	for sign in EYE_SIDES:
		cx = eye_centre(sign)[0]
		inner, outer = cx - 17 * sign, cx + 17 * sign
		if name == "raised":
			points = [(inner, BROW_Y - 8), (cx, BROW_Y - 16), (outer, BROW_Y - 8)]
		elif name == "worried":
			points = [(inner, BROW_Y - 12), (cx, BROW_Y - 6), (outer, BROW_Y + 2)]
		elif name == "firm":
			points = [(inner, BROW_Y + 8), (cx, BROW_Y - 1), (outer, BROW_Y - 7)]
		elif name == "soft":
			points = [(inner, BROW_Y - 1), (cx, BROW_Y - 5), (outer, BROW_Y)]
		svg.curve(points, "#FFF4EE", 11, 0.85)
		svg.curve(points, INK, 6)
	svg.save(f"characters/faces/brows/{name}.svg")


def blush(name, color, opacity):
	svg = face_canvas()
	for x, rx in ((CENTRE - 88, 27), (CENTRE + 92, 22)):
		svg.glow(x, -196, rx, 17, color, opacity)
		for offset in (-9, 1, 11):
			svg.line([(x + offset + 3, -201), (x + offset - 2, -192)], color, 3.5, 0.6)
	svg.save(f"characters/faces/blush/{name}.svg")


def effect(name):
	svg = face_canvas()
	if name == "sweat":
		svg.path("M112 -336 q21 27 12 39 q-12 13 -24 0 q-8 -13 12 -39 Z", "#BFE4FF", "#3F6F99", 5)
		svg.ellipse(106, -303, 4, 7, "#FFFFFF")
	elif name == "tear":
		x = eye_centre(-1)[0]
		svg.path(f"M{x - 16} -208 q-13 18 -6 25 q8 7 14 -1 q4 -8 -8 -24 Z", "#BFE4FF", "#3F6F99", 4)
	elif name == "zzz":
		for x, y, size in ((88, -366, 14), (116, -402, 20), (150, -440, 26)):
			points = [(x, y - size), (x + size, y - size), (x, y), (x + size, y)]
			svg.line(points, "#FFFFFF", 14)
			svg.line(points, "#4B5E9A", 7)
	elif name == "shiver":
		for x, sign in ((-152, -1), (156, 1)):
			for dy in (0, 26, 52):
				points = [(x, -262 + dy), (x + 9 * sign, -256 + dy), (x + 3 * sign, -247 + dy)]
				svg.curve(points, "#FFFFFF", 11)
				svg.curve(points, "#5F93C9", 6)
	elif name == "surprise":
		for a, b in (((-138, -372), (-158, -400)), ((-118, -390), (-128, -424)), ((-150, -350), (-182, -362))):
			svg.line([a, b], "#FFFFFF", 14)
			svg.line([a, b], "#E58F35", 8)
	elif name == "gloom":
		for x in (-70, -46, -22):
			svg.line([(x, -350), (x, -316)], "#5A5F93", 6, 0.75)
	svg.save(f"characters/faces/effects/{name}.svg")


def faces():
	for name, shape in SHAPES.items():
		if not shape.get("solid"):
			eye_white(name)
		eye_iris(name)
		eye_lines(name)
	for name in ("closed", "joy", "squeeze"):
		closed_eyes(name)
	for name in MOUTHS:
		mouth(name)
	for name in ("soft", "raised", "worried", "firm"):
		brows(name)
	blush("warm", "#F4677A", 0.75)
	blush("cold", "#5E94EC", 0.85)
	for name in ("sweat", "tear", "zzz", "shiver", "surprise", "gloom"):
		effect(name)
