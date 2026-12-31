import re

from svg import ellipse_d, smooth_d
from characters import canvas, SHADOW

FACE_INK = "#2C1218"

CENTRE = 8
EYE_GAP = 59
EYE_Y = -231
MOUTH = (CENTRE + 1, -188)
MOUTH_SIZE = 1.25
BROW_Y = -281
EYE_SIDES = (-1, 1)


ROUND = ((-1.0, 0.0), (-0.74, -0.72), (0.0, -1.0), (0.74, -0.72), (1.0, 0.0), (0.74, 0.72), (0.0, 1.0), (-0.74, 0.72))
ALMOND = ((-1.06, 0.14), (-0.66, -0.7), (0.06, -1.0), (0.72, -0.72), (1.1, -0.18), (0.68, 0.7), (0.0, 1.0), (-0.66, 0.72))
DROOPY = ((-0.98, -0.5), (-0.56, -1.0), (0.08, -0.86), (0.76, -0.34), (1.16, 0.38), (0.82, 0.84), (0.02, 1.0), (-0.8, 0.56))
SHARP = ((-1.02, 0.1), (-0.76, -0.66), (-0.02, -0.98), (0.66, -0.84), (1.2, -0.5), (0.86, 0.46), (0.08, 1.0), (-0.68, 0.74))
LEVEL = ((-1.08, -0.42), (-0.7, -0.74), (0.0, -0.8), (0.7, -0.74), (1.1, -0.42), (0.82, 0.64), (0.0, 1.0), (-0.82, 0.64))
CALM = ((-1.02, -0.34), (-0.62, -0.92), (0.0, -1.0), (0.62, -0.92), (1.02, -0.34), (0.8, 0.66), (0.0, 1.0), (-0.8, 0.66))

SHAPES = {
	"round": {"rx": 27, "top": 30, "bottom": 30, "outline": ROUND, "lash": "flick", "lid": 6.5, "pupil": (0.42, 0.42), "glints": "classic"},
	"tall": {"rx": 19, "top": 34, "bottom": 32, "outline": ROUND, "lash": "flick", "lid": 6.5, "pupil": (0.42, 0.48), "glints": "stacked"},
	"almond": {"rx": 28, "top": 23, "bottom": 23, "outline": ALMOND, "lash": "tip", "lid": 6.5, "pupil": (0.34, 0.54), "glints": "classic"},
	"droopy": {"rx": 26, "top": 29, "bottom": 27, "outline": DROOPY, "lash": "drop", "lid": 8.5, "pupil": (0.44, 0.42), "glints": "low"},
	"sharp": {"rx": 24, "top": 26, "bottom": 25, "outline": SHARP, "lash": "wing", "lid": 7.5, "pupil": (0.26, 0.56), "glints": "single"},
	"calm": {"rx": 28, "top": 28, "bottom": 27, "outline": LEVEL, "lash": "level", "lid": 8.5, "pupil": (0.4, 0.42), "glints": "calm"},
	"lashed": {"rx": 24, "top": 29, "bottom": 28, "outline": ROUND, "lash": "three", "lid": 6.5, "pupil": (0.4, 0.42), "glints": "classic", "ring": True},
	"starry": {"rx": 26, "top": 32, "bottom": 30, "outline": ROUND, "lash": "flick", "lid": 6.5, "pupil": (0.38, 0.4), "glints": "star"},
	"button": {"rx": 17, "top": 22, "bottom": 22, "outline": ROUND, "lash": "none", "lid": 5.5, "pupil": (0.62, 0.62), "glints": "single"},
	"wide": {"rx": 26, "top": 32, "bottom": 32, "outline": ROUND, "lash": "none", "lid": 5.5, "pupil": (0.26, 0.26), "glints": "classic", "ring": True},
	"half": {"rx": 25, "top": 8, "bottom": 27, "outline": CALM, "lash": "flick", "lid": 8, "pupil": (0.4, 0.42), "glints": "calm"},
	"teary": {"rx": 24, "top": 27, "bottom": 30, "outline": DROOPY, "lash": "drop", "lid": 6.5, "pupil": (0.42, 0.42), "glints": "wet"},
}


