from svg import capsule_d, ellipse_d, poly_d, smooth_d
from characters import (
	canvas, side, limb_points, limb, soft_limb, toward, torso_d, torso_shade, foot_d, leg_foot, chin_shadow, LINE,
)

CREAM = ("#FFF3DC", "#E9D5B5", "#A88F76")
CORAL = ("#E8A0A8", "#CF7D8B", "#8F4C5C")
BLUE = ("#6FA8C9", "#4B7BA3", "#33506F")
DEEP = ("#4B7BA3", "#3B628A", "#2A3F5E")
RED = ("#D9654F", "#B14A45", "#7A2F35")
BROWN = ("#A56A43", "#7A4A33", "#4E2E24")
TAN = ("#C98B5B", "#A56A43", "#6E4330")
STONE = ("#B9AFA8", "#8D8490", "#5E5562")
EMBER = ("#F2703D", "#CC5333", "#8A3326")
HONEY = ("#FFB347", "#E58F35", "#9A5A2A")
LEAF = ("#8CC56B", "#5FA05A", "#35603F")
STRAW = ("#FFD983", "#E8B45A", "#9C6E35")

OUTFITS = ("everyday", "farmer", "lumberjack", "builder", "tailor")


def cuff_band(svg, p0, p1, length, half, cuff):
	cx, cy = toward(p0, p1, length)
	dx, dy = p1[0] - p0[0], p1[1] - p0[1]
	norm = (dx * dx + dy * dy) ** 0.5
	ux, uy = dx / norm, dy / norm
	corners = []
	for along, across in ((-2, -half), (-2, half), (12, half - 2), (12, 2 - half)):
		corners.append((cx + ux * along - uy * across, cy + uy * along + ux * across))
	svg.path(smooth_d(corners, True, 0.45), cuff[0], cuff[2], LINE)


def sleeves(view, outfit, colors, length, puff=3.0, cuff=None):
	for part in ("arm_near", "arm_far"):
		p0, p1 = limb_points(view)[part]
		end = toward(p0, p1, length)
		svg = canvas()
		soft_limb(svg, p0, end, 18 + puff, 15 + puff, colors[0], colors[1], colors[2])
		if cuff:
			cuff_band(svg, p0, p1, length, 15 + puff + 2, cuff)
		svg.save(f"characters/outfits/{outfit}/{view}/{part}.svg")


def trousers(view, outfit, colors, shoe, boot_height=0.0, sole=None):
	for part in ("leg_near", "leg_far"):
		p0, p1 = limb_points(view)[part]
		fx, fy = leg_foot(view, part)
		svg = canvas()
		limb(svg, p0, toward(p0, p1, 0.9), 22, 19, colors[0], colors[1], colors[2])
		d = foot_d(view, fx, fy, 0.12 if boot_height else 0.04)
		shapes = [d]
		if boot_height:
			top = toward(p0, p1, 1.0 - boot_height - 0.12)
			shapes.insert(0, capsule_d(top, (p1[0], p1[1] + 6), 21.5, 20))
		svg.union(shapes, shoe[0], shoe[2], LINE)
		for shape in shapes:
			svg.clip(shape)
			svg.path(ellipse_d(fx + 34, fy - 10, 26, 46), shoe[1])
			svg.end()
		svg.ellipse(fx - 5, fy - 11, 8, 4.5, "#FFFFFF", opacity=0.28)
		if sole:
			svg.curve([(fx - 18, fy + 1), (fx + 3, fy + 4), (fx + 27, fy - 2)], sole, 5)
		if boot_height:
			top = toward(p0, p1, 1.0 - boot_height - 0.1)
			svg.curve([(top[0] - 20, top[1] - 2), (top[0], top[1] + 5), (top[0] + 20, top[1] - 2)], shoe[2], 6)
		svg.save(f"characters/outfits/{outfit}/{view}/{part}.svg")


DETAIL_FRAME = "translate(0 9) scale(0.96 1)"


def torso_base(view, colors, grow=2.0, hem=-70, flare=0.0):
	svg = canvas()
	d = torso_d(view, grow, hem, flare)
	svg.shaded(d, colors[0], colors[2], LINE, [(torso_shade(view), colors[1])])
	chin_shadow(svg, d)
	return svg, d


def mx(view, points):
	s = side(view)
	return [(x * s, y) for x, y in points]


