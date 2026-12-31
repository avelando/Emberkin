import math

from svg import Svg, smooth_d
from materials import seeded
from iso import SHADOW
from world import LEAF_DEEP, LEAF_DARK, LEAF_MID, LEAF_LIGHT, LEAF_SHINE, SNOW, BARK, tree_canvas, foliage_lump, leaf_mark, leaf

OUTLINE = "#6E756A"
BIRCH_BARK = ("#F2EDE1", "#CFC7B8", "#6B5E57")
PALM_BARK = ("#C99A62", "#A87A49", "#6B4428")
CROWNS = {
	"birch": ((-18, -96, 21, 19), (18, -108, 21, 20), (-20, -128, 22, 22), (16, -142, 23, 23), (-8, -160, 22, 22), (6, -178, 17, 18)),
	"maple": ((-44, -106, 30, 22), (44, -108, 30, 22), (0, -98, 32, 22), (-30, -136, 34, 26), (32, -134, 33, 26), (0, -122, 38, 30), (-2, -158, 30, 22)),
	"willow": ((-34, -120, 30, 24), (34, -118, 30, 24), (0, -132, 44, 32), (0, -152, 34, 24)),
}
WILLOW_STRANDS = ((-60, -118, 70), (-48, -108, 82), (-36, -104, 66), (-24, -112, 56), (24, -112, 54), (36, -102, 70), (50, -106, 80), (60, -118, 64), (-12, -104, 40), (12, -106, 44))
PALM_CROWN = (6, -146)
FRONDS = ((-78, 26), (-70, -22), (-34, -46), (18, -50), (62, -32), (80, 16), (48, 34), (-44, 36))


def star(cx, cy, rx, ry, rng, points=11):
	outline = []
	for i in range(points * 2):
		angle = math.tau * i / (points * 2)
		reach = (1.2 if i % 2 == 0 else 0.86) * rng.uniform(0.95, 1.05)
		outline.append((cx + math.cos(angle) * rx * reach, cy + math.sin(angle) * ry * reach))
	return outline


def save_canopy(svg, kind):
	svg.save(f"world/tree_canopy_{kind}.svg")


def crown(kind):
	svg = tree_canvas()
	rng = seeded(f"canopy_{kind}")
	lumps = CROWNS[kind]
	for cx, cy, rx, ry in lumps:
		svg.ellipse(cx, cy, rx + 3, ry + 3, OUTLINE)
	for lump in lumps:
		foliage_lump(svg, *lump, rng)
	save_canopy(svg, kind)


def maple_crown():
	svg = tree_canvas()
	rng = seeded("canopy_maple")
	for cx, cy, rx, ry in CROWNS["maple"]:
		outline = star(cx, cy, rx, ry, rng)
		svg.poly(outline, LEAF_MID, OUTLINE, 3.5)
		svg.poly(star(cx + rx * 0.1, cy + ry * 0.22, rx * 0.72, ry * 0.66, rng, 8), LEAF_DARK)
		svg.poly(star(cx - rx * 0.22, cy - ry * 0.28, rx * 0.46, ry * 0.42, rng, 7), LEAF_LIGHT)
		for _ in range(int(rx * ry / 46)):
			x = cx + rng.uniform(-rx, rx) * 0.75
			y = cy + rng.uniform(-ry, ry) * 0.75
			lit = (x - cx) / rx * 0.55 + (y - cy) / ry < 0
			color = rng.choice((LEAF_SHINE, LEAF_LIGHT, LEAF_MID) if lit else (LEAF_DARK, LEAF_DEEP, LEAF_MID))
			svg.poly(star(x, y, 5.0, 4.6, rng, 5), color)
	save_canopy(svg, "maple")


def willow_crown():
	svg = tree_canvas()
	rng = seeded("canopy_willow")
	for top_x, top_y, length in WILLOW_STRANDS:
		sway = 7 if top_x > 0 else -7
		points = [(top_x * 0.82, top_y - 8), (top_x + sway, top_y + length * 0.45), (top_x + sway * 0.4, top_y + length)]
		svg.curve(points, OUTLINE, 15)
		svg.curve(points, rng.choice((LEAF_DARK, LEAF_MID)), 10)
		for i in range(2, int(length / 9)):
			t = i * 9 / length
			x = top_x * (0.82 + 0.18 * t) + sway * math.sin(t * math.pi * 0.8)
			y = top_y + length * t
			leaf_mark(svg, x - 3, y, 115, 5.5, rng.choice((LEAF_LIGHT, LEAF_MID)))
			leaf_mark(svg, x + 3, y + 3, 65, 5.0, rng.choice((LEAF_DARK, LEAF_MID)))
	for cx, cy, rx, ry in CROWNS["willow"]:
		svg.ellipse(cx, cy, rx + 3, ry + 3, OUTLINE)
	for lump in CROWNS["willow"]:
		foliage_lump(svg, *lump, rng)
	save_canopy(svg, "willow")


