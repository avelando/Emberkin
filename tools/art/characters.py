import math

from svg import Svg, capsule_d, ellipse_d, poly_d, smooth_d

VIEWS = ("front", "back")

SKIN = ("#FFF4EA", "#EFD8CC", "#A8857A")
HAIR = ("#DCD3CF", "#B5A7A4", "#776260", "#FFFFFF")
LINE = 4
WEIGHT = (1.7, 2.8)
SHADOW = "#6B2F45"


def canvas():
	svg = Svg(-192, -448, 384, 480, 0.75)
	svg.weight = WEIGHT
	return svg


def mirrored(points, sign):
	return [(x * sign, y) for x, y in points]


def side(view):
	return 1 if view == "front" else -1


def limb_points(view):
	s = side(view)
	return {
		"arm_near": ((-37 * s, -153), (-64 * s, -106)),
		"arm_far": ((35 * s, -155), (61 * s, -110)),
		"leg_near": ((-23 * s, -84), (-26 * s, -22)),
		"leg_far": ((21 * s, -86), (26 * s, -25)),
	}


def toward(p0, p1, t):
	return (p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t)


def limb(svg, p0, p1, r0, r1, fill, shade, line):
	d = capsule_d(p0, p1, r0, r1)
	offset = capsule_d((p0[0] + r0 * 1.15, p0[1]), (p1[0] + r1 * 1.15, p1[1]), r0, r1)
	svg.shaded(d, fill, line, LINE, [(offset, shade)])


def open_outline(p0, p1, r0, r1, start):
	angle = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
	nx, ny = -math.sin(angle), math.cos(angle)
	a = toward((p0[0] + nx * r0, p0[1] + ny * r0), (p1[0] + nx * r1, p1[1] + ny * r1), start)
	b = (p1[0] + nx * r1, p1[1] + ny * r1)
	c = (p1[0] - nx * r1, p1[1] - ny * r1)
	d = toward((p0[0] - nx * r0, p0[1] - ny * r0), c, start)
	return (
		f"M{a[0]:.2f} {a[1]:.2f} L{b[0]:.2f} {b[1]:.2f} A{r1} {r1} 0 0 0 {c[0]:.2f} {c[1]:.2f} L{d[0]:.2f} {d[1]:.2f}"
	)


def soft_limb(svg, p0, p1, r0, r1, fill, shade, line, start=0.34):
	d = capsule_d(p0, p1, r0, r1)
	offset = capsule_d((p0[0] + r0 * 1.2, p0[1]), (p1[0] + r1 * 1.2, p1[1]), r0, r1)
	outline = open_outline(p0, p1, r0, r1, start)
	svg.under(outline, line, LINE, False)
	svg.path(d, fill)
	svg.clip(d)
	svg.path(offset, shade)
	svg.end()
	svg.path(outline, "none", line, LINE)


def mitten(svg, x, y, sign, fill, shade, line):
	hand = ellipse_d(x, y, 17, 16.5)
	thumb = ellipse_d(x + 13 * sign, y - 4, 7.5, 9)
	svg.union([hand, thumb], fill, line, LINE)
	svg.clip(hand)
	svg.path(ellipse_d(x + 13, y + 9, 17, 16), shade)
	svg.end()
	svg.curve([(x + 8 * sign, y - 9), (x + 10 * sign, y - 1), (x + 8 * sign, y + 3)], line, 2.6)


def foot_d(view, x, y, grow=0.0):
	s = side(view)
	if view == "front":
		points = [(x - 20, y - 17), (x + 1, y - 23), (x + 22, y - 16), (x + 31, y - 3), (x + 21, y + 7), (x - 12, y + 7), (x - 23, y - 3)]
	else:
		points = [(x + 20, y - 15), (x + 6, y - 23), (x - 14, y - 20), (x - 19, y - 5), (x - 8, y + 5), (x + 16, y + 5), (x + 24, y - 3)]
	if grow:
		cx = sum(p[0] for p in points) / len(points)
		cy = sum(p[1] for p in points) / len(points)
		points = [(cx + (px - cx) * (1 + grow), cy + (py - cy) * (1 + grow)) for px, py in points]
	return smooth_d(points)


def leg_foot(view, part):
	p0, p1 = limb_points(view)[part]
	return (p1[0], -6 if part == "leg_near" else -9)


