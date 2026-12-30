import math

from svg import Svg, smooth_d, ellipse_d
from materials import seeded
from iso import Building, at, edge_point, WOOD, STONE, SHADOW, LINE
from buildings import HOUSE, house_roof, dormer

GREY = ("#F4F4F2", "#D2D4D0", "#8F948C", "#FFFFFF")
SNOW = ("#F4F8FF", "#C9DAF0", "#8FA3C4")
BARK = ("#B87E54", "#935C3B", "#5E3626")


def plant_canvas():
	svg = Svg(-88, -200, 176, 224, 2)
	svg.weight = (1.0, 1.7)
	return svg


LEAF_DEEP = "#7F877A"
LEAF_DARK = "#A3AA9D"
LEAF_MID = "#C9CEC3"
LEAF_LIGHT = "#E7EAE0"
LEAF_SHINE = "#FFFFFF"
TREE_SCALE = 1.5
CANOPIES = {
	"": ((-36, -112, 34, 29), (38, -110, 34, 29), (2, -100, 36, 28), (-32, -148, 34, 30), (34, -144, 32, 29), (0, -132, 42, 36), (2, -166, 32, 25)),
	"_b": ((-20, -92, 28, 24), (22, -96, 28, 25), (-24, -122, 29, 27), (22, -128, 30, 28), (0, -110, 34, 30), (-6, -152, 31, 29), (14, -160, 24, 24), (2, -178, 21, 19)),
}
PINE_TIERS = ((-78, 58, 40), (-104, 50, 40), (-130, 41, 38), (-154, 30, 34))


def tree_canvas():
	svg = Svg(-88, -200, 176, 224, TREE_SCALE)
	svg.weight = (1.0, 1.7)
	return svg


def leaf_mark(svg, x, y, angle, length, fill):
	a = math.radians(angle)
	ex, ey = math.cos(a) * length, math.sin(a) * length
	nx, ny = -ey * 0.5, ex * 0.5
	svg.path(f"M{x - ex:.2f} {y - ey:.2f} Q{x + nx:.2f} {y + ny:.2f} {x + ex:.2f} {y + ey:.2f} Q{x - nx:.2f} {y - ny:.2f} {x - ex:.2f} {y - ey:.2f} Z", fill)


def foliage_lump(svg, cx, cy, rx, ry, rng):
	def rim(k, dx=0.0, dy=0.0):
		points = []
		for i in range(14):
			angle = math.tau * i / 14
			reach = k * (1.08 if i % 2 else 0.9) * rng.uniform(0.96, 1.05)
			points.append((cx + dx + math.cos(angle) * rx * reach, cy + dy + math.sin(angle) * ry * reach))
		return smooth_d(points)
	svg.path(rim(1.04, 2, 4), LEAF_DEEP, opacity=0.85)
	svg.path(rim(1.0), LEAF_DARK)
	svg.path(rim(0.82, -rx * 0.1, -ry * 0.14), LEAF_MID)
	svg.path(rim(0.5, -rx * 0.24, -ry * 0.32), LEAF_LIGHT, opacity=0.85)
	for _ in range(int(rx * ry / 24)):
		angle, reach = rng.uniform(0, math.tau), math.sqrt(rng.uniform(0.0, 1.0))
		x, y = cx + math.cos(angle) * rx * reach * 0.98, cy + math.sin(angle) * ry * reach * 0.98
		facing = (x - cx) / rx * 0.55 + (y - cy) / ry
		if facing < -0.55:
			color = rng.choice((LEAF_SHINE, LEAF_LIGHT))
		elif facing < 0.05:
			color = rng.choice((LEAF_LIGHT, LEAF_MID, LEAF_DARK))
		else:
			color = rng.choice((LEAF_DARK, LEAF_MID, LEAF_DEEP))
		leaf_mark(svg, x, y, rng.uniform(10, 60), rng.uniform(4.0, 6.2), color)


