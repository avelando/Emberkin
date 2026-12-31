import math

from materials import tone, seeded, box3, ground_patch, contact_shadow, cast_shadow, snow_blob, shadow_dot, flower, leaves, pebble
from homestead import IRON, flowerpot, ground_decor, drifts
from kit import lantern
from iso import at, SHADOW
from svg import INK
from interiors import canvas, save, record
from shapes import arc

SOIL = "#C3A070"
EARTH = "#7A4E36"
STONE = "#C9BFB6"
WOOD = "#B97A4C"
WATER = "#6FC0DA"
ICE = "#CFE8F5"
BLOOMS = ("#E9587A", "#FFD15C", "#FFF4E8", "#B48AD6", "#F2894E")
SIZES = {"flower_bed": 1, "bench": 1, "lamp": 1, "fountain": 2}


def path(name, layer):
	return f"buildings/{name}/level_1_{layer}"


def yard(svg, rng, size, radius=0.46):
	middle = size / 2
	ground_patch(svg, (middle, middle), size * radius, SOIL, rng)


def flower_bed_back(svg, rng):
	yard(svg, rng, 1)
	contact_shadow(svg, 0.14, 0.86, 0.14, 0.86)
	cast_shadow(svg, 0.14, 0.86, 0.14, 0.86, 0.12)


def flower_bed_front(svg, rng):
	box3(svg, 0.12, 0.88, 0.12, 0.88, 0, 15, STONE)
	for i in range(1, 4):
		t = 0.12 + 0.76 * i / 4
		svg.iso_line([(t, 0.12, 1), (t, 0.12, 14)], tone(STONE, -0.35), 1.4)
		svg.iso_line([(0.12, t, 1), (0.12, t, 14)], tone(STONE, -0.45), 1.4)
	svg.iso_poly([(0.21, 0.21, 15), (0.79, 0.21, 15), (0.79, 0.79, 15), (0.21, 0.79, 15)], EARTH, tone(EARTH, -0.4), 2.0)
	spots = [(0.3 + 0.2 * i + rng.uniform(-0.04, 0.04), 0.3 + 0.2 * j + rng.uniform(-0.04, 0.04)) for i in range(3) for j in range(3)]
	for index, (u, v) in enumerate(sorted(spots, key=lambda spot: -(spot[0] + spot[1]))):
		x, y = at(u, v, 15)
		tall = 20 if (u + v) > 1.05 else 14
		leaves(svg, x, y, 11, "#5FA05A", rng)
		color = BLOOMS[index % len(BLOOMS)]
		for dx, dy in ((-6, -tall), (6, -tall + 3), (0, -tall - 7)):
			svg.line([(x, y - 6), (x + dx, y + dy)], "#3F7A55", 1.8)
			flower(svg, x + dx, y + dy, color, 5.4)
		if svg.winter:
			snow_blob(svg, x, y - 17, 12, 6)


def bench_back(svg, rng):
	yard(svg, rng, 1, 0.4)
	contact_shadow(svg, 0.14, 0.86, 0.42, 0.7)
	cast_shadow(svg, 0.14, 0.86, 0.42, 0.7, 0.16)


def bench_front(svg, rng):
	for u in (0.2, 0.76):
		box3(svg, u, u + 0.06, 0.66, 0.72, 0, 56, IRON)
	for low, high in ((31, 39), (43, 52)):
		box3(svg, 0.12, 0.88, 0.63, 0.67, low, high, WOOD)
	for u in (0.2, 0.76):
		box3(svg, u, u + 0.06, 0.42, 0.48, 0, 24, IRON)
	for i in range(3):
		near = 0.4 + i * 0.09
		box3(svg, 0.12, 0.88, near, near + 0.075, 22, 26, tone(WOOD, rng.uniform(-0.06, 0.08)))
	for u in (0.14, 0.8):
		box3(svg, u, u + 0.07, 0.42, 0.66, 36, 41, tone(WOOD, -0.18))
		box3(svg, u + 0.01, u + 0.05, 0.43, 0.47, 26, 36, IRON)
	flowerpot(svg, *at(0.06, 0.86), "#E9587A", rng)
	if svg.winter:
		for u in (0.3, 0.52, 0.72):
			x, y = at(u, 0.65, 52)
			snow_blob(svg, x, y, 14, 5)
		x, y = at(0.6, 0.5, 26)
		snow_blob(svg, x, y, 17, 6)


