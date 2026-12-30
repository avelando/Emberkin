import math

from svg import poly_d, smooth_d, ellipse_d
from iso import (
	Building, Gable, at, sw_face, se_face, slope, mix, rake_points,
	WOOD, TIMBER, CREAM, STONE, ROOF, BLUE, LEAF, STRAW, PINK, EMBER, GLASS, SHADOW, LINE,
)

DIRT = ("#D8B98C", "#A9855F")
GRASS_PATCH = ("#B7C77C", "#8A9C55")
PAVE = ("#DCD0C0", "#A89A8C")


def cat(svg, x, y, coat=("#F2A65A", "#D98536", "#7A4320"), facing=1):
	svg.curve([(x - 9 * facing, y - 3), (x - 20 * facing, y - 4), (x - 19 * facing, y - 17)], coat[2], 7.5)
	svg.curve([(x - 9 * facing, y - 3), (x - 20 * facing, y - 4), (x - 19 * facing, y - 17)], coat[0], 4.5)
	svg.blob([(x - 11, y), (x - 9, y - 14), (x, y - 20), (x + 9, y - 14), (x + 11, y), (x, y + 2)], coat[0], coat[2], 1.8)
	svg.ellipse(x + 1 * facing, y - 6, 5, 7, "#FFF3DC")
	for side in (-1, 1):
		svg.path(f"M{x + 2 * facing + side * 3} {y - 31} L{x + 2 * facing + side * 10} {y - 37} L{x + 2 * facing + side * 11} {y - 25} Z", coat[0], coat[2], 1.8)
	svg.ellipse(x + 2 * facing, y - 24, 11.5, 9.5, coat[0], coat[2], 1.8)
	for side in (-1, 1):
		svg.curve([(x + 2 * facing + side * 6, y - 25), (x + 2 * facing + side * 4, y - 23), (x + 2 * facing + side * 2, y - 25)], coat[2], 1.8)
	svg.circle(x + 2 * facing, y - 20.5, 1.5, "#E8787E")
	svg.line([(x - 3 * facing, y - 33), (x - 3 * facing, y - 29)], coat[1], 2.4)


def mug(svg, x, y, color=("#6FA8C9", "#2A3F5E")):
	svg.ellipse(x + 8, y - 7, 4, 4, "none", color[1], 4)
	svg.path(f"M{x - 7} {y - 13} L{x + 7} {y - 13} L{x + 6} {y} Q{x} {y + 4} {x - 6} {y} Z", color[0], color[1], 2)
	svg.ellipse(x, y - 13, 7, 3, "#7A4A33", color[1], 1.6)
	svg.curve([(x - 1, y - 18), (x + 3, y - 23), (x - 1, y - 28)], "#FFF3DC", 2.4, 0.8)


def lantern(svg, x, y):
	svg.glow(x, y - 8, 30, 26, "#FFC35C", 0.55)
	svg.path(f"M{x - 7} {y - 15} L{x + 7} {y - 15} L{x + 8} {y} L{x - 8} {y} Z", "#FFD98A", "#4E2E24", 2.2)
	svg.path(f"M{x - 9} {y - 15} Q{x} {y - 25} {x + 9} {y - 15} Z", "#8D8490", "#4E2E24", 2)
	svg.line([(x, y - 14), (x, y - 1)], "#4E2E24", 1.6)


def pot(svg, x, y, flower="#E8A0A8"):
	for dx, dy in ((-7, -20), (1, -26), (8, -18)):
		svg.line([(x, y - 10), (x + dx, y + dy)], LEAF[2], 2.4)
		svg.circle(x + dx, y + dy, 4.6, flower, "#8F4C5C", 1.2)
		svg.circle(x + dx, y + dy, 1.6, "#FFE3A3")
	svg.path(f"M{x - 9} {y - 12} L{x + 9} {y - 12} L{x + 7} {y} Q{x} {y + 4} {x - 7} {y} Z", ROOF[0], ROOF[3], 2)
	svg.path(f"M{x - 11} {y - 15} h22 v5 h-22 Z", ROOF[0], ROOF[3], 2)


def tri(colors):
	return (colors[0], colors[1], colors[3])


def tuft(svg, u, v, color="#5FA05A", edge="#35603F"):
	x, y = at(u, v)
	svg.path(f"M{x - 9} {y} Q{x - 9} {y - 9} {x - 5} {y - 12} Q{x - 3} {y - 7} {x} {y - 15} Q{x + 3} {y - 8} {x + 7} {y - 11} Q{x + 10} {y - 6} {x + 9} {y} Z", color, edge, 1.8)


def pebble(svg, u, v, r=6):
	x, y = at(u, v)
	svg.ellipse(x, y - r * 0.3, r, r * 0.65, STONE[1], STONE[3], 1.8)


def bush(svg, u, v, r=13, flowers=None):
	x, y = at(u, v)
	for dx, dy, k in ((-r * 0.8, -r * 0.5, 0.75), (r * 0.8, -r * 0.5, 0.75), (0, -r * 0.95, 1.0)):
		svg.circle(x + dx, y + dy, r * k, LEAF[1], LEAF[3], 2)
	svg.circle(x - 3, y - r * 1.2, r * 0.5, LEAF[0])
	if flowers:
		for dx, dy in ((-r * 0.8, -r * 0.7), (2, -r * 1.3), (r * 0.9, -r * 0.4), (-2, -r * 0.5)):
			svg.circle(x + dx, y + dy, 3, flowers)


def barrel(svg, u, v, radius=14, height=30):
	svg.cylinder(u, v, 0, radius, height, WOOD[1], WOOD[0], WOOD[3])
	x, y = at(u, v)
	for h in (height * 0.25, height * 0.75):
		svg.path(f"M{x - radius} {y - h} A{radius} {radius / 2} 0 0 0 {x + radius} {y - h}", "none", STONE[3], 3.4)
	svg.ellipse(x, y - height, radius * 0.6, radius * 0.3, "none", WOOD[2], 1.6)


