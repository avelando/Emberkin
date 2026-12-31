from svg import Svg, capsule_d, ellipse_d, poly_d, smooth_d
from characters import canvas, side, limb_points, toward, torso_d, torso_shade, foot_d, leg_foot, chin_shadow, mirrored, INK, LINE, SHADOW

WHITE = "#FFF9F0"
CREAM = ("#FFF3DC", "#E9D5B5")
CORAL = ("#EE9AA2", "#D5717F")
BLUE = ("#74AECD", "#5089AE")
DEEP = ("#4F7FA8", "#3B6488")
RED = ("#E06A52", "#B94C46")
BROWN = ("#A9704A", "#80503A")
TAN = ("#CE915F", "#AB6F47")
STONE = ("#BDB5AE", "#948B94")
EMBER = ("#F4773F", "#CE5634")
HONEY = ("#FFBC54", "#E59538")
LEAF = ("#93CB70", "#66A662")
SAGE = ("#B7D3A8", "#8FB28A")
STRAW = ("#FFDC8A", "#E8B75C")
TEAL = ("#4FA7A0", "#388781")
PLUM = ("#A86CA8", "#85508A")
NAVY = ("#55618F", "#3F486E")
MUSTARD = ("#E9B23F", "#C68C2C")
FOREST = ("#4E8A5C", "#386B47")
COAL = ("#585566", "#403E4E")
SLATE = ("#6F8098", "#536279")
ROPE = ("#E0BC80", "#B08A55")
LILAC = ("#C3A6E0", "#9F82C2")
SKY = ("#BFE3F2", "#94C3DA")
MOSS = ("#8A8F4C", "#6B7038")
ROSE = ("#E5649A", "#BC4678")
FROST = ("#F4F4F4", "#C4C4C4")
FROST_SHADOW = "#555555"


def save(svg, outfit, view, part):
	svg.save(f"characters/outfits/{outfit}/{view}/{part}.svg")


def sleeve_d(view, part, length, puff):
	p0, p1 = limb_points(view)[part]
	return capsule_d(p0, toward(p0, p1, length), 15 + puff, 13 + puff)


def sleeves(view, outfit, colors, length=0.62, puff=2.0, cuff=None, bands=()):
	for part in ("arm_near", "arm_far"):
		p0, p1 = limb_points(view)[part]
		end = toward(p0, p1, length)
		svg = canvas()
		d = sleeve_d(view, part, length, puff)
		svg.path(d, colors[0], INK, LINE)
		svg.clip(d)
		svg.path(capsule_d((p0[0] + 20, p0[1] + 6), (end[0] + 20, end[1] + 6), 16, 15), colors[1])
		for t, color, width in bands:
			x, y = toward(p0, end, t)
			svg.line([(x - 30, y - 16), (x + 30, y + 16)], color, width)
		if cuff:
			dx, dy = end[0] - p0[0], end[1] - p0[1]
			norm = (dx * dx + dy * dy) ** 0.5
			ux, uy = dx / norm, dy / norm
			x, y = end[0] + ux * 6, end[1] + uy * 6
			svg.line([(x + uy * 30, y - ux * 30), (x - uy * 30, y + ux * 30)], INK, 19)
			svg.line([(x + uy * 30, y - ux * 30), (x - uy * 30, y + ux * 30)], cuff[0], 12)
		svg.end()
		svg.path(d, "none", INK, LINE)
		save(svg, outfit, view, part)


def legs(view, outfit, colors, shoe, boot=0.0, sole=None, sock=None, short=False):
	for part in ("leg_near", "leg_far"):
		p0, p1 = limb_points(view)[part]
		fx, fy = leg_foot(view, part)
		svg = canvas()
		if colors:
			length = 0.35 if short else 0.86
			d = capsule_d(p0, toward(p0, p1, length), 20, 18)
			svg.path(d, colors[0], INK, LINE)
			svg.clip(d)
			svg.path(ellipse_d(p0[0] + 26, p0[1] + 30, 18, 54), colors[1])
			svg.end()
		if sock:
			d = capsule_d(toward(p0, p1, 0.55), p1, 18, 17)
			svg.path(d, sock[0], INK, LINE)
			x, y = toward(p0, p1, 0.66)
			svg.line([(x - 16, y), (x + 16, y)], sock[1], 5)
		foot = foot_d(view, fx, fy, 0.08 if boot else 0.02)
		shapes = [foot]
		if boot:
			shapes.insert(0, capsule_d(toward(p0, p1, 1.0 - boot), (p1[0], p1[1] + 5), 20, 19))
		svg.union(shapes, shoe[0], INK, LINE)
		for d in shapes:
			svg.clip(d)
			svg.path(ellipse_d(fx + 34, fy - 8, 24, 44), shoe[1])
			svg.end()
		svg.ellipse(fx - 6, fy - 8, 8, 4.5, "#FFFFFF", opacity=0.34)
		if sole:
			svg.curve([(fx - 17, fy + 4), (fx + 2, fy + 7), (fx + 22, fy + 3)], sole, 5)
		if boot:
			x, y = toward(p0, p1, 1.0 - boot + 0.04)
			svg.curve([(x - 18, y - 2), (x, y + 4), (x + 18, y - 2)], INK, 4.5)
		save(svg, outfit, view, part)


def torso_base(view, colors, grow=3.0, hem=-62, flare=0.0, shadow=SHADOW):
	svg = canvas()
	d = torso_d(view, grow, hem, flare)
	svg.shaded(d, colors[0], INK, LINE, [(torso_shade(view), colors[1])])
	chin_shadow(svg, d, shadow)
	svg.path(d, "none", INK, LINE)
	return svg, d


def finish(svg, d, outfit, view):
	svg.path(d, "none", INK, LINE)
	save(svg, outfit, view, "torso")


def inside(svg, d, shapes):
	svg.clip(d)
	shapes()
	svg.end()


def waistband(svg, d, y, color, width=13):
	svg.clip(d)
	svg.line([(-100, y), (100, y)], INK, width + 7)
	svg.line([(-100, y), (100, y)], color, width)
	svg.end()


def lower_half(svg, d, y, colors):
	svg.clip(d)
	svg.path(f"M-100 {y} L100 {y} L100 -20 L-100 -20 Z", colors[0])
	svg.path(smooth_d([(34, y - 4), (100, y), (100, -20), (20, -20), (40, -70)]), colors[1])
	svg.line([(-100, y), (100, y)], INK, 4.5)
	svg.end()