def frond_line(end_x, end_y):
	x, y = PALM_CROWN
	return ((x, y), (x + end_x * 0.55, y + end_y * 0.55 - 24), (x + end_x, y + end_y))


def bezier(points, t):
	(ax, ay), (bx, by), (cx, cy) = points
	return (
		(1 - t) ** 2 * ax + 2 * (1 - t) * t * bx + t * t * cx,
		(1 - t) ** 2 * ay + 2 * (1 - t) * t * by + t * t * cy,
	)


def palm_crown():
	svg = tree_canvas()
	for end_x, end_y in FRONDS:
		spine = frond_line(end_x, end_y)
		upper, lower = [], []
		for i in range(11):
			t = i / 10
			x, y = bezier(spine, t)
			width = math.sin(math.pi * min(t * 0.92 + 0.08, 1.0)) * 17 * (1.0 if i % 2 else 0.68)
			upper.append((x, y - width * 0.6))
			lower.append((x, y + width))
		svg.poly(upper + lower[::-1], LEAF_MID, OUTLINE, 3.5)
		svg.poly([bezier(spine, i / 10) for i in range(11)] + lower[::-1], LEAF_DARK)
		svg.line([bezier(spine, i / 10) for i in range(10)], LEAF_LIGHT, 3.0)
	svg.ellipse(PALM_CROWN[0], PALM_CROWN[1], 11, 9, LEAF_DARK, OUTLINE, 3)
	save_canopy(svg, "palm")


def trunk_base(svg):
	svg.ellipse(8, 2, 40, 16, SHADOW, opacity=0.22)


def tufts(svg):
	for x, y in ((-22, 4), (24, 3), (2, 8)):
		for dx in (-4, 0, 4):
			svg.line([(x + dx, y), (x + dx * 1.6, y - 7)], "#6FA852", 2.2)


def birch_trunk():
	svg = tree_canvas()
	rng = seeded("trunk_birch")
	trunk_base(svg)
	d = "M-8 -120 L8 -120 Q8 -50 11 -12 Q14 -2 21 3 Q10 7 3 4 Q-6 9 -20 4 Q-11 -2 -10 -12 Q-6 -50 -8 -120 Z"
	svg.shaded(d, BIRCH_BARK[0], BIRCH_BARK[2], 3, [("M2 -130 L30 -130 L30 12 L4 12 Z", BIRCH_BARK[1])])
	for i in range(11):
		y = -108 + i * 10 + rng.uniform(-3, 3)
		x = rng.uniform(-7, 2)
		svg.line([(x, y), (x + rng.uniform(5, 9), y + rng.uniform(-1, 1))], BIRCH_BARK[2], 2.8)
	tufts(svg)
	svg.save("world/tree_trunk_birch.svg")


def palm_trunk():
	svg = tree_canvas()
	trunk_base(svg)
	spine = ((-4, 2), (-18, -74), PALM_CROWN)
	for i in range(14):
		a, b = bezier(spine, i / 14), bezier(spine, (i + 1) / 14)
		low, high = 13 - i * 0.45, 10 - i * 0.4
		svg.poly([(a[0] - low, a[1]), (a[0] + low, a[1]), (b[0] + high, b[1] - 2), (b[0] - high, b[1] - 2)], PALM_BARK[0] if i % 2 else PALM_BARK[1], PALM_BARK[2], 2.6)
	for x, y in ((-6, -138), (14, -136), (3, -130)):
		svg.circle(x, y, 8, "#9A6A3C", PALM_BARK[2], 2.6)
		svg.circle(x - 2, y - 3, 2.4, "#D7A86B")
	svg.save("world/tree_trunk_palm.svg")


def snow_cap(svg, cx, cy, rx, ry):
	top = cy - ry
	svg.blob([(cx - rx * 0.82, top + ry * 0.55), (cx - rx * 0.45, top + ry * 0.04), (cx + rx * 0.25, top - 1), (cx + rx * 0.78, top + ry * 0.4), (cx + rx * 0.4, top + ry * 0.62), (cx + rx * 0.08, top + ry * 0.45), (cx - rx * 0.36, top + ry * 0.72)], SNOW[0], SNOW[2], 2.2)