def crate(svg, u, v, size=0.34, h=26, base=0):
	svg.box(u, u + size, v, v + size, base, base + h, (WOOD[0], WOOD[1], WOOD[3]))
	for face in (sw_face(svg, v, u, u + size), se_face(svg, u, v, v + size)):
		face.rect(0.05, size - 0.05, base + 5, base + h - 5, "none", WOOD[2], 2.4)
		face.line([(0.05, base + 5), (size - 0.05, base + h - 5)], WOOD[2], 2.4)


def sack(svg, u, v, color=CREAM):
	x, y = at(u, v)
	svg.path(f"M{x - 15} {y} Q{x - 19} {y - 17} {x - 7} {y - 24} L{x - 9} {y - 31} L{x + 9} {y - 31} L{x + 7} {y - 24} Q{x + 19} {y - 17} {x + 15} {y} Q{x} {y + 6} {x - 15} {y} Z", color[1], color[3], 2.2)
	svg.line([(x - 8, y - 24), (x + 8, y - 24)], ROOF[1], 3.4)


def flame(svg, x, y, scale):
	def shape(k, lift):
		s = scale * k
		return (
			f"M{x} {y - 74 * s - lift} C{x + 6 * s} {y - 54 * s - lift} {x + 26 * s} {y - 48 * s - lift} {x + 24 * s} {y - 34 * s - lift} "
			f"C{x + 34 * s} {y - 38 * s - lift} {x + 36 * s} {y - 46 * s - lift} {x + 34 * s} {y - 52 * s - lift} "
			f"C{x + 48 * s} {y - 30 * s - lift} {x + 40 * s} {y + 2 * s - lift} {x} {y + 4 * s - lift} "
			f"C{x - 40 * s} {y + 2 * s - lift} {x - 46 * s} {y - 24 * s - lift} {x - 30 * s} {y - 48 * s - lift} "
			f"C{x - 28 * s} {y - 36 * s - lift} {x - 22 * s} {y - 30 * s - lift} {x - 18 * s} {y - 30 * s - lift} "
			f"C{x - 24 * s} {y - 52 * s - lift} {x - 6 * s} {y - 60 * s - lift} {x} {y - 74 * s - lift} Z"
		)
	svg.path(shape(1.0, 0), EMBER[0], EMBER[3], 3)
	svg.path(shape(0.68, -1), EMBER[1])
	svg.path(shape(0.38, -1), EMBER[2])


def campfire():
	svg = Building(2, 190)
	svg.ground(DIRT[0], DIRT[1])
	tuft(svg, 1.9, 1.8)
	cx, cy = at(1, 1)
	svg.ellipse(cx, cy, 82, 41, "#C9A578")
	svg.log((1.82, 0.62, 10), (1.82, 1.42, 10), 11)
	svg.log((0.62, 1.82, 10), (1.42, 1.82, 10), 11)
	svg.ellipse(cx, cy, 56, 29, "#FFB347", opacity=0.35)
	ring = [(cx + 42 * math.cos(math.radians(a)), cy + 22 * math.sin(math.radians(a))) for a in range(0, 360, 30)]
	for x, y in [p for p in ring if p[1] <= cy]:
		svg.ellipse(x, y - 4, 13, 10, STONE[2], STONE[3], 2.2)
	svg.ellipse(cx, cy - 2, 32, 15, "#5B3B3A")
	svg.log((0.72, 1.02, 7), (1.26, 0.96, 18), 8, TIMBER)
	svg.log((1.02, 0.72, 7), (0.98, 1.26, 18), 8, TIMBER)
	flame(svg, cx, cy - 12, 1.12)
	svg.log((0.76, 1.22, 7), (1.16, 0.9, 16), 7, TIMBER)
	for x, y in [p for p in ring if p[1] > cy]:
		svg.ellipse(x, y - 4, 14, 11, STONE[1], STONE[3], 2.2)
		svg.ellipse(x - 3, y - 8, 6, 3.5, STONE[0])
	for x, y, r in ((-20, -108, 3.5), (18, -122, 2.8), (32, -92, 2.4), (-32, -86, 2.2)):
		svg.circle(cx + x, cy + y, r, "#FFB347", "#F2703D", 1.5)
	svg.log((0.62, 0.2, 10), (1.28, 0.2, 10), 11)
	svg.log((0.2, 0.62, 10), (0.2, 1.28, 10), 11)
	mx, my = at(0.42, 0.42)
	mug(svg, mx - 7, my + 2)
	mug(svg, mx + 12, my + 7, ("#E8A0A8", "#7C3E50"))
	kx, ky = at(1.62, 0.34)
	svg.ellipse(kx, ky, 17, 8, STONE[1], STONE[3], 1.8)
	svg.path(f"M{kx - 11} {ky - 3} Q{kx - 14} {ky - 22} {kx} {ky - 22} Q{kx + 14} {ky - 22} {kx + 11} {ky - 3} Q{kx} {ky + 2} {kx - 11} {ky - 3} Z", BLUE[1], BLUE[3], 2)
	svg.path(f"M{kx - 12} {ky - 14} L{kx - 22} {ky - 21} L{kx - 11} {ky - 8} Z", BLUE[1], BLUE[3], 2)
	svg.path(f"M{kx - 8} {ky - 21} Q{kx} {ky - 36} {kx + 8} {ky - 21}", "none", TIMBER[3], 3.4)
	svg.ellipse(kx - 4, ky - 16, 3, 5, "#FFFFFF", opacity=0.4)
	cat(svg, *at(0.3, 1.66), facing=-1)
	pebble(svg, 0.22, 1.7)
	tuft(svg, 1.72, 0.2)
	svg.save("buildings/campfire/level_1.svg")


HOUSE = {"u0": 0.38, "u1": 1.68, "v0": 0.4, "v1": 1.6, "wall": 84, "rise": 60}


def house_roof(svg):
	return Gable(svg, HOUSE["u0"], HOUSE["u1"], HOUSE["v0"], HOUSE["v1"], HOUSE["wall"], HOUSE["rise"], "u", 0.16)


def chimney(svg, smoke):
	u, v = 0.74, 1.14
	svg.box(u, u + 0.26, v, v + 0.26, 104, 164, (STONE[1], STONE[2], STONE[3]), top=False)
	svg.box(u - 0.04, u + 0.3, v - 0.04, v + 0.3, 164, 172, (STONE[0], STONE[1], STONE[3]))
	if smoke:
		x, y = at(u + 0.13, v + 0.13, 174)
		for dx, dy, r in ((2, -10, 8), (12, -24, 11), (6, -44, 14)):
			svg.circle(x + dx, y + dy, r, "#F4F8FF", "#C9DAF0", 2)