def collar(svg, view, color, neckline=-152):
	s = side(view)
	if view == "front":
		svg.path(f"M-27 -166 Q-24 {neckline + 8} 2 {neckline + 2} Q{4} -168 -6 -172 Z", color, INK, 4.5)
		svg.path(f"M33 -166 Q30 {neckline + 8} 4 {neckline + 2} Q{2} -168 12 -172 Z", color, INK, 4.5)
	else:
		svg.path(f"M{-30 * s} -166 Q0 {neckline} {30 * s} -166 Z", color, INK, 4.5)


def buttons(svg, ys, color, x=4):
	for y in ys:
		svg.circle(x, y, 5.5, color, INK, 3.5)


def pocket(svg, x, y, w, color):
	svg.path(f"M{x} {y} h{w} l-3 17 q{-(w - 6) / 2} 9 {-(w - 6)} 0 Z", color, INK, 4)


def straps(svg, view, color, bottom=-124):
	s = side(view)
	for x0, x1 in ((-24, -34), (30, 40)):
		points = [(x0 * s, bottom), (x1 * s, -164)]
		svg.line(points, INK, 15)
		svg.line(points, color, 7)


def everyday(view):
	sleeves(view, "everyday", CORAL, 0.6, cuff=CREAM)
	legs(view, "everyday", BROWN, TAN)
	svg, d = torso_base(view, CORAL, 4, -60, 5)
	lower_half(svg, d, -82, CREAM)
	collar(svg, view, CREAM[0])
	if view == "front":
		buttons(svg, (-134, -112), CREAM[0])
	finish(svg, d, "everyday", view)


def sweater(view):
	sleeves(view, "sweater", LEAF, 0.74, 3.0, cuff=SAGE)
	legs(view, "sweater", NAVY, BROWN)
	svg, d = torso_base(view, LEAF, 5, -68)
	svg.clip(d)
	svg.line([(-100, -74), (100, -74)], SAGE[0], 15)
	for x in range(-60, 70, 15):
		svg.line([(x, -82), (x, -64)], LEAF[1], 4)
	for x in range(-60, 72, 24):
		svg.curve([(x - 12, -112), (x, -124), (x + 12, -112)], CREAM[0], 7)
	svg.end()
	svg.curve([(-28, -163), (2, -150), (32, -163)], INK, 16)
	svg.curve([(-28, -163), (2, -150), (32, -163)], SAGE[0], 9)
	finish(svg, d, "sweater", view)


def pinafore(view):
	sleeves(view, "pinafore", CREAM, 0.55, 4.0)
	legs(view, "pinafore", None, BROWN, sock=(WHITE, BLUE[0]))
	svg, d = torso_base(view, CREAM, 4, -58, 8)
	lower_half(svg, d, -116, BLUE)
	straps(svg, view, BLUE[0], -116)
	if view == "front":
		buttons(svg, (-104,), HONEY[0], -20)
		buttons(svg, (-104,), HONEY[0], 26)
		pocket(svg, -6, -98, 24, BLUE[1])
	finish(svg, d, "pinafore", view)


def vest(view):
	sleeves(view, "vest", CREAM, 0.7, 2.0, cuff=CREAM)
	legs(view, "vest", STONE, BROWN, 0.24)
	svg, d = torso_base(view, CREAM, 3, -64)

	def waistcoat():
		if view == "front":
			svg.path("M-90 -180 L-18 -180 L0 -108 L2 -20 L-90 -20 Z", TAN[0], INK, 4.5)
			svg.path("M90 -180 L22 -180 L6 -108 L4 -20 L90 -20 Z", TAN[1], INK, 4.5)
		else:
			svg.path("M-90 -180 H90 V-20 H-90 Z", TAN[0])
			svg.line([(0, -160), (0, -70)], INK, 4)

	inside(svg, d, waistcoat)
	if view == "front":
		buttons(svg, (-96, -76), HONEY[0])
		svg.path("M3 -150 l-13 -9 v18 Z", RED[0], INK, 3.5)
		svg.path("M3 -150 l13 -9 v18 Z", RED[0], INK, 3.5)
		buttons(svg, (-150,), RED[0], 3)
	finish(svg, d, "vest", view)


def smock(view):
	sleeves(view, "smock", HONEY, 0.66, 4.0, cuff=CREAM)
	legs(view, "smock", DEEP, BROWN)
	svg, d = torso_base(view, HONEY, 5, -58, 9)
	svg.clip(d)
	svg.curve([(-70, -136), (0, -124), (70, -136)], INK, 4.5)
	for x in range(-48, 60, 16):
		svg.line([(x, -133), (x, -120)], HONEY[1], 4)
	for x, y in ((-34, -84), (6, -72), (42, -88)):
		for dx, dy in ((0, -6), (6, 0), (0, 6), (-6, 0)):
			svg.circle(x + dx, y + dy, 4.5, WHITE)
		svg.circle(x, y, 3.5, EMBER[0])
	svg.end()
	finish(svg, d, "smock", view)


def stripes(view):
	sleeves(view, "stripes", CREAM, 0.52, 2.0, bands=((0.35, TEAL[0], 9), (0.85, TEAL[0], 9)))
	legs(view, "stripes", TAN, EMBER, short=True, sock=(WHITE, EMBER[0]))
	svg, d = torso_base(view, CREAM, 3, -68)
	svg.clip(d)
	for y in (-138, -112):
		svg.line([(-100, y), (100, y)], TEAL[0], 12)
	svg.end()
	lower_half(svg, d, -88, TAN)
	finish(svg, d, "stripes", view)


def cape(view):
	sleeves(view, "cape", NAVY, 0.72, 2.0, cuff=CREAM)
	legs(view, "cape", STONE, TAN, 0.3)
	svg, d = torso_base(view, NAVY, 3, -62, 4)
	poncho = smooth_d(mirrored([(-28, -176), (28, -176), (60, -140), (76, -102), (38, -108), (2, -94), (-34, -108), (-74, -102), (-58, -140)], side(view)), True, 0.6)
	svg.shaded(poncho, PLUM[0], INK, LINE, [(torso_shade(view), PLUM[1])])
	svg.clip(poncho)
	svg.curve([(-70, -112), (-34, -118), (2, -104), (38, -118), (72, -112)], HONEY[0], 6)
	svg.end()
	if view == "front":
		buttons(svg, (-142,), HONEY[0])
	finish(svg, d, "cape", view)


def farmer(view):
	sleeves(view, "farmer", CREAM, 0.55, cuff=CREAM)
	legs(view, "farmer", BLUE, BROWN, 0.3, "#3E241C")
	svg, d = torso_base(view, CREAM)
	lower_half(svg, d, -108, BLUE)
	straps(svg, view, BLUE[0], -106)
	if view == "front":
		svg.path(poly_d([(-28, -134), (34, -134), (37, -102), (-31, -102)]), BLUE[0], INK, 4.5)
		for x in (-20, 26):
			svg.circle(x, -125, 6, HONEY[0], INK, 3)
		pocket(svg, -10, -114, 26, BLUE[1])
	else:
		pocket(svg, -34, -96, 28, BLUE[1])
	finish(svg, d, "farmer", view)
	straw_hat(view)