def everyday(view):
	sleeves(view, "everyday", CORAL, 0.62, cuff=CREAM)
	trousers(view, "everyday", BROWN, TAN)
	svg, d = torso_base(view, CORAL, 3, -66, 4)
	svg.clip(d)
	svg.path("M-90 -90 Q0 -70 90 -90 L90 -40 L-90 -40 Z", CREAM[0], CORAL[2], 4)
	svg.end()
	svg.group(DETAIL_FRAME)
	if view == "front":
		svg.path("M-20 -188 Q4 -150 30 -188 Z", CREAM[0], CORAL[2], 4)
		for y in (-142, -120):
			svg.circle(9, y, 5.5, CREAM[0], CORAL[2], 3)
	else:
		svg.path("M24 -186 Q0 -168 -26 -186", CREAM[0], CORAL[2], 4)
	svg.end()
	svg.save(f"characters/outfits/everyday/{view}/torso.svg")


def farmer(view):
	sleeves(view, "farmer", CREAM, 0.55, cuff=CREAM)
	trousers(view, "farmer", BLUE, BROWN, 0.3, "#3E241C")
	svg, d = torso_base(view, CREAM)
	svg.clip(d)
	svg.path("M-90 -124 L90 -124 L90 -40 L-90 -40 Z", BLUE[0])
	svg.path(smooth_d([(30, -130), (80, -120), (80, -60), (20, -60), (36, -90)]), BLUE[1])
	svg.line([(-90, -124), (90, -124)], BLUE[2], 4.5)
	svg.end()
	s = side(view)
	svg.group(DETAIL_FRAME)
	if view == "front":
		svg.path(poly_d([(-24, -160), (36, -160), (39, -120), (-27, -120)]), BLUE[0], BLUE[2], LINE)
		svg.line([(-22, -156), (-40, -188)], BLUE[2], 15)
		svg.line([(-22, -156), (-40, -188)], BLUE[0], 8)
		svg.line([(34, -156), (42, -186)], BLUE[2], 15)
		svg.line([(34, -156), (42, -186)], BLUE[0], 8)
		for x in (-17, 30):
			svg.circle(x, -151, 6, HONEY[0], HONEY[2], 3)
		svg.path("M-8 -138 L22 -138 L20 -122 Q7 -114 -6 -122 Z", BLUE[1], BLUE[2], 3.5)
	else:
		for a, b in (((34, -188), (-24, -122)), ((-34, -188), (24, -122))):
			svg.line([a, b], BLUE[2], 16)
			svg.line([a, b], BLUE[0], 9)
		svg.path("M-6 -112 L-36 -112 L-34 -94 Q-21 -86 -8 -94 Z", BLUE[1], BLUE[2], 3.5)
	svg.end()
	svg.path(torso_d(view, 2), "none", BLUE[2], 3)
	svg.save(f"characters/outfits/farmer/{view}/torso.svg")
	straw_hat(view)


def straw_hat(view):
	s = side(view)
	svg = canvas()
	svg.group("translate(3 -332) scale(1.05) translate(-3 330)")
	brim = [(-4, -368), (76, -360), (136, -334), (130, -312), (90, -316), (50, -324), (0, -327), (-50, -324), (-92, -314), (-132, -308), (-138, -330), (-80, -358)]
	svg.shaded(smooth_d(mx(view, brim)), STRAW[0], STRAW[2], LINE, [(ellipse_d(90, -300, 80, 34), STRAW[1])])
	crown = smooth_d(mx(view, [(-70, -342), (-62, -388), (-34, -414), (8, -420), (48, -408), (70, -380), (74, -340), (0, -330)]))
	svg.shaded(crown, STRAW[0], STRAW[2], LINE, [(ellipse_d(86, -370, 46, 70), STRAW[1])])
	svg.clip(crown)
	svg.path(smooth_d([(-90, -362), (0, -352), (90, -362), (90, -340), (0, -330), (-90, -340)]), RED[0], RED[2], 3)
	svg.end()
	svg.curve([(-44 * s, -386), (-24 * s, -402), (0, -407)], "#FFF0BE", 8)
	for x in (-104, -76, 92, 112):
		svg.line([(x * s, -334), ((x + 9) * s, -326)], STRAW[2], 3)
	svg.end()
	svg.save(f"characters/outfits/farmer/{view}/hat.svg")


def checks(svg, d):
	svg.clip(d)
	for x in range(-84, 100, 34):
		svg.line([(x, -215), (x, -40)], RED[1], 12, 0.85)
		svg.line([(x + 17, -215), (x + 17, -40)], "#FFD9A8", 2.5, 0.6)
	for y in range(-188, -60, 32):
		svg.line([(-110, y), (110, y)], RED[1], 12, 0.7)
		svg.line([(-110, y + 16), (110, y + 16)], "#FFD9A8", 2.5, 0.6)
	svg.end()