def dormer(svg):
	v0, wall = HOUSE["v0"], HOUSE["wall"]
	du0, du1 = 0.72, 1.34
	base_v = v0 + 0.08
	base_h = wall + 5
	top_h = base_h + 30
	roof = Gable(svg, du0, du1, base_v, base_v + 0.52, top_h, 22, "v", 0.1)
	roof.back(BLUE)
	svg.iso_poly([(du0, base_v, base_h), (du0, base_v + 0.33, top_h), (du0, base_v, top_h)], CREAM[1], CREAM[3])
	svg.iso_poly([(du1, base_v, base_h), (du0, base_v, base_h), (du0, base_v, top_h), (du1, base_v, top_h)], CREAM[0], CREAM[3])
	roof.gable(CREAM[0], CREAM[3])
	sw_face(svg, base_v, du0, du1).window(0.17, 0.45, base_h + 7, base_h + 29)
	roof.front(BLUE, 2)
	roof.rake(CREAM[0], CREAM[3])
	return roof


def house(level):
	svg = Building(2, 320)
	u0, u1, v0, v1, wall = HOUSE["u0"], HOUSE["u1"], HOUSE["v0"], HOUSE["v1"], HOUSE["wall"]
	svg.ground(GRASS_PATCH[0], GRASS_PATCH[1])
	for i, t in enumerate((0.3, 0.17, 0.04)):
		x, y = at(1.3, t)
		svg.ellipse(x, y, 14 - i, 7, STONE[0], STONE[2], 1.8)
	svg.shadow(u0 - 0.2, u1 + 0.05, v0 - 0.2, v1)
	if level >= 3:
		for k in range(1, 9):
			svg.post(1.92, 0.09 + k * 0.23, 0, 18, 4.5, CREAM[0], CREAM[3])
		svg.beam((1.92, 0.09, 13), (1.92, 1.93, 13), 3.5, CREAM[0], CREAM[3])
	roof = house_roof(svg)
	roof.back(ROOF)
	left = sw_face(svg, v0, u0, u1)
	right = se_face(svg, u0, v0, v1)
	svg.box(u0, u1, v0, v1, 0, wall, (CREAM[0], CREAM[1], CREAM[3]), top=False)
	left.stones(14)
	right.stones(14, (STONE[1], STONE[2], STONE[3], STONE[3]))
	roof.gable(CREAM[1], CREAM[3])
	for face, length, color in ((left, u1 - u0, WOOD), (right, v1 - v0, TIMBER)):
		for t in (0.03, length - 0.03):
			face.line([(t, 13), (t, wall)], color[2], 7)
		face.line([(0, wall - 3), (length, wall - 3)], color[2], 6)
	left.door(0.16, 0.58, 66)
	left.window(0.82, 1.1, 34, 62, box=level >= 2, shutters=WOOD if level >= 2 else None)
	right.window(0.45, 0.77, 34, 62, box=level >= 3, shutters=TIMBER if level >= 3 else None)
	gx, gy = right.point(0.6, wall + 20)
	svg.circle(gx, gy, 11, CREAM[0], CREAM[3], 2.2)
	svg.circle(gx, gy, 7, GLASS, CREAM[3], 1.4)
	svg.line([(gx - 7, gy), (gx + 7, gy)], CREAM[0], 2)
	svg.line([(gx, gy - 7), (gx, gy + 7)], CREAM[0], 2)
	roof.front(ROOF)
	roof.rake(CREAM[0], CREAM[3])
	if level >= 2:
		chimney(svg, True)
		svg.box(u1 - 0.66, u1 - 0.06, v0 - 0.24, v0, 0, 7, (WOOD[0], WOOD[1], WOOD[3]))
		for t in (0.2, 0.36, 0.52):
			svg.iso_line([(u1 - t, v0 - 0.24, 7), (u1 - t, v0, 7)], WOOD[2], 1.8)
		lx, ly = left.point(0.7, 52)
		svg.line([(lx, ly - 14), (lx, ly - 8)], TIMBER[3], 2)
		svg.ellipse(lx, ly, 6, 8, GLASS, TIMBER[3], 2)
		bush(svg, 0.24, 1.66, 11, "#FFE3A3")
		mail_x, mail_y = at(1.62, 0.1)
		svg.line([(mail_x, mail_y), (mail_x, mail_y - 18)], TIMBER[3], 5)
		svg.path(f"M{mail_x - 9} {mail_y - 17} v-8 q9 -10 18 0 v8 Z", BLUE[0], BLUE[3], 2)
	if level >= 3:
		dormer(svg)
		for k in range(7):
			u = 1.9 - k * 0.18
			if u > 1.62 or u < 1.0:
				svg.post(u, 0.09, 0, 18, 4.5, CREAM[0], CREAM[3])
		svg.beam((1.92, 0.09, 13), (1.64, 0.09, 13), 3.5, CREAM[0], CREAM[3])
		svg.beam((0.98, 0.09, 13), (0.64, 0.09, 13), 3.5, CREAM[0], CREAM[3])
		ax, ay = at(u1 + 0.1, (v0 + v1) / 2, wall + HOUSE["rise"])
		svg.line([(ax, ay), (ax, ay - 34)], TIMBER[3], 4)
		svg.path(f"M{ax} {ay - 34} L{ax + 26} {ay - 27} L{ax} {ay - 19} Z", EMBER[1], EMBER[3], 2.2)
		bush(svg, 0.2, 0.55, 10, "#E8A0A8")
		barrel(svg, 0.18, 1.2, 11, 22)
	else:
		tuft(svg, 0.2, 0.5)
	tuft(svg, 1.6, 0.14)
	pebble(svg, 0.14, 0.9, 5)
	pot(svg, *at(1.02, 0.18))
	if level >= 2:
		cat(svg, *at(0.16, 0.34), facing=-1)
	svg.save(f"buildings/house/level_{level}.svg")