def lumberjack(view):
	bands = ((0.3, RED[1], 11), (0.75, RED[1], 11))
	sleeves(view, "lumberjack", RED, 0.76, 4.0, cuff=(RED[1],), bands=bands)
	legs(view, "lumberjack", DEEP, TAN, 0.42, "#6E4330")
	svg, d = torso_base(view, RED, 5)
	svg.clip(d)
	for x in (-52, -20, 20, 52):
		svg.line([(x, -190), (x, -40)], RED[1], 13, 0.85)
	for y in (-136, -104):
		svg.line([(-100, y), (100, y)], RED[1], 13, 0.75)
	svg.end()
	waistband(svg, d, -78, BROWN[0])
	if view == "front":
		collar(svg, view, RED[0])
		svg.line([(3, -148), (3, -86)], INK, 4)
		svg.path("M-9 -88 h24 v20 h-24 Z", HONEY[0], INK, 4)
	finish(svg, d, "lumberjack", view)
	trapper_cap(view)


def builder(view):
	sleeves(view, "builder", STONE, 0.58, cuff=HONEY)
	legs(view, "builder", NAVY, BROWN, 0.34, "#3E241C")
	svg, d = torso_base(view, STONE)
	if view == "front":
		straps(svg, view, TAN[0], -126)
		apron = "M-30 -132 H36 L40 -102 L56 -96 L54 -66 Q4 -52 -50 -66 L-52 -96 L-34 -102 Z"
		svg.shaded(apron, TAN[0], INK, LINE, [(ellipse_d(66, -84, 34, 56), TAN[1])])
		waistband(svg, d, -96, BROWN[0], 11)
		svg.path("M-6 -106 h20 v19 h-20 Z", HONEY[0], INK, 4)
		svg.line([(-32, -118), (-30, -92)], INK, 14)
		svg.line([(-32, -118), (-30, -92)], STONE[0], 7)
		svg.path("M-42 -128 h22 v13 h-22 Z", STONE[1], INK, 4)
		pocket(svg, 24, -90, 26, BROWN[0])
	else:
		for x in (-1, 1):
			svg.line([(34 * x, -164), (-26 * x, -100)], INK, 15)
			svg.line([(34 * x, -164), (-26 * x, -100)], TAN[0], 7)
		waistband(svg, d, -96, BROWN[0], 13)
		pocket(svg, 8, -94, 32, BROWN[0])
	finish(svg, d, "builder", view)
	head_wrap(view)


def tape(svg, points):
	svg.curve(points, INK, 16)
	svg.curve(points, "#FFD45C", 9)
	for index in range(len(points) - 1):
		x, y = toward(points[index], points[index + 1], 0.5)
		svg.line([(x - 4, y), (x + 3, y)], INK, 2.5)


def tailor(view):
	sleeves(view, "tailor", DEEP, 0.72, 4.0, cuff=CREAM)
	legs(view, "tailor", DEEP, BROWN)
	svg, d = torso_base(view, DEEP, 3, -58, 10)
	if view == "front":
		apron = "M-28 -122 H36 Q50 -92 46 -66 Q6 -52 -38 -66 Q-42 -96 -28 -122 Z"
		svg.shaded(apron, CREAM[0], INK, LINE, [(ellipse_d(66, -88, 34, 56), CREAM[1])])
		waistband(svg, d, -118, CORAL[0], 8)
		pocket(svg, -12, -100, 32, CORAL[0])
		tape(svg, [(-30, -164), (-32, -142), (-24, -118), (-30, -96)])
		tape(svg, [(36, -164), (36, -142), (28, -124), (32, -104)])
	else:
		waistband(svg, d, -114, CORAL[0], 9)
		svg.path("M0 -114 L-28 -130 L-26 -98 Z", CORAL[0], INK, 4)
		svg.path("M0 -114 L28 -130 L26 -98 Z", CORAL[0], INK, 4)
		svg.circle(0, -114, 8, CORAL[0], INK, 4)
		tape(svg, [(36, -162), (12, -148), (-12, -148), (-34, -162)])
	finish(svg, d, "tailor", view)


def fisher(view):
	sleeves(view, "fisher", TEAL, 0.74, 4.0, cuff=CREAM)
	legs(view, "fisher", NAVY, ("#F4C542", "#D29E2C"), 0.56, "#8A6A24")
	svg, d = torso_base(view, TEAL, 5, -66, 3)
	lower_half(svg, d, -84, TEAL[::-1])
	if view == "front":
		svg.line([(4, -160), (4, -86)], INK, 4)
		for y in (-134, -110):
			svg.line([(-10, y), (18, y)], INK, 12)
			svg.line([(-10, y), (18, y)], CREAM[0], 6)
		pocket(svg, -38, -102, 26, TEAL[1])
		pocket(svg, 22, -102, 24, TEAL[1])
	svg.curve([(-34, -164), (2, -146), (38, -164)], INK, 17)
	svg.curve([(-34, -164), (2, -146), (38, -164)], CREAM[0], 10)
	finish(svg, d, "fisher", view)
	bucket_hat(view)


def healer(view):
	sleeves(view, "healer", CREAM, 0.76, 6.0, cuff=SAGE)
	legs(view, "healer", None, BROWN, sock=(SAGE[0], CREAM[0]))
	svg, d = torso_base(view, CREAM, 5, -52, 9)
	lower_half(svg, d, -74, SAGE)
	if view == "front":
		svg.line([(-30, -170), (22, -108)], INK, 17)
		svg.line([(-30, -170), (22, -108)], SAGE[0], 10)
		svg.line([(34, -170), (10, -128)], INK, 17)
		svg.line([(34, -170), (10, -128)], SAGE[0], 10)
	waistband(svg, d, -104, LEAF[1], 11)
	if view == "front":
		svg.path("M22 -106 q22 -4 26 20 q2 18 -16 20 q-18 0 -18 -18 q0 -14 8 -22 Z", TAN[0], INK, 4.5)
		svg.path("M30 -96 q14 2 10 18 q-14 0 -10 -18 Z", LEAF[0], INK, 3)
	finish(svg, d, "healer", view)
	kerchief(view)