EYE_SIZE = 1.17


def face_canvas():
	return canvas()


def accented(svg, offset, grow=3):
	layer = face_canvas()
	layer.defs, layer.clips = list(svg.defs), svg.clips
	layer.group(f"translate(0 {offset})")
	white = [re.sub(r'(fill|stroke)="#[0-9A-Fa-f]{6}"', r'\1="#FFFFFF"', item) for item in svg.items]
	layer.items += [re.sub(r'stroke-width="([0-9.]+)"', lambda found: f'stroke-width="{float(found[1]) + grow:g}"', item) for item in white]
	layer.end()
	return layer


def eye_centre(sign):
	return (CENTRE + EYE_GAP * sign + (2 if sign > 0 else 0), EYE_Y)


def eye_scale(sign):
	return 0.94 if sign > 0 else 1.0


def sized(name):
	shape = dict(SHAPES[name])
	for key in ("rx", "top", "bottom"):
		shape[key] *= EYE_SIZE
	return shape


def anchors(shape, sign):
	cx, cy = eye_centre(sign)
	rx = shape["rx"] * eye_scale(sign)

	def at(u, v):
		return (cx + u * rx * sign, cy + v * (shape["top"] if v < 0 else shape["bottom"]))

	return [at(u, v) for u, v in shape["outline"]], at


def eye_path(shape, sign):
	points, _ = anchors(shape, sign)
	return smooth_d(points, True, 0.95)


def eye_iris(name):
	shape = sized(name)
	svg = face_canvas()
	paint = svg.gradient([(0, "#4A4A4A"), (0.34, "#787878"), (0.62, "#C9C9C9"), (1, "#FFFFFF")])
	for sign in EYE_SIDES:
		d = eye_path(shape, sign)
		cx, cy = eye_centre(sign)
		svg.path(d, paint)
		svg.clip(d)
		svg.curve([(cx - shape["rx"] * 0.5, cy + shape["bottom"] * 0.58), (cx, cy + shape["bottom"] * 0.78), (cx + shape["rx"] * 0.5, cy + shape["bottom"] * 0.58)], "#FFFFFF", 7)
		svg.end()
		if shape.get("ring"):
			svg.clip(d)
			svg.ellipse(cx, cy + 2, shape["rx"] * 0.68, shape["bottom"] * 0.7, "none", "#8C8C8C", 4)
			svg.end()
	svg.save(f"characters/faces/eyes/{name}_iris.svg")


def glints(svg, shape, sign):
	cx, cy = eye_centre(sign)
	rx, top, bottom = shape["rx"], max(shape["top"], 14), shape["bottom"]
	kind = shape["glints"]
	left, right = cx - rx * 0.36, cx + rx * 0.36
	if kind == "classic":
		svg.ellipse(left, cy - top * 0.34, 7.5, 9, "#FFFFFF")
		svg.circle(right, cy + bottom * 0.4, 3.8, "#FFFFFF")
	elif kind == "stacked":
		svg.ellipse(left, cy - top * 0.36, 6.5, 10, "#FFFFFF")
		svg.circle(left + 3, cy + bottom * 0.04, 3.2, "#FFFFFF")
	elif kind == "low":
		svg.ellipse(left, cy - top * 0.3, 7, 8, "#FFFFFF")
		svg.circle(right - 3, cy + bottom * 0.46, 3.6, "#FFFFFF")
		svg.circle(right + 6, cy + bottom * 0.24, 2.4, "#FFFFFF")
	elif kind == "single":
		svg.ellipse(left, cy - top * 0.3, 6, 7, "#FFFFFF")
	elif kind == "calm":
		svg.ellipse(left, cy + bottom * 0.02, 7.5, 5, "#FFFFFF")
		svg.circle(right, cy + bottom * 0.44, 3, "#FFFFFF")
	elif kind == "star":
		svg.path(star_d(left + 1, cy - top * 0.3, 12.5), "#FFFFFF")
		svg.path(star_d(right, cy + bottom * 0.36, 7), "#FFFFFF")
	elif kind == "wet":
		svg.ellipse(left, cy - top * 0.26, 8, 9, "#FFFFFF")
		svg.circle(right, cy + bottom * 0.34, 5.2, "#FFFFFF")
		svg.circle(left + 2, cy + bottom * 0.54, 3, "#FFFFFF")