def lumber_hut():
	svg = Building(2, 295)
	svg.ground(DIRT[0], DIRT[1])
	u0, u1, v0, v1 = 0.55, 1.8, 0.78, 1.85
	tuft(svg, 1.9, 1.9)
	svg.shadow(u0 - 0.15, u1, v0 - 0.15, v1)
	um = (u0 + u1) / 2
	apex = 152
	svg.iso_poly([(u1 + 0.1, v0 - 0.08, 0), (u1 + 0.1, v1 + 0.1, 0), (um, v1 + 0.1, apex), (um, v0 - 0.08, apex)], LEAF[0], LEAF[3])
	svg.iso_poly([(u1 - 0.04, v0, 0), (u0 + 0.04, v0, 0), (um, v0, apex - 8)], WOOD[0], WOOD[3])
	face = sw_face(svg, v0, u0, u1)
	for t in (0.25, 0.4, 0.8, 0.95):
		top = (apex - 8) * (1 - abs(t - 0.6) / 0.56)
		face.line([(t, 0), (t, top)], WOOD[2], 2)
	face.door(0.38, 0.82, 74, TIMBER, WOOD, 16)
	wx, wy = face.point(0.6, 101)
	svg.circle(wx, wy, 10, WOOD[0], WOOD[3], 2.2)
	svg.circle(wx, wy, 6.5, GLASS, WOOD[3], 1.6)
	slope(svg, (u0 - 0.1, v0 - 0.08, 0), (u0 - 0.1, v1 + 0.1, 0), (um, v1 + 0.1, apex), (um, v0 - 0.08, apex), LEAF[1], LEAF[2], LEAF[3], 6, False, sag=9, thick=0)
	for a, b in (((u1 + 0.1, v0 - 0.1, 0), (um - 0.1, v0 - 0.1, apex + 20)), ((u0 - 0.1, v0 - 0.1, 0), (um + 0.1, v0 - 0.1, apex + 20))):
		svg.beam(a, b, 9, TIMBER[0], TIMBER[3])
	svg.beam((um, v0 - 0.1, apex), (um, v1 + 0.1, apex), 8, TIMBER[0], TIMBER[3])
	for row, count, base in ((0, 2, 11), (1, 1, 29)):
		for i in range(count):
			u = 1.86 - row * 0.11 - i * 0.22
			svg.log((u, 0.28, base), (u, 0.56, base), 10.5)
	for row, count, base in ((0, 3, 11), (1, 2, 29), (2, 1, 47)):
		for i in range(count):
			v = 0.72 + i * 0.27 + row * 0.135
			svg.log((0.24, v, base), (0.54, v, base), 11)
	sx, sy = at(0.4, 0.32)
	svg.cylinder(0.4, 0.32, 0, 20, 20, WOOD[2], "#EBC08C", WOOD[3])
	svg.ellipse(sx, sy - 20, 10, 5, "none", WOOD[0], 2)
	svg.line([(sx + 2, sy - 24), (sx + 34, sy - 56)], TIMBER[3], 9)
	svg.line([(sx + 2, sy - 24), (sx + 34, sy - 56)], WOOD[0], 4.5)
	svg.path(f"M{sx - 12} {sy - 26} Q{sx - 8} {sy - 44} {sx + 2} {sy - 42} L{sx + 13} {sy - 30} L{sx + 2} {sy - 20} Z", STONE[1], STONE[3], 2.4)
	for u, v in ((0.7, 0.18), (0.22, 1.75)):
		tuft(svg, u, v)
	pebble(svg, 0.9, 0.2, 5)
	lx, ly = at(1.02, 0.2)
	lantern(svg, lx, ly)
	svg.save("buildings/lumber_hut/level_1.svg")