def entertainer(view):
	sleeves(view, "entertainer", PLUM, 0.7, 6.0, cuff=HONEY, bands=((0.4, HONEY[0], 7),))
	legs(view, "entertainer", None, PLUM, sock=(WHITE, PLUM[0]))
	svg, d = torso_base(view, PLUM, 4, -62, 9)

	def panels():
		for x in (-62, -22, 18, 58):
			svg.path(poly_d([(x, -92), (x + 20, -92), (x + 30, -20), (x - 10, -20)]), HONEY[0])

	inside(svg, d, panels)
	waistband(svg, d, -94, HONEY[0], 9)
	frill = [(-34, -168), (-24, -146), (-8, -154), (2, -138), (14, -154), (30, -146), (40, -168)]
	svg.path(smooth_d(mirrored(frill, side(view)), True, 0.5), WHITE, INK, 4.5)
	if view == "front":
		buttons(svg, (-124, -108), HONEY[0])
	finish(svg, d, "entertainer", view)
	feather_cap(view)


def carpenter(view):
	sleeves(view, "carpenter", MUSTARD, 0.5, 4.0, cuff=CREAM)
	legs(view, "carpenter", TAN, BROWN, 0.22, "#3E241C")
	svg, d = torso_base(view, MUSTARD, 3, -62, 3)
	if view == "front":
		apron = "M-27 -156 H33 L36 -122 L60 -116 L62 -62 Q4 -46 -58 -62 L-56 -116 L-30 -122 Z"
		svg.shaded(apron, FOREST[0], INK, LINE, [(ellipse_d(68, -92, 32, 66), FOREST[1])])
		svg.line([(-24, -152), (-34, -170)], INK, 14)
		svg.line([(-24, -152), (-34, -170)], FOREST[0], 7)
		svg.line([(30, -152), (40, -170)], INK, 14)
		svg.line([(30, -152), (40, -170)], FOREST[0], 7)
		svg.path("M-34 -112 H40 V-84 Q3 -76 -34 -84 Z", FOREST[1], INK, 4.5)
		svg.line([(3, -110), (3, -82)], INK, 3.5)
		for x, color in ((-20, HONEY[0]), (18, STONE[0])):
			svg.line([(x, -110), (x, -130)], INK, 13)
			svg.line([(x, -110), (x, -130)], color, 6)
	else:
		for x in (-1, 1):
			svg.line([(34 * x, -164), (-28 * x, -104)], INK, 15)
			svg.line([(34 * x, -164), (-28 * x, -104)], FOREST[0], 7)
		waistband(svg, d, -100, FOREST[0], 13)
	finish(svg, d, "carpenter", view)
	flat_cap(view, "hat", False)
	flat_cap(view, "winter_hat", True)


def rope(svg, d, s):
	points = [(-46 * s, -170), (-10 * s, -130), (30 * s, -98), (60 * s, -86)]
	svg.clip(d)
	svg.curve(points, INK, 24)
	svg.curve(points, ROPE[0], 15)
	for index in range(len(points) - 1):
		for t in (0.25, 0.75):
			x, y = toward(points[index], points[index + 1], t)
			svg.line([(x - 5 * s, y + 6), (x + 5 * s, y - 6)], ROPE[1], 4.5)
	svg.end()


def trapper_cap(view):
	s = side(view)
	svg = canvas()
	for sign in (-1, 1):
		x = 148 * sign
		flap = smooth_d([(x - 22 * sign, -352), (x + 6 * sign, -408), (x + 30 * sign, -396), (x + 26 * sign, -336), (x, -316)], True, 0.7)
		svg.shaded(flap, CREAM[0], INK, LINE, [(ellipse_d(x + 30, -340, 20, 40), CREAM[1])])
	d = dome_d(view, -462, 150, -336)
	svg.shaded(d, RED[0], INK, LINE, [(ellipse_d(166, -390, 66, 100), RED[1])])
	svg.clip(d)
	for x in (-84, -28, 30, 86):
		svg.line([(x, -480), (x * 1.1, -320)], RED[1], 13, 0.85)
	for y in (-430, -394):
		svg.line([(-190, y), (190, y)], RED[1], 12, 0.75)
	svg.end()
	svg.path(d, "none", INK, LINE)
	ribbon(svg, view, -344, 146, CREAM[0], 36)
	for x in range(-112, 124, 28):
		svg.curve([(x - 8, -354 + abs(x) * 0.12), (x, -346 + abs(x) * 0.12), (x + 8, -354 + abs(x) * 0.12)], CREAM[1], 5)
	svg.save(f"characters/outfits/lumberjack/{view}/hat.svg")


def head_wrap(view):
	s = side(view)
	svg = canvas()
	for tail in ([(132, -360), (182, -350), (174, -316), (160, -322), (130, -336)], [(128, -340), (162, -300), (142, -276), (134, -292), (116, -328)]):
		d = smooth_d(mirrored(tail, s), True, 0.7)
		svg.shaded(d, HONEY[1], INK, LINE)
	d = dome_d(view, -450, 148, -336)
	svg.shaded(d, HONEY[0], INK, LINE, [(ellipse_d(166, -390, 66, 100), HONEY[1])])
	svg.clip(d)
	for x, y in ((-92, -398), (-40, -428), (20, -404), (74, -432), (104, -386), (-64, -370), (46, -372)):
		svg.circle(x * s, y, 8, CREAM[0])
	svg.end()
	ribbon(svg, view, -340, 144, BROWN[0], 18)
	svg.ellipse(140 * s, -346, 20, 17, HONEY[0], INK, LINE)
	svg.save(f"characters/outfits/builder/{view}/hat.svg")


def miner(view):
	sleeves(view, "miner", COAL, 0.8, 4.0, cuff=SLATE, bands=((0.52, BROWN[0], 15),))
	legs(view, "miner", COAL, COAL, 0.5, "#24222C")
	svg, d = torso_base(view, COAL, 5, -62, 2)
	straps(svg, view, SLATE[0], -122)
	rope(svg, d, side(view))
	waistband(svg, d, -80, BROWN[0], 11)
	if view == "front":
		svg.path("M-8 -90 h22 v20 h-22 Z", STONE[0], INK, 4)
		svg.path("M24 -112 h24 v20 h-24 Z", BROWN[0], INK, 4)
		for x in (29, 43):
			svg.line([(x, -108), (x, -104)], CREAM[0], 3)
	finish(svg, d, "miner", view)
	helmet(view, "hat", False)
	helmet(view, "winter_hat", True)