def lid_line(svg, shape, sign):
	points, at = anchors(shape, sign)
	upper = [(x, y - 0.5) for x, y in points[:5]]
	svg.curve(upper, FACE_INK, shape["lid"])
	svg.curve(upper[1:4], FACE_INK, shape["lid"] + 2)
	outer = shape["outline"][4]
	tip_u, tip_v = outer[0], outer[1]
	kind = shape["lash"]
	if kind == "flick":
		svg.line([at(tip_u * 0.92, tip_v - 0.16), at(tip_u + 0.2, tip_v - 0.34)], FACE_INK, 5.5)
	elif kind == "tip":
		svg.line([at(tip_u * 0.9, tip_v - 0.08), at(tip_u + 0.14, tip_v - 0.08)], FACE_INK, 5)
	elif kind == "wing":
		svg.path(f"M{at(0.6, -0.86)[0]:.1f} {at(0.6, -0.86)[1]:.1f} L{at(1.42, -0.74)[0]:.1f} {at(1.42, -0.74)[1]:.1f} L{at(1.08, -0.3)[0]:.1f} {at(1.08, -0.3)[1]:.1f} Z", FACE_INK, FACE_INK, 3)
	elif kind == "drop":
		svg.line([at(tip_u * 0.96, tip_v - 0.1), at(tip_u + 0.24, tip_v + 0.2)], FACE_INK, 7.5)
	elif kind == "level":
		svg.line([at(tip_u * 0.9, tip_v), at(tip_u + 0.34, tip_v - 0.04)], FACE_INK, 6.5)
		svg.curve([at(-0.6, -1.14), at(0.0, -1.24), at(0.6, -1.14)], FACE_INK, 4)
	elif kind == "three":
		for u, v, du, dv in ((0.9, -0.46, 1.34, -0.68), (0.66, -0.8, 0.98, -1.18), (0.3, -0.96, 0.44, -1.4)):
			svg.line([at(u, v), at(du, dv)], FACE_INK, 5.5)


def eye_crease(name):
	shape = sized(name)
	svg = face_canvas()
	for sign in EYE_SIDES:
		points, _ = anchors(shape, sign)
		svg.curve([(x, y - 9) for x, y in points[1:4]], "#FFFFFF", 5)
	svg.save(f"characters/faces/eyes/{name}_accent.svg")


def eye_lines(name):
	shape = sized(name)
	svg = face_canvas()
	for sign in EYE_SIDES:
		d = eye_path(shape, sign)
		cx, cy = eye_centre(sign)
		points, _ = anchors(shape, sign)
		pupil_x, pupil_y = shape["pupil"]
		svg.clip(d)
		svg.ellipse(cx, cy - shape["top"] * 0.92, shape["rx"] * 1.5, shape["top"] * 0.66, "#1E0E1C", opacity=0.42)
		svg.ellipse(cx, cy + 1, shape["rx"] * pupil_x, shape["bottom"] * pupil_y, "#1E0E1C", opacity=0.78)
		svg.end()
		svg.curve(points[4:] + points[:1], FACE_INK, 3, 0.75)
		glints(svg, shape, sign)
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
		if name == "closed":
			svg.curve([(cx - 23, cy), (cx, cy + 12), (cx + 23, cy)], FACE_INK, 8.5)
			svg.line([(cx + 20 * sign, cy + 4), (cx + 29 * sign, cy + 9)], FACE_INK, 5.5)
		elif name == "joy":
			svg.curve([(cx - 23, cy + 8), (cx, cy - 12), (cx + 23, cy + 8)], FACE_INK, 9)
			svg.line([(cx + 21 * sign, cy + 5), (cx + 30 * sign, cy + 2)], FACE_INK, 5.5)
		else:
			svg.line([(cx + 20 * sign, cy - 14), (cx - 15 * sign, cy), (cx + 20 * sign, cy + 13)], FACE_INK, 8)
	svg.save(f"characters/faces/eyes/{name}_lines.svg")
	accented(svg, 6).save(f"characters/faces/eyes/{name}_accent.svg")