def body_parts(view):
	s = side(view)
	for part, sign in (("arm_near", -s), ("arm_far", s)):
		p0, p1 = limb_points(view)[part]
		svg = canvas()
		soft_limb(svg, p0, p1, 17, 15, SKIN[0], SKIN[1], SKIN[2])
		mitten(svg, p1[0], p1[1] + 4, -sign, SKIN[0], SKIN[1], SKIN[2])
		svg.save(f"characters/{view}/{part}.svg")
	for part in ("leg_near", "leg_far"):
		p0, p1 = limb_points(view)[part]
		fx, fy = leg_foot(view, part)
		svg = canvas()
		svg.union([capsule_d(p0, p1, 20, 17), foot_d(view, fx, fy)], SKIN[0], SKIN[2], LINE)
		svg.save(f"characters/{view}/{part}.svg")
	svg = canvas()
	svg.shaded(torso_d(view), SKIN[0], SKIN[2], LINE, [(torso_shade(view), SKIN[1])])
	chin_shadow(svg, torso_d(view))
	svg.save(f"characters/{view}/torso.svg")
	head(view)


def chin_shadow(svg, d):
	svg.clip(d)
	svg.path(ellipse_d(4, -182, 78, 30), SHADOW, opacity=0.2)
	svg.end()


def torso_points(view, grow=0.0, hem=-70, flare=0.0):
	s = side(view)
	base = [
		(-24, -196), (24, -196), (40 + grow, -168), (48 + grow + flare * 0.3, -130), (58 + grow + flare, -98),
		(52 + grow + flare, hem - 4), (30, hem + 8), (0, hem + 11), (-30, hem + 8), (-52 - grow - flare, hem - 4),
		(-59 - grow - flare, -98), (-49 - grow - flare * 0.3, -132), (-42 - grow, -168),
	]
	return mirrored(base, s)


def torso_d(view, grow=0.0, hem=-70, flare=0.0):
	return smooth_d(torso_points(view, grow, hem, flare), True, 0.95)


def torso_shade(view):
	return smooth_d([(30, -210), (90, -200), (90, -40), (-10, -40), (16, -72), (38, -98), (34, -146)])


def head_points(view):
	s = side(view)
	base = [
		(2, -378), (62, -366), (99, -328), (106, -278), (112, -234), (98, -202), (62, -183), (10, -175),
		(-40, -179), (-84, -195), (-107, -228), (-101, -278), (-93, -328), (-56, -367),
	]
	return mirrored(base, s)


def head(view):
	s = side(view)
	svg = canvas()
	d = smooth_d(head_points(view))
	shade = smooth_d([(90, -360), (140, -300), (140, -140), (-60, -140), (-4, -184), (56, -196), (90, -234), (94, -300)])
	svg.shaded(d, SKIN[0], SKIN[2], LINE, [(shade, SKIN[1])])
	ex = -92 * s
	svg.ellipse(ex, -241, 12, 17, SKIN[0], SKIN[2], LINE)
	svg.curve([(ex + 3 * s, -247), (ex - 3 * s, -240), (ex + 2 * s, -234)], SKIN[2], 3.5)
	svg.save(f"characters/{view}/head.svg")


EYE = "#3F2638"
IRIS = "#9A5A4E"
BLUSH = "#F4707A"
EYES = (-20, 60)
EYE_Y = -241
INK_SOFT = "#8A5E58"


def face_canvas():
	svg = Svg(-192, -448, 384, 480, 0.75)
	return svg


def eye(svg, x, y):
	svg.ellipse(x, y, 15.5, 22, EYE)
	d = ellipse_d(x, y, 15.5, 22)
	svg.clip(d)
	svg.glow(x, y + 17, 17, 15, "#D98A6A", 1.0)
	svg.end()
	svg.ellipse(x, y - 1, 7.5, 11, "#24121F")
	svg.ellipse(x - 5, y - 9, 6.5, 8, "#FFFFFF")
	svg.circle(x + 6, y + 9, 3.6, "#FFFFFF", opacity=0.9)
	sign = -1 if x < 20 else 1
	svg.curve([(x - 16, y - 11), (x, y - 23), (x + 16, y - 11)], EYE, 6.5)
	svg.line([(x + 15 * sign, y - 12), (x + 22 * sign, y - 17)], EYE, 4.5)