def lumberjack(view):
	for part in ("arm_near", "arm_far"):
		p0, p1 = limb_points(view)[part]
		end = toward(p0, p1, 0.74)
		svg = canvas()
		d = capsule_d(p0, end, 22, 20)
		soft_limb(svg, p0, end, 22, 20, RED[0], RED[1], RED[2])
		svg.clip(d)
		for t in (0.2, 0.62):
			q = toward(p0, p1, t)
			svg.line([(q[0] - 30, q[1] - 8), (q[0] + 30, q[1] + 8)], RED[1], 10, 0.8)
		svg.line([(p0[0], p0[1]), (end[0], end[1])], RED[1], 8, 0.7)
		svg.end()
		cuff_band(svg, p0, p1, 0.72, 22, (RED[1], RED[0], RED[2]))
		svg.save(f"characters/outfits/lumberjack/{view}/{part}.svg")
	trousers(view, "lumberjack", DEEP, TAN, 0.42, "#6E4330")
	svg, d = torso_base(view, RED, 4)
	checks(svg, d)
	chin_shadow(svg, d)
	svg.clip(d)
	svg.path(torso_shade(view), "#7A2F35", opacity=0.28)
	svg.path("M-90 -101 L90 -101 L90 -88 L-90 -88 Z", BROWN[1], BROWN[2], 3)
	svg.end()
	svg.path(d, "none", RED[2], LINE)
	svg.group(DETAIL_FRAME)
	if view == "front":
		svg.line([(9, -178), (9, -102)], RED[2], 4)
		svg.path("M-28 -192 L-6 -162 L10 -180 Z", RED[0], RED[2], 4)
		svg.path("M38 -192 L24 -162 L10 -180 Z", RED[0], RED[2], 4)
		svg.path("M-1 -104 h22 v19 h-22 Z", HONEY[0], HONEY[2], 4)
	else:
		svg.curve([(32, -188), (0, -172), (-32, -188)], RED[2], 5)
	svg.end()
	svg.save(f"characters/outfits/lumberjack/{view}/torso.svg")


def builder(view):
	sleeves(view, "builder", LEAF, 0.58, cuff=LEAF)
	trousers(view, "builder", STONE, BROWN, 0.34, "#3E241C")
	svg, d = torso_base(view, LEAF)
	svg.group(DETAIL_FRAME)
	if view == "front":
		svg.line([(-22, -150), (-36, -192)], BROWN[2], 13)
		svg.line([(-22, -150), (-36, -192)], TAN[0], 6)
		svg.line([(34, -150), (44, -188)], BROWN[2], 13)
		svg.line([(34, -150), (44, -188)], TAN[0], 6)
		apron = "M-24 -156 L37 -156 L40 -114 L50 -106 L48 -66 Q8 -54 -38 -66 L-42 -106 L-27 -114 Z"
		svg.shaded(apron, TAN[0], TAN[2], LINE, [(ellipse_d(66, -90, 36, 60), TAN[1])])
		svg.line([(-52, -110), (54, -110)], BROWN[2], 20, 1.0)
		svg.line([(-50, -110), (52, -110)], BROWN[0], 12)
		svg.path("M-2 -119 h19 v18 h-19 Z", HONEY[0], HONEY[2], 4)
		svg.line([(-33, -134), (-30, -100)], STONE[2], 9)
		svg.path("M-45 -144 h24 v13 h-24 Z", STONE[0], STONE[2], 4)
		svg.path("M-46 -108 h27 l-3 30 q-11 8 -21 0 Z", BROWN[0], BROWN[2], 4)
		svg.line([(38, -124), (40, -102)], HONEY[1], 8)
		svg.path("M27 -106 h25 l-3 27 q-10 7 -19 0 Z", BROWN[0], BROWN[2], 4)
	else:
		for a, b in (((36, -190), (-30, -112)), ((-36, -190), (30, -112))):
			svg.line([a, b], BROWN[2], 14)
			svg.line([a, b], TAN[0], 7)
		svg.clip(d)
		svg.path("M-80 -116 L80 -116 L80 -98 L-80 -98 Z", BROWN[0], BROWN[2], 4)
		svg.end()
		svg.path("M10 -104 h32 l-3 32 q-12 8 -25 0 Z", BROWN[0], BROWN[2], 4)
		svg.line([(20, -122), (22, -102)], STONE[2], 9)
		svg.line([(34, -118), (33, -102)], HONEY[1], 8)
	svg.end()
	svg.save(f"characters/outfits/builder/{view}/torso.svg")