def snow(kind):
	svg = tree_canvas()
	rng = seeded(f"snow_{kind}")
	if kind == "palm":
		for end_x, end_y in FRONDS:
			spine = frond_line(end_x, end_y)
			points = [bezier(spine, t / 10) for t in range(2, 8)]
			svg.curve([(x, y - 6) for x, y in points], SNOW[2], 8)
			svg.curve([(x, y - 6) for x, y in points], SNOW[0], 5)
	else:
		for cx, cy, rx, ry in sorted(CROWNS[kind], key=lambda lump: lump[1]):
			if rng.random() < 0.15 and cy > -130:
				continue
			snow_cap(svg, cx, cy, rx, ry)
	svg.ellipse(2, 3, 32, 8, SNOW[0], SNOW[1], 2)
	svg.save(f"world/snow_tree_{kind}.svg")


def sapling_canvas():
	svg = Svg(-44, -72, 88, 96, 2)
	svg.weight = (1.0, 1.7)
	return svg


def sapling_soil(svg):
	svg.ellipse(2, 2, 22, 9, SHADOW, opacity=0.2)
	svg.ellipse(0, 0, 17, 7, "#B08A62", "#7A4A33", 2.2)


def stem(svg, color, core, top=-40, width=7):
	svg.curve([(0, 0), (-2, top / 2), (2, top)], color, width)
	svg.curve([(0, 0), (-2, top / 2), (2, top)], core, width * 0.45)


def sapling(kind):
	svg = sapling_canvas()
	rng = seeded(f"sapling_{kind}")
	sapling_soil(svg)
	if kind == "oak":
		stem(svg, BARK[2], BARK[0], -34)
		for x, y, r in ((-12, -30, 11), (12, -32, 11), (0, -46, 14)):
			svg.circle(x, y, r, "#7CB55A", "#3F6E3E", 2.6)
			svg.circle(x - 3, y - 4, r * 0.4, "#A8D676")
	elif kind == "pine":
		stem(svg, BARK[2], BARK[0], -20)
		for tip, half in ((-18, 22), (-32, 18), (-46, 13)):
			svg.poly([(0, tip - 20), (half, tip + 4), (half * 0.35, tip), (0, tip + 7), (-half * 0.35, tip), (-half, tip + 4)], "#4E8A56", "#2F5A40", 2.6)
			svg.poly([(0, tip - 20), (0, tip + 2), (-half * 0.8, tip + 1)], "#70A86A")
	elif kind == "birch":
		stem(svg, BIRCH_BARK[2], BIRCH_BARK[0], -52, 8)
		for y in (-10, -22, -34):
			svg.line([(-3, y), (2, y)], BIRCH_BARK[2], 2.0)
		for x, y, angle in ((-2, -30, 195), (0, -36, -15), (1, -46, 230), (2, -48, -50), (2, -52, -90)):
			leaf(svg, x, y, angle, 17, "#B6DC6E", "#5C8A3C")
	elif kind == "maple":
		stem(svg, BARK[2], BARK[0], -36)
		for x, y, r in ((-14, -28, 11), (14, -30, 11), (1, -46, 14)):
			svg.poly(star(x, y, r, r, rng, 5), "#7DB855", "#3F6E3E", 2.4)
			svg.poly(star(x - 2, y - 2, r * 0.45, r * 0.45, rng, 5), "#AEDA72")
	elif kind == "willow":
		stem(svg, BARK[2], BARK[0], -48)
		for x, drop in ((-22, 30), (-12, 34), (13, 32), (23, 26)):
			points = [(1, -46), (x * 0.8, -54), (x, -46 + drop)]
			svg.curve(points, "#4F7C3E", 6)
			svg.curve(points, "#A9CF6B", 3)
	else:
		stem(svg, PALM_BARK[2], PALM_BARK[0], -22, 11)
		for x, y, angle, length in ((2, -22, 195, 32), (2, -22, -15, 32), (2, -22, 232, 34), (2, -22, -52, 34), (2, -22, -92, 30)):
			leaf(svg, x, y, angle, length, "#6FB861", "#2F6B45")
	svg.save(f"world/sapling_{kind}.svg")


def build_trees():
	crown("birch")
	maple_crown()
	willow_crown()
	palm_crown()
	birch_trunk()
	palm_trunk()
	for kind in ("birch", "maple", "willow", "palm"):
		snow(kind)
	for kind in ("oak", "pine", "birch", "maple", "willow", "palm"):
		sapling(kind)