def lamp_back(svg, rng):
	yard(svg, rng, 1, 0.3)
	x, y = at(0.5, 0.5)
	svg.glow(x, y, 56, 28, "#FFD98A", 0.45)
	cast_shadow(svg, 0.42, 0.58, 0.42, 0.58, 0.42)


def lamp_front(svg, rng):
	box3(svg, 0.36, 0.64, 0.36, 0.64, 0, 11, STONE)
	box3(svg, 0.41, 0.59, 0.41, 0.59, 11, 20, tone(STONE, -0.08))
	x, y = at(0.5, 0.5, 20)
	for width, color in ((11, INK), (6.5, IRON)):
		svg.line([(x, y), (x, y - 112)], color, width)
	svg.line([(x - 1.5, y - 8), (x - 1.5, y - 104)], tone(IRON, 0.4), 1.8)
	for height, half in ((14, 8), (84, 6)):
		svg.ellipse(x, y - height, half, half * 0.5, tone(IRON, 0.15), INK, 2.0)
	for side in (-1, 1):
		arm = f"M{x} {y - 92} Q{x + 6 * side} {y - 118} {x + 24 * side} {y - 108}"
		svg.path(arm, "none", INK, 6.5)
		svg.path(arm, "none", IRON, 3.4)
		svg.path(f"M{x} {y - 74} Q{x + 18 * side} {y - 78} {x + 13 * side} {y - 94}", "none", INK, 3.0)
		lantern(svg, x + 24 * side, y - 92)
		if svg.winter:
			snow_blob(svg, x + 24 * side, y - 108, 8, 4)
	svg.circle(x, y - 116, 6.5, "#FFD15C", INK, 2.4)
	if svg.winter:
		snow_blob(svg, x, y - 122, 8, 4)


def ring(radius, height, sides=8):
	return arc(1.0, 1.0, radius, height, 22.5, 382.5, sides)[:-1]


def prism(svg, radius, base, height, color):
	low, high = ring(radius, base), ring(radius, base + height)
	faces = sorted(range(8), key=lambda i: low[i][1] + low[(i + 1) % 8][1])
	for i in faces:
		a, b = i, (i + 1) % 8
		shade = max(-0.3, min(0.12, -(low[a][0] + low[b][0]) / 420.0))
		svg.poly([low[a], low[b], high[b], high[a]], tone(color, shade), tone(color, -0.5), 1.8)
	svg.poly(high, tone(color, 0.3), tone(color, -0.5), 2.0)


def jet(svg, start, bend, end):
	curve = f"M{start[0]} {start[1]} Q{bend[0]} {bend[1]} {end[0]} {end[1]}"
	svg.path(curve, "none", "#4E93B8", 3.2, 0.45)
	svg.path(curve, "none", "#DDF4FB", 1.8, 0.9)
	for share in (0.45, 0.65, 0.85):
		x = (1 - share) ** 2 * start[0] + 2 * share * (1 - share) * bend[0] + share ** 2 * end[0]
		y = (1 - share) ** 2 * start[1] + 2 * share * (1 - share) * bend[1] + share ** 2 * end[1]
		svg.circle(x, y, 2.4, "#F4FDFF", "#4E93B8", 0.8)
	svg.ellipse(end[0], end[1], 7, 3, "#F4FDFF", opacity=0.85)


def fountain_back(svg, rng):
	yard(svg, rng, 2, 0.47)
	x, y = at(1.0, 1.0)
	svg.ellipse(x + 16, y + 8, 100, 48, SHADOW, opacity=0.22)
	for _ in range(16):
		angle = rng.uniform(0, math.tau)
		spot = at(1.0 + 0.86 * math.cos(angle), 1.0 + 0.86 * math.sin(angle))
		pebble(svg, *spot, rng.uniform(3, 5), "#C2B8B0", rng)