def warehouse():
	svg = Building(3, 370)
	svg.ground(PAVE[0], PAVE[1])
	for u, v in ((2.8, 1.6), (0.15, 2.75)):
		tuft(svg, u, v)
	u0, u1, v0, v1 = 0.5, 2.55, 0.72, 2.72
	wall = 92
	svg.shadow(u0 - 0.2, u1 + 0.1, v0 - 0.2, v1)
	um = (u0 + u1) / 2
	o = 0.14
	profile = [(u0 - o, wall - 6), (u0 + 0.3, wall + 62), (um, wall + 96), (u1 - 0.3, wall + 62), (u1 + o, wall - 6)]
	front_v, back_v = v0 - 0.12, v1 + 0.1
	svg.box(u0, u1, v0, v1, 0, wall, (ROOF[0], ROOF[1], ROOF[3]), top=False)
	for a, b, fill in ((4, 3, BLUE[0]), (3, 2, BLUE[0])):
		pa, pb = profile[a], profile[b]
		slope(svg, (pa[0], front_v, pa[1]), (pa[0], back_v, pa[1]), (pb[0], back_v, pb[1]), (pb[0], front_v, pb[1]), fill, BLUE[1], BLUE[3], 3, False, sag=2, thick=0)
	gable = [(u1, v0, wall), (u1 - 0.3, v0, wall + 58), (um, v0, wall + 90), (u0 + 0.3, v0, wall + 58), (u0, v0, wall)]
	svg.iso_poly(gable, ROOF[0], ROOF[3])
	face = sw_face(svg, v0, u0, u1)
	side = se_face(svg, u0, v0, v1)
	width = u1 - u0
	face.stones(13)
	side.stones(13, (STONE[1], STONE[2], STONE[3], STONE[3]))
	face.planks(14, wall, ROOF[1], 0.17)
	side.planks(14, wall, ROOF[2], 0.17)
	for t in (0.04, width - 0.04):
		face.line([(t, 0), (t, wall)], CREAM[0], 7)
	for t in (0.04, v1 - v0 - 0.04):
		side.line([(t, 0), (t, wall)], CREAM[1], 7)
	face.line([(0, wall), (width, wall)], CREAM[0], 7)
	side.line([(0, wall), (v1 - v0, wall)], CREAM[1], 7)
	mid = width / 2
	face.rect(mid - 0.56, mid + 0.56, 0, 80, CREAM[0], CREAM[3], 2.4)
	for a, b in ((mid - 0.5, mid - 0.02), (mid + 0.02, mid + 0.5)):
		face.rect(a, b, 2, 74, WOOD[1], WOOD[3], 2)
		face.line([(a + 0.04, 6), (b - 0.04, 70)], CREAM[0], 4)
		face.line([(a + 0.04, 70), (b - 0.04, 6)], CREAM[0], 4)
		face.rect(a + 0.03, b - 0.03, 5, 71, "none", CREAM[0], 4)
	face.arch(mid - 0.22, mid + 0.22, 114, 154, 16, CREAM[0], CREAM[3])
	face.arch(mid - 0.16, mid + 0.16, 117, 148, 12, "#5B3B3A", CREAM[3], 1.6)
	face.rect(mid - 0.16, mid + 0.16, 117, 128, STRAW[0], STRAW[3], 1.6)
	side.window(0.35, 0.68, 40, 66)
	side.window(1.3, 1.63, 40, 66)
	for a, b, fill, shade in ((0, 1, BLUE[1], BLUE[2]), (1, 2, BLUE[1], BLUE[2])):
		pa, pb = profile[a], profile[b]
		slope(svg, (pa[0], front_v, pa[1]), (pa[0], back_v, pa[1]), (pb[0], back_v, pb[1]), (pb[0], front_v, pb[1]), fill, shade, BLUE[3], 3, a == 0, sag=3, thick=9 if a == 0 else 0)
	svg.iso_line([(u, front_v, h) for u, h in profile], CREAM[3], 10)
	svg.iso_line([(u, front_v, h) for u, h in profile], CREAM[0], 5.5)
	svg.iso_line([(um, front_v, wall + 96), (um, back_v, wall + 96)], BLUE[3], 9)
	svg.iso_line([(um, front_v, wall + 96), (um, back_v, wall + 96)], BLUE[0], 5)
	hx, hy = at(um, front_v, wall + 82)
	svg.line([(hx, hy), (hx, hy + 20)], TIMBER[3], 2.4)
	svg.path(f"M{hx - 5} {hy + 20} q5 14 10 0", "none", STONE[3], 3)
	crate(svg, 2.5, 0.22)
	crate(svg, 2.12, 0.18, 0.3, 22)
	crate(svg, 2.55, 0.26, 0.26, 20, 26)
	barrel(svg, 0.3, 1.35)
	barrel(svg, 0.28, 1.75)
	cat(svg, at(2.42, 0.3)[0], at(2.42, 0.3)[1] - 46, ("#B9AFA8", "#8D8490", "#4B4452"))
	lantern(svg, *face.point(1.72, 46))
	sack(svg, 0.42, 0.42)
	sack(svg, 0.2, 0.72, STRAW)
	tuft(svg, 1.5, 0.15)
	svg.save("buildings/warehouse/level_1.svg")


def fence(svg, points, height=24):
	for start, end in zip(points, points[1:]):
		length = math.dist(start, end)
		count = max(1, round(length / 0.45))
		for h in (height * 0.4, height * 0.8):
			svg.beam((start[0], start[1], h), (end[0], end[1], h), 4, WOOD[0], WOOD[3])
		for i in range(count + 1):
			u = start[0] + (end[0] - start[0]) * i / count
			v = start[1] + (end[1] - start[1]) * i / count
			svg.post(u, v, 0, height, 6, WOOD[0], WOOD[3])


def wheat(svg, u, v):
	x, y = at(u, v)
	for dx, dy in ((-9, -24), (0, -31), (9, -25)):
		svg.line([(x, y), (x + dx, y + dy)], STRAW[2], 3)
		svg.ellipse(x + dx, y + dy - 4, 4.2, 8, STRAW[0], STRAW[3], 1.5)


def flax(svg, u, v):
	x, y = at(u, v)
	for dx, dy in ((-8, -20), (0, -27), (8, -21)):
		svg.line([(x, y), (x + dx, y + dy)], LEAF[2], 3)
		svg.circle(x + dx, y + dy - 2, 4.6, BLUE[0], BLUE[2], 1.4)
		svg.circle(x + dx, y + dy - 2, 1.6, "#FFE3A3")


def cabbage(svg, u, v):
	x, y = at(u, v)
	svg.ellipse(x, y - 5, 13, 10, LEAF[1], LEAF[3], 1.8)
	svg.circle(x, y - 9, 8, LEAF[0], LEAF[2], 1.6)
	svg.curve([(x - 4, y - 12), (x + 1, y - 8), (x + 5, y - 11)], LEAF[2], 1.6)


def scarecrow(svg, u, v):
	x, y = at(u, v)
	svg.line([(x, y), (x, y - 92)], TIMBER[3], 10)
	svg.line([(x, y), (x, y - 92)], WOOD[1], 5)
	svg.line([(x - 40, y - 66), (x + 40, y - 74)], TIMBER[3], 9)
	svg.line([(x - 40, y - 66), (x + 40, y - 74)], WOOD[1], 4)
	for hx, hy, sx in ((x - 40, y - 66, -1), (x + 40, y - 74, 1)):
		for dy in (-5, 2, 8):
			svg.line([(hx, hy), (hx + sx * 11, hy + dy)], STRAW[2], 3)
	svg.path(f"M{x - 17} {y - 78} L{x - 34} {y - 74} L{x - 32} {y - 60} L{x - 17} {y - 63} L{x - 20} {y - 34} L{x + 20} {y - 36} L{x + 17} {y - 65} L{x + 33} {y - 64} L{x + 32} {y - 80} L{x + 16} {y - 81} Z", BLUE[0], BLUE[3], 2.4)
	svg.path(f"M{x - 4} {y - 58} h13 v13 h-13 Z", ROOF[0], ROOF[3], 2)
	svg.circle(x, y - 94, 17, "#FFE3A3", STRAW[3], 2.4)
	for dx in (-6, 6):
		svg.circle(x + dx, y - 95, 2.4, "#5B3B3A")
	svg.curve([(x - 6, y - 87), (x, y - 84), (x + 6, y - 87)], "#5B3B3A", 2)
	svg.ellipse(x, y - 107, 29, 9, STRAW[1], STRAW[3], 2.4)
	svg.path(f"M{x - 16} {y - 109} Q{x - 14} {y - 130} {x} {y - 130} Q{x + 14} {y - 130} {x + 16} {y - 109} Q{x} {y - 104} {x - 16} {y - 109} Z", STRAW[0], STRAW[3], 2.4)
	svg.line([(x - 15, y - 112), (x + 15, y - 112)], ROOF[0], 5)