def herder(view):
	sleeves(view, "herder", CREAM, 0.7, 4.0, cuff=CREAM)
	legs(view, "herder", BROWN, TAN, 0.4, "#3E241C")
	svg, d = torso_base(view, CREAM, 4, -60, 3)

	def fleece():
		if view == "front":
			svg.path("M-90 -180 L-20 -180 L-12 -60 L-90 -20 Z", MOSS[0], INK, 4.5)
			svg.path("M90 -180 L24 -180 L18 -60 L90 -20 Z", MOSS[1], INK, 4.5)
		else:
			svg.path("M-90 -180 H90 V-20 H-90 Z", MOSS[0])

	inside(svg, d, fleece)
	waistband(svg, d, -84, TAN[0], 10)
	points = [(-36, -166), (-18, -154), (2, -148), (22, -154), (40, -166)]
	for x, y in points:
		svg.circle(x * side(view), y, 12, WHITE, INK, 4)
	finish(svg, d, "herder", view)
	felt_hat(view)


def optometrist(view):
	sleeves(view, "optometrist", SKY, 0.82, 3.0, cuff=CREAM)
	legs(view, "optometrist", NAVY, COAL)
	svg, d = torso_base(view, SKY, 4, -52, 8)
	if view == "front":
		svg.path("M-20 -172 L3 -116 L26 -172 Z", WHITE, INK, 4.5)
		svg.path("M3 -150 L-6 -136 L3 -108 L12 -136 Z", NAVY[0], INK, 3.5)
		svg.line([(3, -116), (3, -56)], INK, 4)
		pocket(svg, 20, -100, 28, SKY[1])
		svg.circle(-28, -126, 12, WHITE, INK, 5)
		svg.circle(-28, -126, 5, TEAL[0])
	else:
		waistband(svg, d, -92, NAVY[0], 10)
	finish(svg, d, "optometrist", view)
	lens_cap(view)


def hairdresser(view):
	sleeves(view, "hairdresser", LILAC, 0.56, 5.0, cuff=CREAM)
	legs(view, "hairdresser", COAL, ROSE)
	svg, d = torso_base(view, LILAC, 4, -60, 6)
	if view == "front":
		apron = "M-40 -118 H46 L52 -62 Q4 -48 -48 -62 Z"
		svg.shaded(apron, COAL[0], INK, LINE, [(ellipse_d(66, -88, 34, 56), COAL[1])])
		waistband(svg, d, -116, ROSE[0], 9)
		for x, color in ((-22, WHITE), (-6, HONEY[0]), (26, ROSE[0])):
			svg.line([(x, -92), (x, -122)], INK, 13)
			svg.line([(x, -92), (x, -122)], color, 6)
		svg.path("M-34 -98 H38 V-76 Q2 -68 -34 -76 Z", COAL[1], INK, 4.5)
		collar(svg, view, CREAM[0])
	else:
		waistband(svg, d, -112, COAL[0], 11)
		svg.path("M0 -112 L-26 -126 L-24 -96 Z", ROSE[0], INK, 4)
		svg.path("M0 -112 L26 -126 L24 -96 Z", ROSE[0], INK, 4)
		svg.circle(0, -112, 8, ROSE[0], INK, 4)
	finish(svg, d, "hairdresser", view)
	turban(view)


def stylist(view):
	sleeves(view, "stylist", COAL, 0.74, 3.0, cuff=(ROSE[0],))
	legs(view, "stylist", None, ROSE, sock=(COAL[0], WHITE))
	svg, d = torso_base(view, ROSE, 4, -54, 14)
	lower_half(svg, d, -92, COAL)
	waistband(svg, d, -96, WHITE, 9)
	if view == "front":
		collar(svg, view, WHITE)
		buttons(svg, (-134, -116), WHITE)
		svg.curve([(-34, -164), (-30, -128), (-40, -100)], INK, 16)
		svg.curve([(-34, -164), (-30, -128), (-40, -100)], HONEY[0], 9)
		svg.curve([(36, -164), (34, -132), (44, -112)], INK, 16)
		svg.curve([(36, -164), (34, -132), (44, -112)], HONEY[0], 9)
	finish(svg, d, "stylist", view)
	bloom_hat(view)


def felt_hat(view):
	s = side(view)
	svg = canvas()
	brim = [(0, -386), (100, -380), (168, -352), (180, -326), (128, -322), (70, -338), (2, -346), (-66, -338), (-126, -322), (-178, -326), (-166, -352), (-98, -380)]
	svg.shaded(smooth_d(mirrored(brim, s)), BROWN[0], INK, LINE, [(ellipse_d(120, -310, 90, 40), BROWN[1])])
	crown = smooth_d(mirrored([(-104, -352), (-96, -440), (-44, -466), (4, -446), (52, -468), (102, -438), (112, -352), (2, -368)], s), True, 0.8)
	svg.shaded(crown, BROWN[0], INK, LINE, [(ellipse_d(128, -410, 60, 90), BROWN[1])])
	svg.clip(crown)
	ribbon(svg, view, -370, 120, MOSS[0], 22)
	svg.end()
	svg.path(smooth_d(mirrored([(-92, -372), (-134, -424), (-150, -456), (-112, -442), (-82, -392)], s)), CREAM[0], INK, 4.5)
	svg.save(f"characters/outfits/herder/{view}/hat.svg")


def lens_cap(view):
	s = side(view)
	svg = canvas()
	d = dome_d(view, -456, 146, -338)
	svg.shaded(d, WHITE, INK, LINE, [(ellipse_d(162, -390, 66, 100), SKY[1])])
	ribbon(svg, view, -340, 142, NAVY[0], 22)
	if view == "front":
		svg.circle(4, -404, 38, NAVY[0], INK, 6)
		svg.circle(4, -404, 24, SKY[0], INK, 4)
		svg.circle(-5, -413, 8, "#FFFFFF")
	else:
		svg.circle(0, -340, 16, NAVY[0], INK, 5)
	svg.save(f"characters/outfits/optometrist/{view}/hat.svg")


def turban(view):
	s = side(view)
	svg = canvas()
	for sign in (-1, 1):
		leaf = smooth_d([(0, -434), (40 * sign, -472), (86 * sign, -468), (66 * sign, -438), (18 * sign, -424)], True, 0.8)
		svg.shaded(leaf, LILAC[0], INK, LINE, [(ellipse_d(70 * sign, -438, 24, 18), LILAC[1])])
	d = dome_d(view, -444, 148, -336)
	svg.shaded(d, LILAC[0], INK, LINE, [(ellipse_d(164, -388, 66, 100), LILAC[1])])
	svg.clip(d)
	for x in (-88, -30, 34, 92):
		svg.curve([(x, -326), (x * 0.6, -396), (0, -440)], LILAC[1], 8)
	svg.end()
	svg.path(d, "none", INK, LINE)
	ribbon(svg, view, -340, 142, ROSE[0], 16)
	svg.circle(0, -434, 18, ROSE[0], INK, 5)
	svg.save(f"characters/outfits/hairdresser/{view}/hat.svg")