def blush(svg, color, opacity):
	svg.glow(-53, -209, 30, 19, color, opacity)
	svg.glow(91, -209, 22, 17, color, opacity)
	for x in (-62, -52, -42):
		svg.line([(x + 4, -215), (x, -206)], color, 3, 0.55)


def brows(svg, lift, tilt):
	svg.curve([(-33, -279 + tilt - lift), (-20, -284 - lift), (-8, -281 - tilt - lift)], INK_SOFT, 5)
	svg.curve([(50, -281 - tilt - lift), (62, -284 - lift), (73, -279 + tilt - lift)], INK_SOFT, 5)


def nose(svg):
	svg.curve([(22, -224), (27, -221), (31, -224)], "#C9806F", 4)


def face_neutral():
	svg = face_canvas()
	blush(svg, BLUSH, 0.7)
	brows(svg, 0, 0)
	for x in EYES:
		eye(svg, x, EYE_Y)
	nose(svg)
	svg.curve([(9, -210), (16, -204), (23, -208), (30, -204), (37, -210)], EYE, 4.5)
	return svg


def face_happy():
	svg = face_canvas()
	blush(svg, BLUSH, 0.85)
	brows(svg, 5, 0)
	for x in EYES:
		svg.curve([(x - 16, -235), (x, -253), (x + 16, -235)], EYE, 8.5)
	nose(svg)
	mouth = "M6 -213 Q23 -215 42 -213 Q40 -188 24 -188 Q8 -189 6 -213 Z"
	svg.path(mouth, "#8E3048", EYE, 4)
	svg.clip(mouth)
	svg.ellipse(25, -189, 14, 9, "#F2848C")
	svg.path("M6 -214 H42 V-208 H6 Z", "#FFF8F0")
	svg.end()
	return svg


def face_closed():
	svg = face_canvas()
	blush(svg, BLUSH, 0.7)
	brows(svg, -2, 0)
	for x in EYES:
		svg.curve([(x - 16, -241), (x, -229), (x + 16, -241)], EYE, 7.5)
		sign = -1 if x < 20 else 1
		svg.line([(x + 14 * sign, -238), (x + 21 * sign, -233)], EYE, 4.5)
	nose(svg)
	svg.ellipse(24, -204, 7, 7, "#8E3048", EYE, 3.5)
	return svg


def face_cold():
	svg = face_canvas()
	blush(svg, "#6FA0EA", 0.9)
	brows(svg, 1, -7)
	svg.curve([(-33, -251), (-13, -240), (-31, -229)], EYE, 7)
	svg.curve([(73, -251), (53, -240), (71, -229)], EYE, 7)
	nose(svg)
	svg.line([(7, -202), (15, -210), (23, -202), (31, -210), (39, -202)], EYE, 4.5)
	return svg


def faces():
	for name, build in (("neutral", face_neutral), ("happy", face_happy), ("closed", face_closed), ("cold", face_cold)):
		build().save(f"characters/faces/{name}.svg")


def hair_fill(svg):
	return svg.gradient([(0, "#EDE7E3"), (0.45, HAIR[0]), (1, "#BCAFAC")])


def lock(svg, points, tension=1.0):
	svg.blob(points, hair_fill(svg), HAIR[2], LINE, tension=tension)


HAIR_FRAME = "translate(3 -276) scale(1.06 1.045) translate(-3 278)"


def forehead_shadow(svg, d):
	svg.clip(smooth_d(head_points("front")))
	svg.group("translate(0 13)")
	svg.group(HAIR_FRAME)
	svg.path(d, SHADOW, opacity=0.2)
	svg.end()
	svg.end()
	svg.end()


def shine(svg, points):
	svg.curve(points, HAIR[3], 12, 0.95)
	x, y = points[-1]
	svg.curve([(x + 14, y - 1), (x + 20, y), (x + 25, y + 2)], HAIR[3], 10, 0.95)


def strand(svg, points):
	svg.curve(points, HAIR[1], 6)