def farm():
	svg = Building(3, 320)
	svg.ground(GRASS_PATCH[0], GRASS_PATCH[1])
	u0, u1, v0, v1 = 1.72, 2.7, 1.72, 2.7
	fence(svg, [(2.9, 0.2), (2.9, 1.5)])
	fence(svg, [(2.9, 2.9), (0.2, 2.9)])
	svg.shadow(u0 - 0.15, u1, v0 - 0.15, v1)
	wall = 72
	roof = Gable(svg, u0, u1, v0, v1, wall, 46, "v", 0.14)
	roof.back(ROOF)
	svg.box(u0, u1, v0, v1, 0, wall, (WOOD[0], WOOD[1], WOOD[3]), top=False)
	face = sw_face(svg, v0, u0, u1)
	side = se_face(svg, u0, v0, v1)
	face.planks(0, wall, WOOD[1])
	side.planks(0, wall, WOOD[2])
	roof.gable(WOOD[0], WOOD[3])
	face.door(0.26, 0.7, 60, TIMBER, CREAM, 8)
	face.window(0.38, 0.6, 76, 90)
	side.window(0.36, 0.64, 30, 52)
	roof.front(ROOF, 3)
	roof.rake(CREAM[0], CREAM[3])
	beds = ((0.3, 0.8, wheat), (1.0, 1.5, cabbage))
	for a, b, crop in beds:
		svg.iso_poly([(1.55, a, 0), (0.3, a, 0), (0.3, b, 0), (1.55, b, 0)], "#9A6B47", "#6E4A32")
		for k in range(4):
			crop(svg, 1.38 - k * 0.31, (a + b) / 2)
	for a, b, crop in ((0.3, 0.8, flax), (1.0, 1.5, wheat)):
		svg.iso_poly([(2.7, a, 0), (1.75, a, 0), (1.75, b, 0), (2.7, b, 0)], "#9A6B47", "#6E4A32")
		for k in range(3):
			crop(svg, 2.53 - k * 0.3, (a + b) / 2)
	svg.iso_poly([(1.45, 1.75, 0), (0.3, 1.75, 0), (0.3, 2.65, 0), (1.45, 2.65, 0)], "#9A6B47", "#6E4A32")
	for k in range(4):
		wheat(svg, 1.28 - k * 0.28, 2.48)
	scarecrow(svg, 0.85, 2.15)
	for k in range(2):
		wheat(svg, 1.3 - k * 0.3, 1.95)
	sack(svg, 0.14, 0.55)
	wx, wy = at(0.2, 1.3)
	svg.path(f"M{wx - 13} {wy - 2} L{wx - 12} {wy - 22} L{wx + 10} {wy - 22} L{wx + 11} {wy - 2} Q{wx} {wy + 4} {wx - 13} {wy - 2} Z", BLUE[0], BLUE[3], 2)
	svg.path(f"M{wx + 10} {wy - 10} L{wx + 26} {wy - 27} L{wx + 30} {wy - 22} L{wx + 11} {wy - 3} Z", BLUE[0], BLUE[3], 2)
	svg.path(f"M{wx - 12} {wy - 20} Q{wx - 26} {wy - 18} {wx - 12} {wy - 6}", "none", BLUE[3], 4)
	svg.ellipse(wx - 1, wy - 22, 11, 4, BLUE[2], BLUE[3], 1.8)
	bx, by = at(0.85, 2.15)
	svg.ellipse(bx + 33, by - 68, 7, 6, "#6FA8C9", BLUE[3], 1.8)
	svg.circle(bx + 37, by - 74, 4.5, "#6FA8C9", BLUE[3], 1.8)
	svg.path(f"M{bx + 41} {by - 75} l7 2 l-7 2 Z", "#FFB347", "#8A4A1E", 1.2)
	svg.circle(bx + 38, by - 75, 1.2, "#2A1E30")
	px, py = at(0.16, 1.9)
	svg.ellipse(px, py - 12, 17, 13, "#F2913D", "#A8502A", 2.4)
	svg.ellipse(px, py - 12, 7, 13, "none", "#C96A30", 2)
	svg.line([(px, py - 25), (px + 4, py - 31)], LEAF[2], 4)
	fence(svg, [(0.08, 2.9), (0.08, 2.15)])
	fence(svg, [(2.9, 0.08), (2.1, 0.08)])
	tuft(svg, 1.7, 0.12)
	svg.save("buildings/farm/level_1.svg")