def bloom_hat(view):
	s = side(view)
	svg = canvas()
	brim = smooth_d(mirrored([(-40, -420), (80, -412), (166, -372), (182, -316), (120, -332), (40, -352), (-50, -350), (-130, -330), (-172, -340), (-150, -390)], s), True, 0.85)
	svg.shaded(brim, COAL[0], INK, LINE, [(ellipse_d(140, -330, 90, 50), COAL[1])])
	crown = smooth_d(mirrored([(-106, -362), (-92, -440), (-20, -466), (66, -452), (108, -404), (110, -362), (0, -378)], s), True, 0.85)
	svg.shaded(crown, COAL[0], INK, LINE, [(ellipse_d(128, -410, 60, 90), COAL[1])])
	ribbon(svg, view, -374, 112, ROSE[0], 22)
	x, y = -96 * s, -386
	for dx, dy in ((0, -22), (21, -7), (13, 18), (-13, 18), (-21, -7)):
		svg.circle(x + dx, y + dy, 18, WHITE, INK, 4.5)
	svg.circle(x, y, 14, HONEY[0], INK, 4)
	svg.save(f"characters/outfits/stylist/{view}/hat.svg")


def ear_flaps(svg, view, colors):
	s = side(view)
	for sign in (-1, 1):
		x = 140 * sign * s
		flap = smooth_d([(x - 26, -350), (x + 26, -350), (x + 24, -270), (x, -244), (x - 24, -270)], True, 0.7)
		svg.shaded(flap, colors[0], INK, LINE, [(ellipse_d(x + 22, -280, 18, 50), colors[1])])
		svg.circle(x, -238, 13, CREAM[0], INK, 4.5)


def flat_cap(view, part, warm):
	s = side(view)
	svg = canvas()
	if warm:
		ear_flaps(svg, view, FOREST)
	crown = smooth_d(mirrored([(-164, -336), (-160, -410), (-82, -452), (20, -450), (118, -424), (162, -368), (156, -334), (2, -360)], s), True, 0.85)
	svg.shaded(crown, FOREST[0], INK, LINE, [(ellipse_d(150 * s, -370, 84, 70), FOREST[1])])
	if view == "front":
		peak = smooth_d([(-40, -356), (60, -366), (152, -352), (176, -326), (116, -322), (40, -340)], True, 0.8)
		svg.shaded(peak, FOREST[1], INK, LINE)
	ribbon(svg, view, -344, 150, CREAM[0] if warm else MUSTARD[0], 18)
	svg.line([(-96 * s, -330), (-164 * s, -400)], INK, 21)
	svg.line([(-96 * s, -330), (-164 * s, -400)], EMBER[0], 12)
	svg.line([(-164 * s, -400), (-174 * s, -411)], CREAM[0], 10)
	svg.circle(4 * s, -448, 11, MUSTARD[0], INK, 5)
	save(svg, "carpenter", view, part)


def helmet(view, part, warm):
	s = side(view)
	svg = canvas()
	if warm:
		ear_flaps(svg, view, COAL)
	d = dome_d(view, -470, 152, -334)
	svg.shaded(d, SLATE[0], INK, LINE, [(ellipse_d(160, -390, 66, 110), SLATE[1])])
	svg.curve(mirrored([(-18, -466), (-28, -420), (-30, -362)], s), SLATE[1], 9)
	svg.curve(mirrored([(30, -464), (40, -420), (42, -362)], s), SLATE[1], 9)
	svg.curve(mirrored([(-122, -396), (-100, -434), (-68, -450)], s), "#C9D6EA", 11)
	ribbon(svg, view, -340, 162, CREAM[0] if warm else SLATE[1], 26)
	if view == "front":
		svg.glow(12, -392, 74, 62, "#FFE890", 0.75)
		svg.circle(12, -392, 34, STONE[0], INK, 6)
		svg.circle(12, -392, 22, "#FFF3A8", INK, 4)
		svg.circle(4, -400, 7, "#FFFFFF")
	save(svg, "miner", view, part)


def winter(view):
	sleeves(view, "winter", FROST, 0.8, 7.0, cuff=CREAM)
	svg, d = torso_base(view, FROST, 10, -58, 6, FROST_SHADOW)
	lower_half(svg, d, -76, CREAM)
	if view == "front":
		svg.line([(6, -156), (6, -78)], CREAM[0], 10)
		for y in (-124, -100):
			svg.circle(-9, y, 6.5, HONEY[0], INK, 3.5)
	else:
		svg.curve([(0, -160), (-2, -120), (0, -80)], INK, 4)
	finish(svg, d, "winter", view)
	scarf(view)
	beanie(view)


def scarf(view):
	svg = canvas()
	s = side(view)
	if view == "front":
		tail = "M14 -150 L44 -148 L50 -96 L42 -102 L35 -92 L28 -102 L20 -94 Z"
		svg.shaded(tail, FROST[0], INK, LINE, [(ellipse_d(56, -118, 20, 44), FROST[1])])
		svg.line([(22, -114), (47, -112)], CREAM[0], 8)
	band = smooth_d(mirrored([(-56, -176), (0, -166), (56, -176), (62, -152), (38, -138), (0, -134), (-40, -138), (-62, -152)], s))
	svg.shaded(band, FROST[0], INK, LINE, [(ellipse_d(70, -150, 34, 30), FROST[1])])
	svg.curve(mirrored([(-42, -152), (0, -146), (42, -152)], s), FROST[1], 5)
	if view == "back":
		tail = "M-6 -148 L-36 -146 L-44 -94 L-36 -100 L-28 -90 L-20 -100 L-12 -92 Z"
		svg.shaded(tail, FROST[0], INK, LINE, [(ellipse_d(-4, -112, 14, 44), FROST[1])])
		svg.line([(-41, -112), (-11, -110)], CREAM[0], 8)
	svg.save(f"characters/outfits/winter/{view}/scarf.svg")


def dome_d(view, top=-468, half=160, base=-322):
	s = side(view)
	return (
		f"M{-half * s} {base} C{(-half - 8) * s} {base - 100} {-92 * s} {top} {4 * s} {top} "
		f"C{100 * s} {top} {(half + 16) * s} {base - 100} {(half + 4) * s} {base} "
		f"Q{2 * s} {base - 36} {-half * s} {base} Z"
	)


def band_points(view, base, half, drop=0):
	return mirrored([(-half, base + drop), (-90, base - 16), (2, base - 19), (94, base - 16), (half + 4, base + drop)], side(view))


def ribbon(svg, view, base, half, color, width=24):
	points = band_points(view, base, half)
	svg.curve(points, INK, width + 9)
	svg.curve(points, color, width)