def canopy(suffix):
	svg = tree_canvas()
	rng = seeded(f"canopy{suffix}")
	lumps = CANOPIES[suffix]
	for cx, cy, rx, ry in lumps:
		svg.ellipse(cx, cy, rx + 3.5, ry + 3.5, "#6E756A")
	for lump in lumps:
		foliage_lump(svg, *lump, rng)
	svg.save(f"world/tree_canopy{suffix}.svg")


def pine_outline(tip_y, half, height, rng):
	points = [(0, tip_y - height * 0.62)]
	points.append((half * 0.55, tip_y - height * 0.05))
	for i in range(9):
		t = i / 8
		points.append((half * (1 - 2 * t), tip_y + height * (0.34 if i % 2 else 0.18) + rng.uniform(-2, 2)))
	points.append((-half * 0.55, tip_y - height * 0.05))
	return points


def pine():
	svg = tree_canvas()
	rng = seeded("pine")
	for tip_y, half, height in PINE_TIERS:
		outline = pine_outline(tip_y, half, height, rng)
		svg.poly([(x, y + 6) for x, y in outline], LEAF_DEEP, opacity=0.7)
		svg.poly(outline, LEAF_MID, "#6E756A", 3.5)
		svg.poly([outline[0], outline[1], outline[2], outline[4], (2, tip_y - height * 0.2)], LEAF_DARK)
		svg.poly([outline[0], outline[-1], outline[-2], (-half * 0.35, tip_y - height * 0.05)], LEAF_LIGHT)
		for _ in range(int(half * 1.3)):
			t = rng.uniform(0.15, 1.0)
			x = rng.uniform(-half, half) * t * 0.9
			y = tip_y - height * 0.6 * (1 - t) + rng.uniform(-3, height * 0.14 * t)
			color = rng.choice((LEAF_LIGHT, LEAF_MID, LEAF_MID, LEAF_DARK)) if x < 0 else rng.choice((LEAF_DARK, LEAF_DEEP, LEAF_MID))
			leaf_mark(svg, x, y, 60 if x < 0 else 120, rng.uniform(3.5, 5.2), color)
	svg.save("world/tree_canopy_c.svg")


def trunk():
	svg = tree_canvas()
	rng = seeded("trunk")
	svg.ellipse(8, 2, 46, 18, SHADOW, opacity=0.22)
	d = "M-13 -100 L13 -100 Q10 -44 17 -14 Q22 -3 31 3 Q19 8 9 4 Q3 11 -5 5 Q-14 10 -30 4 Q-19 -3 -15 -14 Q-9 -44 -13 -100 Z"
	svg.shaded(d, BARK[0], BARK[2], 3, [("M3 -110 L40 -110 L40 14 L5 14 Q1 -44 3 -110 Z", BARK[1])], [("M-13 -110 L-6 -110 Q-5 -44 -14 2 L-30 6 Q-10 -30 -13 -110 Z", "#D39C6E")])
	for x in (-8, -2, 5, 10):
		points = [(x * 0.9 + rng.uniform(-1.5, 1.5), y) for y in (-92, -70, -48, -28, -8)]
		svg.curve(points, BARK[2], 1.8, 0.85)
		svg.curve([(px - 2, py) for px, py in points[1:4]], "#D39C6E", 1.2, 0.8)
	svg.ellipse(-2, -46, 4, 6, BARK[2])
	svg.ellipse(-2, -46, 1.8, 3, "#3F231A")
	for x, y in ((-24, 4), (27, 3), (2, 8)):
		for dx in (-4, 0, 4):
			svg.line([(x + dx, y), (x + dx * 1.6, y - 7)], "#6FA852", 2.2)
	svg.save("world/tree_trunk.svg")


