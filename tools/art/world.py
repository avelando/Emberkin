import math

from svg import Svg, smooth_d, ellipse_d, capsule_d
from iso import Building, at, edge_point, WOOD, STONE, SHADOW, LINE
from buildings import HOUSE, house_roof, dormer

GREY = ("#F4F4F2", "#D2D4D0", "#8F948C", "#FFFFFF")
SNOW = ("#F4F8FF", "#C9DAF0", "#8FA3C4")
BARK = ("#B87E54", "#935C3B", "#5E3626")


def diamond(grow=0.0):
	return [(0, -32 - grow / 2), (64 + grow, 0), (0, 32 + grow / 2), (-64 - grow, 0)]


def tile_canvas():
	return Svg(-66, -34, 132, 68, 2)


def tuft_mark(svg, x, y, color, width=2.4):
	svg.line([(x - 5, y - 5), (x - 2, y), (x, y - 7), (x + 2, y), (x + 5, y - 5)], color, width)


def ground():
	svg = tile_canvas()
	svg.poly(diamond(1.2), GREY[0])
	for x, y, rx in ((-20, -8, 17), (22, 10, 20), (8, -16, 9)):
		svg.ellipse(x, y, rx, rx * 0.45, "#ECEDE9")
	for x, y in ((-30, 4), (14, -6), (6, 20), (36, 2), (-6, -17)):
		tuft_mark(svg, x, y, "#DADCD6")
	svg.save("world/ground.svg")


def dirt_path():
	svg = tile_canvas()
	svg.poly(diamond(1.2), "#D8B98C")
	for x, y, rx in ((-18, 4, 22), (20, -6, 18), (6, 16, 12)):
		svg.ellipse(x, y, rx, rx * 0.45, "#CFAD80")
	for x, y, r in ((-34, -2, 4), (-6, -16, 3), (14, 8, 5), (36, 4, 3), (-12, 14, 3.5), (24, -12, 2.5)):
		svg.ellipse(x, y, r, r * 0.6, "#E9D5B5", "#A9855F", 1.4)
	svg.save("world/path.svg")


def water():
	svg = tile_canvas()
	svg.poly(diamond(1.2), "#6FA8C9")
	svg.ellipse(-4, 2, 38, 17, "#66A0C3")
	for x, y, w in ((-28, -4, 18), (6, 12, 22), (16, -12, 14)):
		svg.curve([(x, y), (x + w / 2, y + 4), (x + w, y)], "#C9DAF0", 3)
	for x, y in ((-6, -18), (34, 4), (-20, 14)):
		svg.line([(x, y), (x + 6, y)], "#F4F8FF", 2.4)
	svg.save("world/water.svg")


def plant_canvas():
	svg = Svg(-88, -200, 176, 224, 2)
	svg.weight = (1.0, 1.7)
	return svg


CANOPY = [(0, -186), (30, -178), (50, -158), (68, -130), (66, -96), (44, -76), (14, -68), (-18, -70), (-48, -78), (-68, -102), (-66, -134), (-48, -158), (-28, -178)]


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


def clump_d(cx, cy, rx, ry, bumps):
	points = [
		(round(cx + rx * math.cos(math.tau * i / bumps), 2), round(cy + ry * math.sin(math.tau * i / bumps), 2))
		for i in range(bumps)
	]
	return scalloped(points, 7)


def clump(svg, cx, cy, rx, ry, fill, shade, light, bumps=11):
	d = clump_d(cx, cy, rx, ry, bumps)
	lower = ellipse_d(cx + rx * 0.3, cy + ry * 0.8, rx * 1.15, ry * 0.7)
	upper = ellipse_d(cx - rx * 0.3, cy - ry * 0.45, rx * 0.55, ry * 0.4)
	svg.shaded(d, fill, None, 0, [(lower, shade)], [(upper, light)])
	svg.path(d, "none", shade, 2.2, 0.75)


def leaf_flecks(svg, spots, color, opacity):
	for x, y in spots:
		svg.path(f"M{x - 7} {y - 3} Q{x - 2} {y + 7} {x + 7} {y - 2} Q{x} {y + 1} {x - 7} {y - 3} Z", color, opacity=opacity)


def canopy():
	svg = plant_canvas()
	clumps = (
		(0, -124, 66, 52, "#D4D6D2", "#BABDB6", "#E6E7E4", 13),
		(-38, -106, 37, 31, "#E2E4E0", "#C6C9C3", GREY[0], 11),
		(40, -108, 36, 30, "#DADDD8", "#BFC2BC", "#EEEFEC", 11),
		(30, -144, 37, 32, "#E8E9E6", "#CCCFC9", GREY[3], 11),
		(-28, -148, 39, 33, GREY[0], "#D4D7D1", GREY[3], 11),
		(2, -164, 34, 27, GREY[0], "#D8DBD5", GREY[3], 11),
		(4, -100, 35, 28, "#EDEEEB", "#C9CCC6", GREY[3], 11),
	)
	for cx, cy, rx, ry, _, _, _, bumps in clumps:
		d = clump_d(cx, cy, rx, ry, bumps)
		svg.under(d, GREY[2], 6)
		svg.path(d, GREY[2], GREY[2], 6)
	for entry in clumps:
		clump(svg, *entry)
	leaf_flecks(svg, ((-44, -142), (-14, -166), (12, -176), (26, -150), (-4, -112), (-46, -108), (44, -118), (-20, -134)), GREY[3], 0.9)
	leaf_flecks(svg, ((-28, -88), (20, -84), (52, -96), (48, -138), (6, -132), (-58, -118)), GREY[2], 0.45)
	svg.save("world/tree_canopy.svg")


def trunk():
	svg = plant_canvas()
	svg.ellipse(4, 0, 42, 17, SHADOW, opacity=0.2)
	d = "M-12 -96 L12 -96 Q10 -40 16 -12 Q20 -2 28 3 Q16 8 8 3 Q2 10 -6 4 Q-14 9 -27 3 Q-18 -2 -14 -12 Q-9 -40 -12 -96 Z"
	svg.shaded(d, BARK[0], BARK[2], 3, [("M4 -100 L40 -100 L40 14 L6 14 Q2 -40 4 -100 Z", BARK[1])])
	svg.curve([(-5, -56), (-3, -40), (-6, -24)], BARK[2], 2.2)
	svg.save("world/tree_trunk.svg")


def snow_tree():
	svg = plant_canvas()
	cap = smooth_d([(0, -188), (30, -180), (52, -158), (58, -142), (42, -138), (34, -146), (22, -130), (8, -142), (-8, -134), (-20, -146), (-34, -130), (-46, -140), (-62, -136), (-50, -160), (-28, -180)])
	svg.shaded(cap, SNOW[0], SNOW[2], 3, [(ellipse_d(58, -146, 30, 36), SNOW[1])])
	for x, y, rx in ((-50, -100, 17), (42, -98, 14), (-2, -96, 11)):
		svg.blob([(x - rx, y), (x - rx * 0.4, y - 9), (x + rx * 0.5, y - 8), (x + rx, y), (x, y + 3)], SNOW[0], SNOW[2], 2.4)
	svg.ellipse(2, 3, 34, 8, SNOW[0], SNOW[1], 2)
	svg.save("world/snow_tree.svg")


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
	ground()
	dirt_path()
	water()
	trunk()
	canopy()
	snow_tree()
	stump()
	sapling()
	bush()
	rock()
	snow_house(False)
	snow_house(True)