def straw_hat(view):
	s = side(view)
	svg = canvas()
	brim = [(0, -392), (96, -382), (172, -340), (178, -310), (142, -308), (80, -336), (2, -346), (-78, -336), (-140, -308), (-176, -310), (-170, -340), (-96, -382)]
	svg.shaded(smooth_d(mirrored(brim, s)), STRAW[0], INK, LINE, [(ellipse_d(120, -300, 90, 44), STRAW[1])])
	crown = smooth_d(mirrored([(-112, -350), (-106, -420), (-62, -462), (4, -470), (70, -460), (112, -418), (118, -350), (2, -368)], s))
	svg.shaded(crown, STRAW[0], INK, LINE, [(ellipse_d(128, -410, 60, 90), STRAW[1])])
	svg.clip(crown)
	ribbon(svg, view, -372, 128, RED[0], 20)
	svg.end()
	svg.curve(mirrored([(-72, -428), (-46, -450), (-14, -458)], s), "#FFF2C4", 10)
	for x in (-134, -104, 118, 148):
		svg.line([(x * s, -340), ((x + 10) * s, -330)], STRAW[1], 4)
	svg.save(f"characters/outfits/farmer/{view}/hat.svg")


def bucket_hat(view):
	s = side(view)
	svg = canvas()
	brim = smooth_d(mirrored([(-132, -396), (0, -420), (136, -396), (178, -318), (164, -302), (90, -336), (2, -346), (-86, -336), (-164, -302), (-176, -318)], s), True, 0.7)
	svg.shaded(brim, TEAL[0], INK, LINE, [(ellipse_d(140, -310, 90, 50), TEAL[1])])
	crown = smooth_d(mirrored([(-126, -360), (-108, -446), (-50, -470), (4, -474), (62, -470), (116, -444), (134, -360), (2, -384)], s), True, 0.8)
	svg.shaded(crown, TEAL[0], INK, LINE, [(ellipse_d(140, -420, 62, 90), TEAL[1])])
	ribbon(svg, view, -376, 122, CREAM[0], 18)
	if view == "front":
		svg.path("M-92 -392 q22 -18 44 0 q-22 18 -44 0 Z M-48 -392 l12 -10 v20 Z", HONEY[0], INK, 4)
	svg.save(f"characters/outfits/fisher/{view}/hat.svg")


def kerchief(view):
	s = side(view)
	svg = canvas()
	if view == "back":
		knot = smooth_d([(-60, -340), (0, -318), (60, -340), (34, -270), (8, -244), (-8, -244), (-34, -270)], True, 0.7)
		svg.shaded(knot, SAGE[0], INK, LINE, [(ellipse_d(50, -270, 30, 60), SAGE[1])])
	d = dome_d(view, -462, 156, -318)
	svg.shaded(d, SAGE[0], INK, LINE, [(ellipse_d(170 * s if s > 0 else 150, -380, 70, 110), SAGE[1])])
	ribbon(svg, view, -334, 148, CREAM[0], 16)
	if view == "front":
		svg.path("M-22 -404 h20 v-20 h22 v20 h20 v22 h-20 v20 h-22 v-20 h-20 Z", CREAM[0], INK, 5)
		svg.path("M2 -396 q14 -2 14 12 q-14 2 -14 -12 Z", LEAF[1])
	svg.save(f"characters/outfits/healer/{view}/hat.svg")


def feather_cap(view):
	s = side(view)
	svg = canvas()
	feather = smooth_d(mirrored([(-96, -404), (-132, -452), (-176, -470), (-180, -436), (-150, -400), (-112, -376)], s))
	svg.shaded(feather, HONEY[0], INK, LINE, [(ellipse_d(-176 * s, -420, 30, 34), EMBER[0])])
	svg.curve(mirrored([(-172, -456), (-140, -424), (-102, -390)], s), INK, 4.5)
	d = dome_d(view, -464, 154, -326)
	svg.shaded(d, PLUM[0], INK, LINE, [(ellipse_d(150, -380, 66, 100), PLUM[1])])
	ribbon(svg, view, -340, 146, HONEY[0], 20)
	svg.circle(-96 * s, -362, 17, EMBER[0], INK, 5)
	svg.save(f"characters/outfits/entertainer/{view}/hat.svg")


def beanie(view):
	s = side(view)
	svg = canvas()
	d = dome_d(view, -458, 158, -318)
	svg.shaded(d, FROST[0], INK, LINE, [(ellipse_d(166, -380, 70, 110), FROST[1])])
	svg.clip(d)
	for x in (-90, -36, 20, 76):
		svg.curve([(x * 1.4, -322), (x * 1.1, -404), (x * 0.4, -462)], FROST[1], 8)
	svg.end()
	svg.path(d, "none", INK, LINE)
	ribbon(svg, view, -334, 148, CREAM[0], 34)
	for x in range(-116, 130, 26):
		y = -352 + abs(x) * 0.13
		svg.line([(x, y - 8), (x, y + 8)], CREAM[1], 7)
	pom = [(4 * s + dx, -447 + dy) for dx, dy in ((0, -23), (18, -18), (26, -1), (18, 16), (0, 20), (-18, 16), (-26, -1), (-18, -18))]
	svg.shaded(smooth_d(pom), CREAM[0], INK, LINE, [(ellipse_d(4 * s + 24, -446, 24, 22), CREAM[1])])
	svg.save(f"characters/outfits/winter/{view}/hat.svg")


OUTFITS = (
	everyday, sweater, pinafore, vest, smock, stripes, cape,
	farmer, lumberjack, builder, tailor, fisher, healer, entertainer, carpenter, miner,
	herder, optometrist, hairdresser, stylist, winter,
)


def build_outfits(view):
	for outfit in OUTFITS:
		outfit(view)


def tool_canvas():
	return Svg(-96, -168, 192, 208, 0.66)


def handle(svg, top=-112, bottom=26):
	svg.line([(0, bottom), (0, top)], INK, 19)
	svg.line([(0, bottom), (0, top)], TAN[0], 9)


def saw_and_pickaxe():
	svg = tool_canvas()
	blade = "M-9 -34 L-13 -152 Q2 -164 16 -152 L32 -40 L24 -48 L22 -60 L27 -52 L20 -72 L23 -84 L17 -98 L19 -110 L13 -124 L14 -136 L9 -150 L5 -34 Z"
	svg.path(blade, STONE[0], INK, LINE)
	svg.line([(-4, -140), (-1, -52)], "#FFFFFF", 5)
	svg.path("M-20 -40 H20 Q30 -20 22 14 Q4 24 -18 12 Q-28 -14 -20 -40 Z", TAN[0], INK, LINE)
	svg.path("M-8 -20 H8 Q12 -8 8 0 Q0 4 -8 0 Q-12 -10 -8 -20 Z", BROWN[1], INK, 4)
	svg.save("characters/tools/saw.svg")
	svg = tool_canvas()
	handle(svg, -122)
	head = "M-70 -92 Q-44 -142 0 -146 Q44 -142 70 -92 Q34 -118 0 -116 Q-34 -118 -70 -92 Z"
	svg.path(head, STONE[1], INK, LINE)
	svg.curve([(-48, -116), (-20, -134), (6, -136)], "#FFFFFF", 5)
	svg.path("M-13 -148 H13 V-112 H-13 Z", COAL[0], INK, 5)
	svg.save("characters/tools/pickaxe.svg")