FRINGE_SHORT = (
	"M-97 -250 C-112 -340 -66 -390 4 -390 C74 -390 116 -346 106 -270 "
	"C96 -288 90 -300 86 -316 C78 -302 66 -296 50 -298 C58 -308 60 -316 60 -324 "
	"C40 -302 10 -294 -22 -298 C-12 -306 -8 -314 -8 -322 C-24 -308 -42 -298 -62 -296 "
	"C-60 -276 -66 -256 -78 -244 C-82 -256 -84 -262 -88 -262 C-88 -254 -92 -250 -97 -250 Z"
)
FRINGE_BOB = (
	"M-104 -214 C-124 -330 -78 -392 4 -392 C82 -392 124 -334 112 -226 "
	"C104 -218 94 -216 88 -222 C98 -256 96 -290 82 -312 C60 -294 30 -298 14 -318 "
	"C-6 -296 -38 -292 -58 -302 C-70 -276 -66 -244 -54 -214 C-70 -200 -90 -200 -104 -214 Z"
)
FRINGE_TAILS = (
	"M-97 -252 C-112 -338 -68 -390 4 -390 C74 -390 114 -344 104 -262 "
	"C94 -278 88 -294 84 -308 C60 -298 34 -310 22 -340 C8 -312 -30 -292 -66 -294 "
	"C-70 -278 -74 -262 -84 -248 C-86 -258 -92 -256 -97 -252 Z"
)


def hair_front_view(style):
	behind = canvas()
	front = canvas()
	fringe = {"short": FRINGE_SHORT, "bob": FRINGE_BOB, "tails": FRINGE_TAILS}[style]
	forehead_shadow(front, fringe)
	behind.group(HAIR_FRAME)
	front.group(HAIR_FRAME)
	if style == "short":
		lock(behind, [(-100, -300), (-30, -384), (70, -376), (112, -300), (108, -232), (86, -214), (60, -250), (-60, -250), (-84, -212), (-106, -240)])
		front.shaded(FRINGE_SHORT, hair_fill(front), HAIR[2], LINE, [(smooth_d([(60, -400), (130, -360), (130, -240), (92, -270), (88, -340)]), HAIR[1])])
		front.path("M-6 -386 C-4 -408 18 -414 34 -404 C20 -402 12 -396 14 -386", HAIR[0], HAIR[2], LINE)
		shine(front, [(-66, -340), (-42, -364), (-10, -374)])
		strand(front, [(20, -360), (40, -336), (58, -326)])
	elif style == "bob":
		lock(behind, [(0, -392), (82, -368), (116, -300), (118, -220), (128, -180), (84, -168), (40, -190), (-40, -190), (-88, -166), (-128, -182), (-114, -226), (-112, -304), (-76, -370)])
		front.shaded(FRINGE_BOB, hair_fill(front), HAIR[2], LINE, [(smooth_d([(70, -390), (140, -360), (140, -190), (98, -230), (94, -320)]), HAIR[1])])
		shine(front, [(-74, -334), (-46, -364), (-8, -376)])
		strand(front, [(-84, -300), (-86, -260), (-76, -226)])
		strand(front, [(30, -362), (50, -338), (72, -326)])
		front.path(smooth_d([(56, -352), (70, -368), (84, -354), (98, -362), (96, -340), (80, -340), (66, -336)]), "#FFFFFF", HAIR[2], 4)
	else:
		for sx, tip in ((-1, 0), (1, -4)):
			x = 98 * sx + tip
			lock(behind, [(x - 14 * sx, -316), (x + 26 * sx, -306), (x + 50 * sx, -262), (x + 40 * sx, -212), (x + 52 * sx, -182), (x + 18 * sx, -190), (x + 4 * sx, -228), (x - 6 * sx, -270)])
			strand(behind, [(x + 10 * sx, -292), (x + 30 * sx, -250), (x + 26 * sx, -210)])
		lock(behind, [(-98, -300), (-40, -380), (50, -380), (106, -310), (96, -252), (0, -240), (-92, -252)])
		front.shaded(FRINGE_TAILS, hair_fill(front), HAIR[2], LINE, [(smooth_d([(70, -390), (130, -350), (130, -240), (92, -270), (86, -340)]), HAIR[1])])
		shine(front, [(-70, -336), (-44, -364), (-10, -374)])
		strand(front, [(20, -362), (10, -332), (-14, -312)])
		for x in (-100, 100):
			front.ellipse(x, -302, 13, 17, "#FFFFFF", HAIR[2], LINE)
	behind.end()
	front.end()
	behind.save(f"characters/front/hair_{style}_behind.svg")
	front.save(f"characters/front/hair_{style}_front.svg")