def snow_tree(suffix):
	svg = tree_canvas()
	rng = seeded(f"snow{suffix}")
	if suffix == "_c":
		for tip_y, half, height in PINE_TIERS:
			top = tip_y - height * 0.62
			svg.blob([(0, top - 3), (half * 0.42, top + height * 0.42), (half * 0.62, top + height * 0.72), (half * 0.3, top + height * 0.62), (half * 0.05, top + height * 0.8), (-half * 0.3, top + height * 0.6), (-half * 0.66, top + height * 0.74), (-half * 0.4, top + height * 0.4)], SNOW[0], SNOW[2], 2.4, tension=0.6)
	else:
		for cx, cy, rx, ry in sorted(CANOPIES[suffix], key=lambda lump: lump[1]):
			if rng.random() < 0.2 and cy > -130:
				continue
			top = cy - ry
			svg.blob([(cx - rx * 0.82, top + ry * 0.55), (cx - rx * 0.45, top + ry * 0.04), (cx + rx * 0.25, top - 1), (cx + rx * 0.78, top + ry * 0.4), (cx + rx * 0.4, top + ry * 0.62), (cx + rx * 0.08, top + ry * 0.45), (cx - rx * 0.36, top + ry * 0.72)], SNOW[0], SNOW[2], 2.2)
			svg.ellipse(cx + rx * 0.38, top + ry * 0.34, rx * 0.2, ry * 0.12, SNOW[1])
	svg.ellipse(2, 3, 36, 9, SNOW[0], SNOW[1], 2)
	svg.save(f"world/snow_tree{suffix}.svg")


def stump():
	svg = plant_canvas()
	svg.ellipse(4, 2, 34, 14, SHADOW, opacity=0.2)
	d = "M-20 -28 L20 -28 Q18 -10 22 -4 Q26 2 32 6 Q18 10 10 7 Q0 13 -10 7 Q-20 10 -31 5 Q-22 0 -20 -6 Z"
	svg.shaded(d, BARK[0], BARK[2], 3, [("M6 -40 L40 -40 L40 16 L10 16 Z", BARK[1])])
	svg.ellipse(0, -28, 20, 10, "#EBC08C", BARK[2], 3)
	svg.ellipse(1, -28, 12, 6, "none", WOOD[0], 1.8)
	svg.ellipse(2, -28, 5, 2.5, "none", WOOD[0], 1.8)
	svg.save("world/stump.svg")


def leaf(svg, x, y, angle, length, fill, line):
	a = math.radians(angle)
	ex, ey = x + math.cos(a) * length, y + math.sin(a) * length
	nx, ny = -math.sin(a) * length * 0.42, math.cos(a) * length * 0.42
	mx, my = (x + ex) / 2, (y + ey) / 2
	svg.path(f"M{x} {y} Q{mx + nx} {my + ny} {ex} {ey} Q{mx - nx} {my - ny} {x} {y} Z", fill, line, 2.4)


def sapling():
	svg = plant_canvas()
	svg.ellipse(2, 2, 22, 9, SHADOW, opacity=0.2)
	svg.ellipse(0, 0, 17, 7, "#B08A62", "#7A4A33", 2.2)
	svg.curve([(0, 0), (-2, -20), (2, -40)], BARK[2], 7)
	svg.curve([(0, 0), (-2, -20), (2, -40)], BARK[0], 3)
	for x, y, angle, length in ((-1, -20, 200, 24), (-1, -26, -20, 26), (2, -40, 235, 24), (2, -40, -55, 26)):
		leaf(svg, x, y, angle, length, "#8CC56B", "#3F7A55")
	svg.save("world/sapling.svg")


def scalloped(points, bulge):
	d = f"M{points[0][0]} {points[0][1]}"
	for i in range(len(points)):
		a = points[i]
		b = points[(i + 1) % len(points)]
		mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
		dx, dy = b[0] - a[0], b[1] - a[1]
		length = math.hypot(dx, dy)
		d += f" Q{mx + dy / length * bulge:.2f} {my - dx / length * bulge:.2f} {b[0]} {b[1]}"
	return d + " Z"