def builder_workshop():
	svg = Building(3, 330)
	svg.ground(DIRT[0], DIRT[1])
	tuft(svg, 2.8, 2.2)
	u0, u1, v0, v1 = 0.42, 1.85, 1.3, 2.7
	svg.shadow(u0 - 0.15, u1 + 0.05, v0 - 0.2, v1)
	svg.box(u0, u1, v1 - 0.12, v1, 0, 82, (CREAM[1], CREAM[2], CREAM[3]))
	svg.box(u1 - 0.12, u1, v0, v1 - 0.12, 0, 82, (CREAM[1], CREAM[2], CREAM[3]))
	back = sw_face(svg, v1 - 0.12, u0, u1)
	for t, h, kind in ((0.25, 58, 0), (0.55, 54, 1), (0.9, 60, 2)):
		x, y = back.point(t, h)
		svg.line([(x, y - 10), (x, y + 16)], WOOD[2], 4)
		if kind == 0:
			svg.path(f"M{x - 9} {y - 14} h18 v8 h-18 Z", STONE[2], STONE[3], 2)
		elif kind == 1:
			svg.path(f"M{x - 2} {y - 8} L{x + 18} {y + 2} L{x - 2} {y + 12} Z", STONE[0], STONE[3], 2)
		else:
			svg.circle(x, y - 10, 8, "none", STONE[3], 4)
	svg.post(u1 - 0.05, v0 + 0.05, 0, 84, 9, TIMBER[0], TIMBER[3])
	svg.box(0.78, 1.6, 1.55, 1.95, 24, 32, (WOOD[0], WOOD[1], WOOD[3]))
	for u in (0.84, 1.54):
		svg.post(u, 1.62, 0, 24, 6, WOOD[1], WOOD[3])
	svg.box(1.15, 1.4, 1.68, 1.82, 32, 44, (STONE[1], STONE[2], STONE[3]))
	svg.post(u0 + 0.05, v0 + 0.05, 0, 84, 9, TIMBER[0], TIMBER[3])
	svg.post(u0 + 0.05, v1 - 0.05, 0, 84, 9, TIMBER[0], TIMBER[3])
	roof = [(u1 + 0.14, v0 - 0.18, 84), (u0 - 0.14, v0 - 0.18, 84), (u0 - 0.14, v1 + 0.1, 128), (u1 + 0.14, v1 + 0.1, 128)]
	svg.iso_poly([(u0 - 0.02, v0, 82), (u0 - 0.02, v1, 82), (u0 - 0.02, v1, 122)], WOOD[1], WOOD[3])
	slope(svg, roof[0], roof[1], roof[2], roof[3], STRAW[1], STRAW[2], STRAW[3], 4, sag=4, thick=9)
	svg.iso_line([roof[0], roof[1]], TIMBER[3], 10)
	svg.iso_line([roof[0], roof[1]], TIMBER[0], 5.5)
	svg.iso_line([roof[1], roof[2], roof[3]], TIMBER[3], 10)
	svg.iso_line([roof[1], roof[2], roof[3]], TIMBER[0], 5.5)
	px, py = at(u0 + 0.05, v0 + 0.05, 56)
	svg.line([(px - 2, py - 26), (px + 13, py - 26), (px + 13, py - 16)], TIMBER[3], 3.4)
	lantern(svg, px + 13, py)
	cu, cv = 2.45, 0.95
	svg.box(cu - 0.22, cu + 0.22, cv - 0.22, cv + 0.22, 0, 12, (STONE[1], STONE[2], STONE[3]))
	svg.post(cu, cv, 10, 190, 12, WOOD[0], WOOD[3])
	svg.beam((cu, cv, 130), (cu - 0.42, cv, 176), 7, WOOD[1], WOOD[3])
	svg.beam((cu + 0.3, cv, 182), (cu - 1.15, cv, 182), 11, WOOD[0], WOOD[3])
	hx, hy = at(cu - 1.05, cv, 180)
	svg.circle(hx, hy, 8, STONE[1], STONE[3], 2.6)
	svg.line([(hx + 7, hy), (hx + 7, hy + 72)], TIMBER[3], 2.6)
	lx, ly = hx + 7, hy + 72
	svg.line([(lx - 20, ly + 18), (lx, ly), (lx + 20, ly + 18)], TIMBER[3], 2.4)
	svg.path(f"M{lx - 24} {ly + 16} L{lx} {ly + 28} L{lx + 24} {ly + 16} L{lx + 24} {ly + 30} L{lx} {ly + 42} L{lx - 24} {ly + 30} Z", STONE[2], STONE[3], 2.4)
	svg.path(f"M{lx - 24} {ly + 16} L{lx} {ly + 4} L{lx + 24} {ly + 16} L{lx} {ly + 28} Z", STONE[0], STONE[3], 2.4)
	for k, (h0, h1) in enumerate(((0, 8), (8, 16), (16, 24))):
		svg.box(1.7 - k * 0.06, 2.75 - k * 0.1, 0.25 + k * 0.03, 0.52 + k * 0.03, h0, h1, (WOOD[0], WOOD[1], WOOD[3]))
	for u, v, h in ((0.25, 0.5, 0), (0.25, 0.85, 0), (0.62, 0.3, 0), (0.28, 0.66, 20)):
		svg.box(u, u + 0.3, v, v + 0.3, h, h + 20, (STONE[0], STONE[1], STONE[3]))
	ex, ey = at(1.45, 1.66, 32)
	svg.poly([(ex - 6, ey - 6), (ex + 18, ey - 14), (ex + 34, ey - 6), (ex + 10, ey + 3)], BLUE[0], BLUE[3], 1.8)
	svg.line([(ex + 3, ey - 6), (ex + 19, ey - 10), (ex + 24, ey - 6), (ex + 9, ey - 2), (ex + 3, ey - 6)], "#F4F8FF", 1.4)
	mug(svg, *at(0.86, 1.62, 32))
	ax, ay = at(1.3, 0.55)
	svg.line([(ax - 26, ay), (ax - 17, ay - 30), (ax - 8, ay)], TIMBER[3], 6)
	svg.line([(ax + 8, ay + 4), (ax + 17, ay - 26), (ax + 26, ay + 4)], TIMBER[3], 6)
	svg.path(f"M{ax - 30} {ay - 36} L{ax + 30} {ay - 30} L{ax + 30} {ay - 22} L{ax - 30} {ay - 28} Z", WOOD[0], WOOD[3], 2.4)
	for u, v in ((1.0, 0.12), (0.12, 2.4)):
		tuft(svg, u, v)
	pebble(svg, 2.2, 1.9)
	svg.save("buildings/builder_workshop/level_1.svg")


def spool(svg, x, y, color):
	svg.path(f"M{x - 16} {y - 4} L{x - 16} {y - 30} L{x + 16} {y - 30} L{x + 16} {y - 4} Z", color[0], color[3], 2.4)
	for dy in (-11, -18, -24):
		svg.curve([(x - 15, y + dy), (x, y + dy + 4), (x + 15, y + dy)], color[2], 2)
	for dy in (-32, -2):
		svg.ellipse(x, y + dy, 24, 9, WOOD[0], WOOD[3], 2.4)
	svg.ellipse(x, y - 33, 7, 3, WOOD[2])