def halo(svg):
	for points in (
		[(-86, -300), (-72, -318), (-52, -326)],
		[(-36, -332), (-16, -336), (2, -335)],
		[(18, -334), (30, -332), (40, -328)],
	):
		svg.curve(points, HAIR[3], 13, 0.8)
	svg.curve([(-82, -276), (-44, -296), (0, -302), (44, -294), (80, -274)], HAIR[1], 5, 0.7)


def locks(svg, tips):
	for x, y, lean in tips:
		svg.curve([(x - lean, y - 62), (x - lean * 0.2, y - 36), (x + lean, y - 8)], HAIR[2], 5, 0.75)
		svg.curve([(x + 16 - lean, y - 56), (x + 15, y - 40), (x + 10 + lean * 0.5, y - 24)], HAIR[1], 8, 0.9)


def hair_back_view(style):
	behind = canvas()
	front = canvas()
	if style == "tails":
		behind.group(HAIR_FRAME)
	front.group(HAIR_FRAME)
	shade = smooth_d([(50, -400), (140, -360), (140, -150), (30, -170), (74, -240), (80, -320)])
	if style == "short":
		cap = smooth_d([(-4, -392), (68, -376), (108, -312), (106, -256), (118, -232), (86, -240), (80, -202), (54, -216), (34, -192), (8, -214), (-16, -196), (-44, -218), (-66, -198), (-76, -234), (-112, -224), (-102, -252), (-112, -308), (-74, -370)])
		front.shaded(cap, hair_fill(front), HAIR[2], LINE, [(shade, HAIR[1])])
		front.path("M6 -388 C4 -414 -20 -420 -38 -406 C-22 -408 -12 -400 -14 -388", HAIR[0], HAIR[2], LINE)
		front.clip(cap)
		locks(front, ((-50, -208, -8), (6, -206, 4), (56, -210, 8)))
		front.end()
		halo(front)
		strand(front, [(-4, -386), (16, -362), (40, -354)])
		strand(front, [(-6, -384), (-26, -362), (-30, -340)])
	elif style == "bob":
		cap = smooth_d([(-4, -394), (80, -372), (116, -304), (116, -244), (128, -208), (112, -188), (84, -196), (48, -184), (0, -180), (-48, -184), (-84, -196), (-112, -188), (-130, -208), (-116, -248), (-116, -306), (-82, -372)])
		front.shaded(cap, hair_fill(front), HAIR[2], LINE, [(shade, HAIR[1])])
		halo(front)
		strand(front, [(-4, -390), (-30, -360), (-40, -336)])
		strand(front, [(-90, -268), (-94, -228), (-112, -200)])
		strand(front, [(92, -266), (96, -228), (112, -200)])
		strand(front, [(-44, -258), (-46, -218), (-58, -194)])
		strand(front, [(42, -258), (46, -218), (60, -194)])
	else:
		cap = smooth_d([(-4, -392), (68, -376), (108, -308), (96, -240), (62, -214), (36, -222), (16, -204), (-4, -236), (-24, -206), (-46, -222), (-72, -212), (-100, -240), (-110, -308), (-74, -372)])
		front.shaded(cap, hair_fill(front), HAIR[2], LINE, [(shade, HAIR[1])])
		halo(front)
		front.curve([(-4, -390), (-12, -320), (-4, -238)], HAIR[2], 5)
		strand(front, [(-20, -356), (-54, -310), (-86, -296)])
		strand(front, [(14, -356), (48, -308), (86, -296)])
		for sx in (-1, 1):
			x = 98 * sx
			lock(behind, [(x - 14 * sx, -296), (x + 28 * sx, -290), (x + 52 * sx, -240), (x + 34 * sx, -194), (x + 52 * sx, -150), (x + 10 * sx, -160), (x - 6 * sx, -206), (x - 14 * sx, -252)])
			strand(behind, [(x + 8 * sx, -270), (x + 28 * sx, -230), (x + 20 * sx, -186)])
			behind.curve([(x + 8 * sx, -268), (x + 28 * sx, -250), (x + 34 * sx, -232)], HAIR[3], 11, 0.75)
			behind.ellipse(x + 4 * sx, -284, 15, 18, "#FFFFFF", HAIR[2], LINE)
	front.end()
	if behind.items:
		behind.end()
		behind.save(f"characters/back/hair_{style}_behind.svg")
	front.save(f"characters/back/hair_{style}_front.svg")