def service_tools():
	svg = tool_canvas()
	crook = "M0 26 L0 -110 Q0 -150 30 -150 Q58 -148 54 -116"
	svg.path(crook, "none", INK, 21)
	svg.path(crook, "none", TAN[0], 11)
	svg.save("characters/tools/crook.svg")
	svg = tool_canvas()
	handle(svg, -62)
	svg.circle(0, -102, 42, NAVY[0], INK, LINE)
	svg.circle(0, -102, 29, SKY[0], INK, 4)
	svg.curve([(-18, -108), (-10, -122), (6, -124)], "#FFFFFF", 7)
	svg.save("characters/tools/lens.svg")
	svg = tool_canvas()
	svg.path("M-15 -128 Q-15 -142 0 -142 Q15 -142 15 -128 L15 -32 Q0 -22 -15 -32 Z", ROSE[0], INK, LINE)
	for y in range(-124, -52, 16):
		svg.path(f"M15 {y} h22 q6 4 0 8 h-22 Z", ROSE[1], INK, 4)
	svg.line([(-6, -126), (-6, -44)], "#FFFFFF", 4)
	svg.save("characters/tools/comb.svg")
	svg = tool_canvas()
	hook = "M0 -96 Q0 -112 14 -114 Q28 -126 14 -136 Q2 -138 0 -128"
	svg.path(hook, "none", INK, 13)
	svg.path(hook, "none", STONE[0], 6)
	svg.path("M-56 -52 L0 -98 L56 -52 Q60 -40 46 -40 H-46 Q-60 -40 -56 -52 Z", "none", INK, 20)
	svg.path("M-56 -52 L0 -98 L56 -52 Q60 -40 46 -40 H-46 Q-60 -40 -56 -52 Z", "none", HONEY[0], 10)
	svg.path("M-40 -40 L42 -40 L32 12 Q0 22 -30 12 Z", LILAC[0], INK, LINE)
	svg.save("characters/tools/hanger.svg")


def tools():
	saw_and_pickaxe()
	service_tools()
	svg = tool_canvas()
	handle(svg, -128)
	svg.path("M-8 -136 L40 -134 Q52 -120 50 -92 L32 -94 Q30 -112 -6 -116 Z", STONE[0], INK, LINE)
	svg.line([(34, -100), (48, -98)], "#FFFFFF", 4)
	svg.save("characters/tools/hoe.svg")
	svg = tool_canvas()
	handle(svg, -124)
	svg.path("M-22 -128 L10 -130 Q22 -138 50 -146 Q66 -114 50 -78 Q28 -92 10 -96 L-22 -98 Z", STONE[0], INK, LINE)
	svg.path("M44 -136 Q56 -114 45 -90", "none", "#F4F8FF", 9)
	svg.path("M-12 -130 L10 -130 L10 -96 L-12 -96 Z", STONE[1], INK, 4.5)
	svg.save("characters/tools/axe.svg")
	svg = tool_canvas()
	handle(svg, -100)
	svg.path("M-40 -132 h66 q10 2 10 10 v16 q0 8 -10 10 h-66 q-8 -18 0 -36 Z", STONE[0], INK, LINE)
	svg.path("M12 -132 h14 q10 2 10 10 v16 q0 8 -10 10 h-14 Z", STONE[1], INK, LINE)
	svg.line([(-30, -122), (0, -122)], "#F4F8FF", 5)
	svg.save("characters/tools/hammer.svg")
	svg = tool_canvas()
	svg.group("scale(0.76)")
	for sx in (-1, 1):
		svg.path(poly_d([(sx * -4, -38), (sx * 30, -128), (sx * 38, -106), (sx * 9, -32)]), STONE[0], INK, LINE)
		svg.ellipse(sx * 22, 2, 19, 22, "none", INK, 19)
		svg.ellipse(sx * 22, 2, 19, 22, "none", RED[0], 10)
		svg.line([(sx * 12, -18), (sx * 2, -38)], INK, 17)
		svg.line([(sx * 12, -18), (sx * 2, -38)], RED[0], 8)
	svg.circle(0, -40, 8, HONEY[0], INK, 4)
	svg.end()
	svg.save("characters/tools/scissors.svg")
	svg = tool_canvas()
	svg.curve([(0, 20), (4, -58), (20, -118), (58, -150)], INK, 16)
	svg.curve([(0, 20), (4, -58), (20, -118), (58, -150)], TAN[0], 7)
	svg.line([(58, -150), (74, -70)], "#F4F8FF", 4)
	svg.ellipse(74, -60, 11, 13, RED[0], INK, 4.5)
	svg.path("M63 -62 q11 -5 22 0", "none", WHITE, 6)
	svg.circle(6, -12, 11, STONE[0], INK, 4.5)
	svg.save("characters/tools/rod.svg")
	svg = tool_canvas()
	for x, y, lean in ((-22, -82, -1), (0, -104, 0), (24, -84, 1)):
		svg.line([(0, 4), (x, y)], INK, 13)
		svg.line([(0, 4), (x, y)], LEAF[1], 6)
		svg.ellipse(x + lean * 6, y - 6, 17, 21, LEAF[0], INK, 5)
		svg.line([(x + lean * 6, y - 18), (x + lean * 3, y + 6)], LEAF[1], 4)
	svg.circle(-4, -116, 9, CORAL[0], INK, 4)
	svg.path("M-16 -30 h32 l-4 16 h-24 Z", TAN[0], INK, 4.5)
	svg.save("characters/tools/herbs.svg")
	svg = tool_canvas()
	handle(svg, -122, -30)
	svg.path("M-14 -150 h28 l-4 30 h-20 Z", BROWN[0], INK, LINE)
	svg.path("M0 -56 C34 -60 50 -20 40 8 C32 34 -32 34 -40 8 C-50 -20 -34 -60 0 -56 Z", HONEY[0], INK, LINE)
	svg.circle(0, -12, 13, BROWN[1], INK, 4)
	for x in (-5, 5):
		svg.line([(x, -138), (x, 14)], WHITE, 2.5)
	svg.line([(-14, 14), (14, 14)], INK, 7)
	svg.save("characters/tools/lute.svg")