def fountain_front(svg, rng):
	water = ICE if svg.winter else WATER
	prism(svg, 0.76, 0, 28, STONE)
	svg.poly(ring(0.63, 28), tone(STONE, -0.3), tone(STONE, -0.5), 2.0)
	svg.poly(ring(0.59, 23), water, tone(water, -0.3), 1.6)
	x, y = at(1.0, 1.0, 23)
	svg.ellipse(x, y, 30, 15, tone(water, -0.18), opacity=0.7)
	for dx, dy in ((-44, 4), (38, 10), (16, -18), (-18, 18)):
		svg.curve([(x + dx - 9, y + dy), (x + dx, y + dy + 2.5), (x + dx + 9, y + dy)], "#F4FDFF", 2.0, 0.85)
	prism(svg, 0.17, 23, 46, tone(STONE, -0.05))
	prism(svg, 0.36, 66, 12, STONE)
	svg.poly(ring(0.29, 78), water, tone(water, -0.35), 1.8)
	prism(svg, 0.08, 78, 24, STONE)
	top = at(1.0, 1.0, 108)
	if svg.winter:
		for side in (-1, 1):
			for offset in (16, 30, 42):
				base = (x + side * offset, at(1.0, 1.0, 66)[1] + 8 - offset * 0.1)
				svg.poly([(base[0] - 3, base[1]), (base[0] + 3, base[1]), (base[0], base[1] + 16 - offset * 0.2)], ICE, "#8FB8D8", 1.4)
		for dx, height, size in ((0, 104, 12), (-30, 79, 13), (28, 76, 12), (-62, 30, 16), (54, 26, 15)):
			spot = at(1.0, 1.0, height)
			snow_blob(svg, spot[0] + dx, spot[1], size, size * 0.4)
	else:
		for side in (-1, 1):
			jet(svg, (top[0], top[1] + 4), (top[0] + 20 * side, top[1] - 16), (top[0] + 26 * side, at(1.0, 1.0, 78)[1] + 4))
			jet(svg, (x + 38 * side, at(1.0, 1.0, 72)[1]), (x + 58 * side, at(1.0, 1.0, 66)[1]), (x + 58 * side, y + 3))
		jet(svg, (x - 8, at(1.0, 1.0, 70)[1] + 16), (x - 14, at(1.0, 1.0, 66)[1] + 14), (x - 18, y + 16))
	svg.circle(top[0], top[1], 9, tone(STONE, 0.15), INK, 2.4)
	for u, v in ((0.2, 0.55), (0.55, 0.2), (1.75, 0.35)):
		spot = at(u, v)
		leaves(svg, *spot, 10, "#5FA05A", rng)
		flower(svg, spot[0] - 4, spot[1] - 14, "#FFD15C", 4.4)
		flower(svg, spot[0] + 6, spot[1] - 9, "#E9587A", 4.0)


DRAWINGS = {
	"flower_bed": (flower_bed_back, flower_bed_front, (0.12, 0.88, 0.12, 0.88)),
	"bench": (bench_back, bench_front, (0.12, 0.88, 0.4, 0.72)),
	"lamp": (lamp_back, lamp_front, (0.36, 0.64, 0.36, 0.64)),
	"fountain": (fountain_back, fountain_front, (0.46, 1.54, 0.46, 1.54)),
}


def build_decorations():
	for name, (back, front, plan) in DRAWINGS.items():
		size = SIZES[name]
		for winter in (False, True):
			suffix = "_winter" if winter else ""
			behind = canvas(size, winter)
			back(behind, seeded(f"{name}_back"))
			save(behind, path(name, "back"))
			ahead = canvas(size, winter)
			front(ahead, seeded(f"{name}_front"))
			save(ahead, path(name, "front"))
			standing = canvas(size, winter)
			front(standing, seeded(f"{name}_front"))
			save(standing, path(name, "walls"))
		record(name, 1, size, plan, (size * 0.5, 0.0))