def open_mouth(svg, d, tongue_box, teeth=None):
	svg.path(d, "#93324A", FACE_INK, 4.5)
	svg.clip(d)
	svg.ellipse(*tongue_box, "#F4868F")
	if teeth:
		svg.path(teeth, "#FFF9F2")
	svg.end()
	svg.path(d, "none", FACE_INK, 4.5)


def mouth(name):
	x, y = MOUTH
	svg = face_canvas()
	svg.group(f"translate({x} {y}) scale({MOUTH_SIZE}) translate({-x} {-y})")
	if name == "smile":
		svg.curve([(x - 11, y - 3), (x, y + 4), (x + 11, y - 3)], FACE_INK, 5.5)
	elif name == "cat":
		svg.curve([(x - 15, y - 4), (x - 8, y + 3), (x, y - 3)], FACE_INK, 5)
		svg.curve([(x, y - 3), (x + 8, y + 3), (x + 15, y - 4)], FACE_INK, 5)
	elif name == "dot":
		svg.line([(x - 4, y), (x + 4, y)], FACE_INK, 6)
	elif name == "parted":
		d = f"M{x - 10} {y - 4} Q{x} {y - 7} {x + 10} {y - 4} Q{x + 8} {y + 10} {x} {y + 10} Q{x - 8} {y + 10} {x - 10} {y - 4} Z"
		open_mouth(svg, d, (x, y + 10, 8, 5))
	elif name == "pout":
		svg.ellipse(x, y + 1, 8, 6.5, "#E8707E", FACE_INK, 4)
		svg.ellipse(x - 2, y - 1, 2.6, 2, "#FFD5D8")
	elif name == "smirk":
		svg.curve([(x - 12, y + 1), (x + 2, y + 3), (x + 13, y - 6)], FACE_INK, 5.5)
	elif name == "grin":
		d = f"M{x - 17} {y - 5} Q{x} {y - 2} {x + 17} {y - 5} Q{x + 13} {y + 15} {x} {y + 15} Q{x - 13} {y + 15} {x - 17} {y - 5} Z"
		open_mouth(svg, d, (x, y + 15, 13, 8), f"M{x - 20} {y - 8} H{x + 20} V{y + 1} Q{x} {y + 3} {x - 20} {y + 1} Z")
	elif name == "tongue":
		svg.path(f"M{x - 2} {y} Q{x - 1} {y + 13} {x + 7} {y + 12} Q{x + 14} {y + 10} {x + 12} {y - 1} Z", "#F4868F", FACE_INK, 4)
		svg.curve([(x - 13, y - 4), (x, y + 1), (x + 13, y - 4)], FACE_INK, 5.5)
	elif name == "tooth":
		svg.path(f"M{x + 1} {y} h9 v7 q-4.5 3 -9 0 Z", "#FFF9F2", FACE_INK, 3.5)
		svg.curve([(x - 13, y - 5), (x, y + 1), (x + 13, y - 5)], FACE_INK, 5.5)
	elif name == "wavy":
		svg.curve([(x - 12, y), (x - 6, y - 2), (x, y), (x + 6, y - 2), (x + 12, y)], FACE_INK, 4.5)
	elif name == "beam":
		d = f"M{x - 20} {y - 7} Q{x} {y - 4} {x + 20} {y - 7} Q{x + 17} {y + 18} {x} {y + 19} Q{x - 17} {y + 18} {x - 20} {y - 7} Z"
		open_mouth(svg, d, (x, y + 19, 15, 10))
	elif name == "frown":
		svg.curve([(x - 10, y + 5), (x, y - 2), (x + 10, y + 5)], FACE_INK, 5.5)
	elif name == "gasp":
		open_mouth(svg, ellipse_d(x, y + 2, 9, 12), (x, y + 14, 8, 6))
	elif name == "snore":
		open_mouth(svg, ellipse_d(x + 2, y + 2, 6.5, 7.5), (x + 2, y + 10, 6, 4))
	elif name == "chatter":
		d = smooth_d([(x - 15, y - 2), (x - 6, y - 6), (x + 6, y - 2), (x + 15, y - 6), (x + 13, y + 7), (x, y + 9), (x - 13, y + 7)], True, 0.6)
		svg.path(d, "#FFF9F2", FACE_INK, 4.5)
		svg.line([(x - 12, y + 2), (x + 12, y + 1)], FACE_INK, 2.5)
	elif name == "grit":
		d = f"M{x - 14} {y - 5} Q{x} {y - 8} {x + 14} {y - 5} Q{x + 15} {y + 7} {x + 9} {y + 8} Q{x} {y + 6} {x - 9} {y + 8} Q{x - 15} {y + 7} {x - 14} {y - 5} Z"
		svg.path(d, "#FFF9F2", FACE_INK, 4.5)
		svg.line([(x - 12, y + 1), (x + 12, y + 1)], FACE_INK, 2.5)
	elif name == "drool":
		d = f"M{x - 12} {y - 4} Q{x} {y - 6} {x + 12} {y - 4} Q{x + 9} {y + 11} {x} {y + 11} Q{x - 9} {y + 11} {x - 12} {y - 4} Z"
		open_mouth(svg, d, (x, y + 11, 9, 6))
		svg.path(f"M{x + 9} {y + 1} q8 10 3 15 q-8 3 -8 -5 q1 -6 5 -10 Z", "#BFE4FF", "#4E7FA8", 3)
	svg.end()
	svg.save(f"characters/faces/mouths/{name}.svg")
	accented(svg, 4.5).save(f"characters/faces/mouths/{name}_accent.svg")