def tape(svg, points):
	svg.curve(points, "#9A6A20", 17)
	svg.curve(points, "#FFD45C", 10)
	for i in range(len(points) - 1):
		for t in (0.3, 0.75):
			x, y = toward(points[i], points[i + 1], t)
			svg.line([(x - 4, y), (x + 2, y)], "#7A5320", 2.5)


def tailor(view):
	sleeves(view, "tailor", DEEP, 0.72, 4.0, cuff=CREAM)
	trousers(view, "tailor", DEEP, BROWN)
	svg, d = torso_base(view, DEEP, 3, -62, 9)
	svg.clip(d)
	svg.line([(-90, -72), (90, -72)], CREAM[0], 6)
	svg.end()
	svg.group(DETAIL_FRAME)
	if view == "front":
		apron = "M-28 -134 L40 -134 Q52 -96 48 -68 Q8 -52 -36 -68 Q-40 -98 -28 -134 Z"
		svg.shaded(apron, CREAM[0], CREAM[2], LINE, [(ellipse_d(66, -90, 34, 60), CREAM[1])])
		svg.line([(-48, -132), (52, -132)], CORAL[2], 13)
		svg.line([(-48, -132), (52, -132)], CORAL[0], 7)
		svg.path("M-8 -110 h34 l-3 24 q-14 10 -28 0 Z", CORAL[0], CORAL[2], 4)
		tape(svg, [(-30, -192), (-32, -164), (-24, -134), (-30, -102)])
		tape(svg, [(40, -192), (38, -164), (30, -142), (34, -116)])
	else:
		svg.clip(d)
		svg.line([(-90, -130), (90, -130)], CORAL[0], 10)
		svg.end()
		svg.path("M0 -130 L-30 -148 L-28 -116 Z", CORAL[0], CORAL[2], 4)
		svg.path("M0 -130 L30 -148 L28 -116 Z", CORAL[0], CORAL[2], 4)
		svg.path("M-4 -130 L-18 -94 L-4 -98 L2 -124 L10 -98 L22 -96 L6 -130 Z", CORAL[0], CORAL[2], 4)
		svg.circle(0, -130, 8, CORAL[0], CORAL[2], 4)
		tape(svg, [(38, -188), (14, -172), (-12, -172), (-36, -188)])
	svg.end()
	svg.save(f"characters/outfits/tailor/{view}/torso.svg")


def winter(view):
	sleeves(view, "winter", DEEP, 0.76, 6.0, cuff=CREAM)
	svg, d = torso_base(view, DEEP, 9, -62, 6)
	svg.clip(d)
	svg.path("M-100 -84 Q0 -66 100 -84 L100 -30 L-100 -30 Z", CREAM[0], DEEP[2], 4)
	svg.end()
	svg.group(DETAIL_FRAME)
	if view == "front":
		svg.line([(11, -176), (11, -76)], CREAM[0], 11)
		for y in (-134, -106):
			svg.circle(-4, y, 7, HONEY[0], DEEP[2], 3.5)
		svg.curve([(-44, -112), (-34, -104), (-22, -104)], DEEP[2], 5)
		svg.curve([(36, -104), (46, -106), (52, -112)], DEEP[2], 5)
	else:
		svg.curve([(0, -176), (-2, -130), (0, -88)], DEEP[2], 4)
	svg.end()
	svg.save(f"characters/outfits/winter/{view}/torso.svg")
	scarf(view)
	beanie(view)


def scarf(view):
	svg = canvas()
	svg.group("translate(0 10)")
	if view == "front":
		tail = "M10 -176 L40 -172 L44 -118 L36 -124 L30 -114 L24 -124 L16 -116 Z"
		svg.shaded(tail, EMBER[0], EMBER[2], LINE, [(ellipse_d(52, -140, 20, 48), EMBER[1])])
		svg.line([(18, -138), (43, -136)], CREAM[0], 9)
	band = smooth_d(mx(view, [(-54, -196), (0, -186), (54, -196), (60, -174), (36, -160), (0, -156), (-38, -160), (-60, -174)]))
	svg.shaded(band, EMBER[0], EMBER[2], LINE, [(ellipse_d(66, -170, 34, 30), EMBER[1])])
	svg.curve(mx(view, [(-42, -174), (0, -167), (42, -174)]), EMBER[1], 5)
	if view == "back":
		tail = "M-8 -170 L-36 -168 L-44 -112 L-36 -118 L-28 -108 L-22 -118 L-14 -110 Z"
		svg.shaded(tail, EMBER[0], EMBER[2], LINE, [(ellipse_d(-6, -130, 14, 48), EMBER[1])])
		svg.line([(-42, -132), (-14, -130)], CREAM[0], 9)
	svg.end()
	svg.save(f"characters/outfits/winter/{view}/scarf.svg")