def clothesline(svg):
	a, b = (2.55, 0.12), (2.55, 1.6)
	for u, v in (a, b):
		svg.post(u, v, 0, 66, 6, WOOD[1], WOOD[3])
	colors = (PINK, BLUE, STRAW)
	pts_line = [at(a[0], a[1] + (b[1] - a[1]) * i / 8, 62 - 8 * math.sin(math.pi * i / 8)) for i in range(9)]
	for i, color in enumerate(colors):
		t0 = 0.08 + i * 0.3
		t1 = t0 + 0.23
		top = []
		for t in (t0, t1):
			top.append(at(a[0], a[1] + (b[1] - a[1]) * t, 62 - 8 * math.sin(math.pi * t)))
		(x0, y0), (x1, y1) = top
		drop = 34 if i % 2 == 0 else 28
		svg.path(f"M{x0} {y0} L{x1} {y1} L{x1 + 2} {y1 + drop} Q{(x0 + x1) / 2} {(y0 + y1) / 2 + drop + 7} {x0 - 2} {y0 + drop} Z", color[0], color[3], 2.2)
		svg.line([(x0 - 1, y0 + drop - 8), (x1 + 1, y1 + drop - 8)], color[1], 4)
		for px, py in top:
			svg.path(f"M{px - 2} {py - 5} h5 v10 h-5 Z", WOOD[0], WOOD[3], 1.4)
	svg.line(pts_line, "#5B3B3A", 2)


def textile_workshop():
	svg = Building(3, 345)
	svg.ground(PAVE[0], PAVE[1])
	tuft(svg, 0.2, 2.8)
	clothesline(svg)
	u0, u1, v0, v1 = 0.35, 1.75, 1.1, 2.65
	wall = 94
	svg.shadow(u0 - 0.2, u1 + 0.05, v0 - 0.2, v1)
	um, vm = (u0 + u1) / 2, (v0 + v1) / 2
	o = 0.18
	low = wall - 8
	apex = (um, vm, wall + 76)
	west = (u1 + o, v0 - o, low)
	south = (u0 - o, v0 - o, low)
	east = (u0 - o, v1 + o, low)
	north = (u1 + o, v1 + o, low)
	svg.iso_poly([west, north, apex], PINK[0], PINK[3])
	svg.iso_poly([north, east, apex], PINK[1], PINK[3])
	svg.box(u0, u1, v0, v1, 0, wall, (CREAM[0], CREAM[1], CREAM[3]), top=False)
	face = sw_face(svg, v0, u0, u1)
	side = se_face(svg, u0, v0, v1)
	face.stones(13)
	side.stones(13, (STONE[1], STONE[2], STONE[3], STONE[3]))
	for t in (0.03, u1 - u0 - 0.03):
		face.line([(t, 13), (t, wall)], BLUE[1], 7)
	for t in (0.03, v1 - v0 - 0.03):
		side.line([(t, 13), (t, wall)], BLUE[2], 7)
	face.door(0.16, 0.66, 68, (BLUE[0], BLUE[1], BLUE[2], BLUE[3]), CREAM, 14)
	face.window(0.92, 1.3, 34, 64, box=True)
	side.window(0.3, 0.62, 36, 64, shutters=BLUE)
	side.window(1.05, 1.37, 36, 64, shutters=BLUE)
	slope(svg, west, south, apex, apex, PINK[0], PINK[1], PINK[3], 5, sag=10)
	slope(svg, south, east, apex, apex, PINK[1], PINK[2], PINK[3], 5, sag=10)
	hip = rake_points(south, apex, 10)
	svg.line(hip, PINK[3], 10)
	svg.line(hip, PINK[0], 5)
	ax, ay = at(*apex)
	spool(svg, ax, ay + 6, BLUE)
	svg.curve([(ax + 14, ay - 8), (ax + 34, ay + 2), (ax + 30, ay + 30), (ax + 46, ay + 40)], BLUE[1], 3.4)
	wx, wy = at(0.24, 2.1)
	wy -= 30
	svg.line([(wx - 14, wy + 30), (wx, wy), (wx + 14, wy + 30)], TIMBER[3], 6)
	svg.circle(wx, wy, 25, "none", TIMBER[3], 9)
	svg.circle(wx, wy, 25, "none", WOOD[0], 4.5)
	for a in range(0, 180, 45):
		dx, dy = 25 * math.cos(math.radians(a)), 25 * math.sin(math.radians(a))
		svg.line([(wx - dx, wy - dy), (wx + dx, wy + dy)], WOOD[2], 3)
	svg.circle(wx, wy, 5, WOOD[0], TIMBER[3], 2)
	for u, v, color in ((0.3, 0.45, PINK), (0.55, 0.28, BLUE), (0.85, 0.24, STRAW)):
		x, y = at(u, v)
		svg.circle(x, y - 13, 13, color[0], color[3], 2.2)
		svg.curve([(x - 11, y - 17), (x, y - 10), (x + 10, y - 7)], color[2], 2)
		svg.curve([(x - 7, y - 23), (x + 5, y - 17), (x + 12, y - 15)], color[2], 2)
		svg.curve([(x - 12, y - 9), (x - 2, y - 4), (x + 5, y - 2)], color[2], 2)
	tuft(svg, 1.8, 0.2)
	bx, by = at(1.62, 0.5)
	for dx, color in ((-10, LEAF), (3, PINK), (13, BLUE)):
		svg.line([(bx + dx, by - 10), (bx + dx + 5, by - 34)], color[3], 12)
		svg.line([(bx + dx, by - 10), (bx + dx + 5, by - 34)], color[0], 8)
	svg.path(f"M{bx - 20} {by - 17} L{bx + 22} {by - 17} L{bx + 16} {by + 2} Q{bx} {by + 8} {bx - 14} {by + 2} Z", STRAW[1], STRAW[3], 2.2)
	for dx in (-9, 1, 11):
		svg.line([(bx + dx, by - 15), (bx + dx * 0.75, by + 2)], STRAW[2], 2)
	svg.line([(bx - 21, by - 17), (bx + 23, by - 17)], STRAW[3], 6)
	svg.line([(bx - 20, by - 17), (bx + 22, by - 17)], STRAW[0], 3)
	cat(svg, *at(0.18, 1.35), coat=("#FFF3DC", "#E9D5B5", "#8E6F5A"), facing=-1)
	svg.save("buildings/textile_workshop/level_1.svg")


def build_buildings():
	campfire()
	for level in (1, 2, 3):
		house(level)
	lumber_hut()
	warehouse()
	farm()
	builder_workshop()
	textile_workshop()