def bush():
	svg = plant_canvas()
	svg.ellipse(3, 1, 40, 14, SHADOW, opacity=0.2)
	shape = [(0, -50), (20, -44), (36, -28), (36, -6), (18, 4), (-4, 7), (-24, 3), (-38, -10), (-34, -30), (-20, -44)]
	d = scalloped(shape, 7)
	shade = smooth_d([(30, -44), (60, -20), (50, 20), (-30, 20), (-14, -6), (14, -12), (26, -26)])
	svg.shaded(d, GREY[0], GREY[2], 3, [(shade, GREY[1])], [(ellipse_d(-14, -34, 15, 10), GREY[3])])
	for x, y in ((-14, -18), (10, -28), (4, -8)):
		svg.curve([(x - 7, y), (x, y + 5), (x + 7, y - 1)], GREY[2], 2.2, 0.6)
	svg.save("world/bush.svg")


def rock():
	svg = plant_canvas()
	svg.ellipse(4, 2, 40, 14, SHADOW, opacity=0.2)
	d = smooth_d([(-36, -4), (-28, -28), (-6, -42), (18, -36), (32, -18), (38, -2), (16, 8), (-16, 8)], True, 0.7)
	svg.shaded(d, STONE[1], STONE[3], 3, [("M14 -50 L60 -30 L60 20 L-10 20 L16 -8 Z", STONE[2])], [(ellipse_d(-12, -30, 17, 9), STONE[0])])
	svg.curve([(2, -20), (8, -12), (5, -4)], STONE[3], 2)
	small = smooth_d([(20, 4), (28, -10), (42, -9), (48, 4), (34, 9)], True, 0.8)
	svg.shaded(small, STONE[1], STONE[3], 2.6, [("M36 -20 L60 -20 L60 20 L34 20 Z", STONE[2])])
	svg.save("world/rock.svg")


def roof_snow(svg, corners, depth, waves, sag=7):
	eave_left, eave_right, ridge_right, ridge_left = corners
	sides = ((eave_left, ridge_left), (eave_right, ridge_right))

	def point(t, down):
		left, right = (edge_point(eave, ridge, 1 - down, sag) for eave, ridge in sides)
		return (left[0] + (right[0] - left[0]) * t, left[1] + (right[1] - left[1]) * t)

	steps = waves * 2
	lower = [point(1 - i / steps, depth + (0.11 if i % 2 else -0.06)) for i in range(steps + 1)]
	ridge_a, ridge_b = point(0, 0), point(1, 0)
	right_edge = [point(1, depth * k / 4) for k in range(1, 4)]
	left_edge = [point(0, depth * k / 4) for k in range(3, 0, -1)]
	d = f"M{ridge_a[0]:.2f} {ridge_a[1] - 6:.2f} L{ridge_b[0]:.2f} {ridge_b[1] - 6:.2f}"
	for x, y in right_edge + [lower[0]]:
		d += f" L{x:.2f} {y:.2f}"
	for i in range(1, steps, 2):
		d += f" Q{lower[i][0]:.2f} {lower[i][1] + 6:.2f} {lower[i + 1][0]:.2f} {lower[i + 1][1]:.2f}"
	for x, y in left_edge:
		d += f" L{x:.2f} {y:.2f}"
	d += " Z"
	svg.path(d, SNOW[0], SNOW[2], LINE)
	svg.line([(ridge_a[0] + 8, ridge_a[1] + 4), (ridge_b[0] - 8, ridge_b[1] + 4)], SNOW[1], 4)


def snow_house(with_dormer):
	svg = Building(2, 320)
	front, back = house_roof(svg).corners()
	roof_snow(svg, front, 0.48, 5)
	name = "snow_house"
	if with_dormer:
		small = dormer(svg)
		side, other = small.corners()
		for eave_a, eave_b, ridge_b, ridge_a in (side, other):
			roof_snow(svg, [eave_a, eave_b, ridge_b, ridge_a], 0.4, 2)
		name = "snow_house_level_3"
	svg.save(f"world/{name}.svg")


def build_world():
	trunk()
	canopy("")
	canopy("_b")
	pine()
	for suffix in ("", "_b", "_c"):
		snow_tree(suffix)
	stump()
	sapling()
	bush()
	rock()
	snow_house(False)
	snow_house(True)