def beanie(view):
	svg = canvas()
	svg.group("translate(3 -331) scale(1.02 0.96) translate(-3 325)")
	dome = smooth_d(mx(view, [(-114, -316), (-102, -370), (-58, -404), (4, -412), (66, -402), (106, -366), (116, -316), (60, -326), (0, -330), (-60, -326)]))
	svg.shaded(dome, EMBER[0], EMBER[2], LINE, [(ellipse_d(130, -370, 62, 80), EMBER[1])])
	svg.clip(dome)
	for x in (-66, -26, 14, 54):
		svg.curve([(x * 1.3, -322), (x * 1.05, -376), (x * 0.45, -412)], EMBER[1], 6)
	svg.end()
	band = smooth_d(mx(view, [(-118, -326), (-60, -340), (0, -345), (62, -340), (120, -326), (116, -300), (60, -312), (0, -317), (-60, -312), (-114, -300)]))
	svg.shaded(band, CREAM[0], CREAM[2], LINE, [(ellipse_d(130, -316, 56, 34), CREAM[1])])
	for x in range(-92, 100, 23):
		y = -340 + abs(x) * 0.12
		svg.line([(x, y + 6), (x, y + 21)], CREAM[1], 6)
	s = side(view)
	pom = [(4 * s + dx, -414 + dy) for dx, dy in ((0, -28), (20, -22), (29, -2), (20, 17), (0, 23), (-20, 17), (-29, -2), (-20, -22))]
	svg.shaded(smooth_d(pom), CREAM[0], CREAM[2], LINE, [(ellipse_d(4 * s + 26, -402, 26, 24), CREAM[1])])
	svg.end()
	svg.save(f"characters/outfits/winter/{view}/hat.svg")


def tool_canvas():
	from svg import Svg
	return Svg(-96, -168, 192, 208, 0.66)


def handle(svg, top=-112, bottom=26):
	svg.line([(0, bottom), (0, top)], BROWN[2], 18)
	svg.line([(0, bottom), (0, top)], TAN[0], 10)


def tools():
	svg = tool_canvas()
	handle(svg, -128)
	svg.path("M-8 -136 L40 -134 Q52 -120 50 -92 L32 -94 Q30 -112 -6 -116 Z", STONE[0], STONE[2], LINE)
	svg.line([(34, -100), (48, -98)], "#FFFFFF", 4)
	svg.save("characters/tools/hoe.svg")
	svg = tool_canvas()
	handle(svg, -124)
	svg.path("M-22 -128 L10 -130 Q22 -138 50 -146 Q66 -114 50 -78 Q28 -92 10 -96 L-22 -98 Z", STONE[0], STONE[2], LINE)
	svg.path("M44 -136 Q56 -114 45 -90", "none", "#F4F8FF", 9)
	svg.path("M-12 -130 L10 -130 L10 -96 L-12 -96 Z", STONE[1], STONE[2], 4)
	svg.save("characters/tools/axe.svg")
	svg = tool_canvas()
	handle(svg, -100)
	svg.path("M-40 -132 h66 q10 2 10 10 v16 q0 8 -10 10 h-66 q-8 -18 0 -36 Z", STONE[0], STONE[2], LINE)
	svg.path("M12 -132 h14 q10 2 10 10 v16 q0 8 -10 10 h-14 Z", STONE[1], STONE[2], LINE)
	svg.line([(-30, -122), (0, -122)], "#F4F8FF", 5)
	svg.save("characters/tools/hammer.svg")
	svg = tool_canvas()
	svg.add('<g transform="scale(0.76)">')
	for sx in (-1, 1):
		svg.path(poly_d([(sx * -4, -38), (sx * 30, -128), (sx * 38, -106), (sx * 9, -32)]), STONE[0], STONE[2], LINE)
		svg.ellipse(sx * 22, 2, 19, 22, "none", RED[2], 18)
		svg.ellipse(sx * 22, 2, 19, 22, "none", RED[0], 10)
		svg.line([(sx * 12, -18), (sx * 2, -38)], RED[2], 16)
		svg.line([(sx * 12, -18), (sx * 2, -38)], RED[0], 9)
	svg.circle(0, -40, 8, HONEY[0], HONEY[2], 4)
	svg.end()
	svg.save("characters/tools/scissors.svg")