MOUTHS = (
	"smile", "cat", "dot", "parted", "pout", "smirk", "grin", "tongue", "tooth", "wavy", "beam",
	"frown", "gasp", "snore", "chatter", "grit", "drool",
)


def brows(name):
	ink = "#FFFFFF"
	svg = face_canvas()
	for sign in EYE_SIDES:
		cx = eye_centre(sign)[0]
		inner, outer = cx - 17 * sign, cx + 17 * sign
		if name == "raised":
			points = [(inner, BROW_Y - 8), (cx, BROW_Y - 16), (outer, BROW_Y - 8)]
		elif name == "worried":
			points = [(inner, BROW_Y - 12), (cx, BROW_Y - 6), (outer, BROW_Y + 2)]
		elif name == "soft":
			points = [(inner, BROW_Y - 1), (cx, BROW_Y - 5), (outer, BROW_Y)]
		elif name == "keen":
			points = [(inner, BROW_Y), (cx, BROW_Y - 6), (outer, BROW_Y - 5)]
		svg.curve(points, ink, 6.5)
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
		eye_iris(name)
		eye_lines(name)
		eye_crease(name)
	for name in ("closed", "joy", "squeeze"):
		closed_eyes(name)
	for name in MOUTHS:
		mouth(name)
	for name in ("soft", "raised", "worried", "keen"):
		brows(name)
	blush("warm", "#F4677A", 0.75)
	blush("cold", "#5E94EC", 0.85)
	for name in ("sweat", "tear", "zzz", "shiver", "surprise", "gloom"):
		effect(name)
