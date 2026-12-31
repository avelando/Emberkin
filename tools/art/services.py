import math

from materials import tone, seeded, wall_sw, wall_se, quad, stroke, boards, beam, box3, stonework, ground_patch, contact_shadow, cast_shadow, snow_blob, shadow_dot, leaves
from homestead import IRON, TIMBER, FRAME, plank_door, window, barrel, sack, flowerpot, scarecrow, ground_decor, drifts, fence_run
from kit import ROOFS, stone_base, dormer, lantern, lamp_post, flag, crate, plank_stack, stone_stack, post, walls
from iso import at, SHADOW
from svg import INK
from interiors import (
	canvas, save, record, plank_floor, inner_walls, bed, table, stool, rug, loom, spinning_wheel, cloth_shelf,
	farm_crops, FARM_PLAN, FARM_FENCES, FARM_PHASES, BLANKETS,
)
from shapes import (
	around, arc, curved_wall, drum, cone_roof, gambrel, octagon, octagon_spot, pole, THATCH, FRONT_ANGLE,
)

SOIL = "#C3A070"
CLOTHS = ("#C8505A", "#4F93A0", "#FFD983", "#8E6BA8", "#8CC56B", "#F4A0B0")


def path(name, level, layer, suffix=""):
	return f"buildings/{name}/level_{level}_{layer}{suffix}"


HEALER = {1: (0.76, 104, 100), 2: (0.8, 114, 108), 3: (0.84, 134, 92)}
HEALER_AT = (1.95, 2.0)
HEALER_WORK = ((1.55, 0.75), (0.75, 1.55), (0.7, 0.7))


def herb_bed(svg, rng, u0, u1, v0, v1):
	box3(svg, u0, u1, v0, v1, 0, 10, "#8E5D3E", INK, 1.8)
	for i in range(14):
		x, y = at(rng.uniform(u0 + 0.05, u1 - 0.05), rng.uniform(v0 + 0.05, v1 - 0.05), 10)
		leaves(svg, x, y - 3, 7, rng.choice(("#6FAE5A", "#4F8E5A", "#8CC56B")), rng, rng.choice((None, "#B98AD0", "#FFF0D0")))


def jar_shelf(svg, rng, cu, cv, radius, h):
	rail = arc(cu, cv, radius, h, -30, 120, 16)
	svg.line(rail, TIMBER, 6.0)
	for i, (x, y) in enumerate(arc(cu, cv, radius - 0.03, h + 2, -20, 110, 8)):
		color = ("#8CC56B", "#B98AD0", "#E8A45A", "#6FA8C9")[i % 4]
		svg.path(f"M{x - 6} {y} L{x - 6} {y - 15} L{x + 6} {y - 15} L{x + 6} {y} Z", color, INK, 1.4)
		svg.path(f"M{x - 4} {y - 15} h8 v-4 h-8 Z", "#C9925F", INK, 1.2)


def healer_back(level, winter):
	radius, wall, rise = HEALER[level]
	cu, cv = HEALER_AT
	svg = canvas(3, winter)
	rng = seeded(f"healer_back{level}")
	ground_patch(svg, (1.5, 1.5), 1.34, SOIL, rng, "#D3B483", 30)
	cast_shadow(svg, cu - radius * 0.8, cu + radius * 0.8, cv - radius * 0.8, cv + radius * 0.8, 0.3)
	floor = arc(cu, cv, radius, 6, 0, 360, 40)
	svg.poly(arc(cu, cv, radius + 0.06, 0, 0, 360, 40), "#AFA2A0", INK, 2.0)
	svg.poly(floor, "#C99563", INK, 2.0)
	inside = arc(cu, cv, radius, 6, -45, 135) + arc(cu, cv, radius, wall, 135, -45)
	svg.poly(inside, "#EBD6B4", INK, 2.4)
	for i in range(9):
		a = -45 + 180 * i / 8
		svg.line([around(cu, cv, radius, a, 6), around(cu, cv, radius, a, wall)], tone(TIMBER, 0.1), 4.0)
	svg.line(arc(cu, cv, radius, wall - 3, -45, 135), TIMBER, 8.0)
	jar_shelf(svg, rng, cu, cv, radius - 0.02, 58)
	bed(svg, cu - 0.05, cu + 0.6, cv + 0.02, cv + 0.42, "#8CC56B", 6, "u")
	table(svg, cu - 0.5, cu - 0.18, cv - 0.4, cv - 0.08, 30)
	herb_bed(svg, rng, 2.3, 2.85, 0.3, 0.9)
	if level >= 2:
		herb_bed(svg, rng, 0.25, 0.75, 2.0, 2.75)
	if level >= 3:
		herb_bed(svg, rng, 1.55, 2.15, 0.2, 0.55)
	drifts(svg, ((0.35, 0.35, 0, 13), (2.7, 1.2, 0, 11)))
	save(svg, path("healer_hut", level, "back"))


def herb_bundles(svg, rng, cu, cv, radius, h, count):
	for i in range(count):
		x, y = around(cu, cv, radius, FRONT_ANGLE - 20 - 140 * i / max(1, count - 1), h)
		svg.line([(x, y), (x, y + 10)], "#8E5D3E", 2.0)
		color = rng.choice(("#6FAE5A", "#B98AD0", "#C9A53F"))
		svg.path(f"M{x} {y + 8} Q{x - 11} {y + 24} {x - 4} {y + 30} Q{x} {y + 24} {x + 4} {y + 30} Q{x + 11} {y + 24} {x} {y + 8} Z", color, tone(color, -0.55), 1.6)


def mortar(svg, u, v, size):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 26 * size, 11 * size)
	svg.path(f"M{x - 26 * size} {y - 30 * size} Q{x - 24 * size} {y + 4} {x} {y + 4} Q{x + 24 * size} {y + 4} {x + 26 * size} {y - 30 * size} Z", "#C9BCB0", INK, 2.6)
	svg.ellipse(x, y - 30 * size, 26 * size, 9 * size, "#8E8290", INK, 2.4)
	svg.line([(x + 2, y - 30 * size), (x + 26 * size, y - 62 * size)], INK, 13 * size)
	svg.line([(x + 2, y - 30 * size), (x + 26 * size, y - 62 * size)], "#E3D9CC", 8 * size)


def leaf_emblem(svg, x, y, size):
	svg.circle(x, y, 17 * size, "#FFF3DC", INK, 2.4)
	svg.path(f"M{x - 9 * size} {y + 9 * size} Q{x - 12 * size} {y - 12 * size} {x + 11 * size} {y - 11 * size} Q{x + 10 * size} {y + 11 * size} {x - 9 * size} {y + 9 * size} Z", "#6FAE5A", "#2F5E40", 2.0)
	svg.line([(x - 10 * size, y + 10 * size), (x + 5 * size, y - 5 * size)], "#2F5E40", 2.0)


def round_hut(svg, rng, cu, cv, radius, wall, rise, winter, door=True):
	drum(svg, cu, cv, radius, 6, wall - 6, "#E9CFA0", rng)
	surface = curved_wall(cu, cv, radius)
	length = math.pi * radius
	if door:
		plank_door(svg, surface, length * 0.34, length * 0.34 + 0.56, 98, "#5F8E5A", rng, 18)
		window(svg, surface, length * 0.7, length * 0.7 + 0.34, 44, 82, rng, rise=14, lit=0.8)
		window(svg, surface, length * 0.1, length * 0.1 + 0.3, 44, 80, rng, rise=14, lit=0.8)
	return cone_roof(svg, rng, cu, cv, radius + 0.2, wall - 4, rise, THATCH, winter)


def healer_front(level, winter):
	radius, wall, rise = HEALER[level]
	cu, cv = HEALER_AT
	svg = canvas(3, winter)
	rng = seeded(f"healer_front{level}")
	if level >= 2:
		round_hut(svg, rng, 0.75, 2.45, 0.4, 82, 62, winter, False)
	apex = round_hut(svg, rng, cu, cv, radius, wall, rise, winter)
	herb_bundles(svg, rng, cu, cv, radius + 0.2, wall - 6, 3 + level)
	if level >= 3:
		top = wall + rise - 34
		drum(svg, cu, cv, 0.34, top - 10, 40, "#FBEBD0", rng, 8)
		window(svg, curved_wall(cu, cv, 0.34), 0.36, 0.68, top - 2, top + 22, rng, rise=10, lit=1.0)
		apex = cone_roof(svg, rng, cu, cv, 0.52, top + 28, 62, THATCH, winter)
		leaf_emblem(svg, apex[0], apex[1] - 16, 1.15)
	else:
		leaf_emblem(svg, apex[0], apex[1] - 6, 0.9)
	mortar(svg, 2.55, 1.2, 0.8 + level * 0.1)
	if level >= 2:
		lamp_post(svg, 0.3, 1.0, 68)
	flowerpot(svg, *at(2.0, 0.55), "#B98AD0", rng)
	save(svg, path("healer_hut", level, "front"))


def healer_walls(level, winter):
	radius, wall, rise = HEALER[level]
	cu, cv = HEALER_AT
	svg = canvas(3, winter)
	rng = seeded(f"healer_walls{level}")
	drum(svg, cu, cv, radius, 6, wall - 6, "#E9CFA0", rng)
	plank_stack(svg, rng, 0.3, 1.1, 0.3, 2, 0.1, 3)
	save(svg, path("healer_hut", level, "walls"))


def healer_record(level):
	radius = HEALER[level][0]
	cu, cv = HEALER_AT
	half = radius * 0.8
	record("healer_hut", level, 3, (cu - half, cu + half, cv - half, cv + half), (1.55, 1.3), work=HEALER_WORK[:level])


BAND_AT = (2.0, 2.3)
BAND_RADIUS = {1: 1.2, 2: 1.34, 3: 1.45}
BAND_HEIGHT = {1: 168, 2: 184, 3: 196}
BAND_WORK = ((1.7, 2.6), (2.6, 1.7), (1.75, 1.75))
BAND_FLOOR = 14


def drum_instrument(svg, u, v):
	x, y = at(u, v, BAND_FLOOR)
	shadow_dot(svg, x, y, 20, 8)
	svg.path(f"M{x - 19} {y - 30} L{x - 19} {y - 5} Q{x} {y + 8} {x + 19} {y - 5} L{x + 19} {y - 30} Z", "#C8505A", INK, 2.4)
	svg.line([(x - 16, y - 26), (x - 6, y - 2), (x + 4, y - 24), (x + 15, y - 6)], "#FFF0CF", 2.4)
	svg.ellipse(x, y - 30, 19, 8, "#FFF3DC", INK, 2.4)
	svg.line([(x - 8, y - 44), (x + 4, y - 30)], "#8E5D3E", 4.0)


def lute(svg, u, v):
	x, y = at(u, v, BAND_FLOOR)
	shadow_dot(svg, x, y, 14, 6)
	svg.line([(x, y - 22), (x + 6, y - 58)], INK, 9)
	svg.line([(x, y - 22), (x + 6, y - 58)], "#8E5D3E", 5)
	svg.ellipse(x - 2, y - 14, 14, 17, "#D99A3E", INK, 2.4)
	svg.circle(x - 2, y - 17, 4.5, "#5B3B3A")


def band_back(level, winter):
	cu, cv = BAND_AT
	radius, height = BAND_RADIUS[level], BAND_HEIGHT[level]
	svg = canvas(4, winter)
	rng = seeded(f"band_back{level}")
	ground_patch(svg, (2.0, 2.0), 1.86, "#CFC4BC" if level >= 2 else SOIL, rng, "#B7AA9C" if level >= 2 else "#D3B483", 34)
	svg.poly([(x + 16, y + 9) for x, y in octagon(cu, cv, radius, 0)], SHADOW, opacity=0.22)
	for i in range(8):
		a, b = octagon_spot(cu, cv, radius, i), octagon_spot(cu, cv, radius, (i + 1) % 8)
		if 90 <= 45 * i <= 270:
			svg.iso_poly([(*a, 0), (*b, 0), (*b, BAND_FLOOR), (*a, BAND_FLOOR)], "#8E5D3E" if level == 1 else "#C9BFB8", INK, 2.0)
	top = octagon(cu, cv, radius, BAND_FLOOR)
	svg.poly(top, "#C99563" if level < 3 else "#D9CBBE", INK, 2.4)
	for i in range(8):
		svg.line([at(cu, cv, BAND_FLOOR), top[i]], "#8E5D3E" if level < 3 else "#A8978A", 1.6)
	svg.poly(octagon(cu, cv, radius * 0.45, BAND_FLOOR), "#E6B184" if level < 3 else "#FFD983", INK, 1.8)
	posts = (0, 1, 2) if level == 1 else (0, 1, 2)
	for i in posts:
		pole(svg, *octagon_spot(cu, cv, radius * 0.94, i), BAND_FLOOR, height, "#FFF0CF" if level >= 2 else "#C9925F")
	drum_instrument(svg, cu + 0.55, cv + 0.1)
	if level >= 2:
		lute(svg, cu - 0.1, cv + 0.65)
	if level >= 3:
		x, y = at(cu + 0.5, cv + 0.55, BAND_FLOOR)
		svg.path(f"M{x - 4} {y} L{x - 4} {y - 34} Q{x + 20} {y - 52} {x + 14} {y - 30} Q{x + 8} {y - 22} {x + 4} {y - 34}", "none", "#D99A3E", 7.0)
		box3(svg, 0.25, 0.75, 2.3, 2.46, 10, 18, "#A56A43", INK, 1.8)
		box3(svg, 2.3, 2.46, 0.25, 0.75, 10, 18, "#A56A43", INK, 1.8)
	drifts(svg, ((0.4, 0.5, 0, 14), (3.4, 1.0, 0, 14), (1.0, 3.5, 0, 14)))
	save(svg, path("bandstand", level, "back"))


def band_roof(svg, rng, level, winter):
	cu, cv = BAND_AT
	radius, height = BAND_RADIUS[level], BAND_HEIGHT[level]
	rim = octagon(cu, cv, radius + 0.16, height)
	rise = {1: 78, 2: 108, 3: 96}[level]
	apex = at(cu, cv, height + rise)
	colors = {1: ("#E9D9B0", "#C8505A"), 2: ("#4F93A0", "#FFF0CF"), 3: ("#8E6BA8", "#FFD983")}[level]
	for i in (7, 6, 0, 5, 1, 4, 2, 3):
		a, b = rim[i], rim[(i + 1) % 8]
		color = colors[i % 2]
		shade = {2: 0.06, 3: 0.0, 4: -0.1, 5: -0.2}.get(i, -0.28)
		control = ((a[0] + apex[0]) / 2, (a[1] + apex[1]) / 2 + (0 if level == 1 else 12))
		other = ((b[0] + apex[0]) / 2, (b[1] + apex[1]) / 2 + (0 if level == 1 else 12))
		svg.path(f"M{a[0]} {a[1]} Q{control[0]} {control[1]} {apex[0]} {apex[1]} Q{other[0]} {other[1]} {b[0]} {b[1]} Z", tone(color, shade), INK, 2.4)
	for i in (2, 3, 4, 5, 1):
		a, b = rim[i], rim[(i + 1) % 8]
		if i == 1:
			continue
		svg.path(f"M{a[0]} {a[1]} Q{(a[0] + b[0]) / 2} {(a[1] + b[1]) / 2 + 26} {b[0]} {b[1]} Z", colors[1] if i % 2 else colors[0], INK, 2.0)
		svg.circle((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 15, 3.2, "#FFD15C", INK, 1.2)
	if level >= 3:
		drum(svg, cu, cv, 0.3, height + rise - 22, 30, "#FBEBD0", rng, 8)
		apex = at(cu, cv, height + rise + 54)
		base = arc(cu, cv, 0.46, height + rise + 6, FRONT_ANGLE, FRONT_ANGLE - 180, 12)
		svg.path(f"M{base[0][0]} {base[0][1]} Q{base[0][0] + 6} {apex[1] + 4} {apex[0]} {apex[1] - 8} Q{base[-1][0] - 6} {apex[1] + 4} {base[-1][0]} {base[-1][1]} Q{apex[0]} {base[6][1] + 8} {base[0][0]} {base[0][1]} Z", "#FFD15C", INK, 2.6)
	x, y = apex[0], apex[1] - (8 if level >= 3 else 0)
	if level == 1:
		flag(svg, x, y, "#C8505A", 30, 26)
	else:
		svg.line([(x, y), (x, y - 20)], INK, 4)
		svg.path(f"M{x - 13} {y - 46} Q{x - 18} {y - 20} {x} {y - 20} Q{x + 18} {y - 20} {x + 13} {y - 46}", "none", INK, 8.0)
		svg.path(f"M{x - 13} {y - 46} Q{x - 18} {y - 20} {x} {y - 20} Q{x + 18} {y - 20} {x + 13} {y - 46}", "none", "#FFD15C", 4.4)
		for dx in (-5, 0, 5):
			svg.line([(x + dx, y - 22), (x + dx, y - 42)], "#FFF4C8", 1.4)
		svg.line([(x - 12, y - 41), (x + 12, y - 41)], "#FFD15C", 3.4)
	if winter:
		snow_blob(svg, apex[0], height and apex[1] + 30, 40, 12)


def band_front(level, winter):
	cu, cv = BAND_AT
	radius, height = BAND_RADIUS[level], BAND_HEIGHT[level]
	svg = canvas(4, winter)
	rng = seeded(f"band_front{level}")
	color = "#FFF0CF" if level >= 2 else "#C9925F"
	for i in (3, 4, 5):
		pole(svg, *octagon_spot(cu, cv, radius * 0.94, i), BAND_FLOOR, height, color)
	if level >= 2:
		for i in (2, 3, 5):
			a, b = octagon_spot(cu, cv, radius * 0.94, i), octagon_spot(cu, cv, radius * 0.94, (i + 1) % 8)
			for k in (0.33, 0.66):
				u, v = a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k
				pole(svg, u, v, BAND_FLOOR, BAND_FLOOR + 30, color, 4)
			svg.iso_line([(*a, BAND_FLOOR + 32), (*b, BAND_FLOOR + 32)], INK, 9)
			svg.iso_line([(*a, BAND_FLOOR + 32), (*b, BAND_FLOOR + 32)], "#A56A43", 5.4)
	band_roof(svg, rng, level, winter)
	if level >= 3:
		for i in (3, 5):
			x, y = at(*octagon_spot(cu, cv, radius * 0.94, i), height - 52)
			lantern(svg, x, y)
	save(svg, path("bandstand", level, "front"))


def band_walls(level, winter):
	cu, cv = BAND_AT
	radius = BAND_RADIUS[level]
	svg = canvas(4, winter)
	rng = seeded(f"band_walls{level}")
	for i in range(8):
		pole(svg, *octagon_spot(cu, cv, radius * 0.94, i), BAND_FLOOR, 90, "#C9925F")
	plank_stack(svg, rng, 0.4, 1.4, 0.4, 3, 0.11, 3)
	save(svg, path("bandstand", level, "walls"))


def band_record(level):
	cu, cv = BAND_AT
	half = BAND_RADIUS[level] * 0.75
	record("bandstand", level, 4, (cu - half, cu + half, cv - half, cv + half), (2.0, 0.5), work=BAND_WORK[:level])


TEXTILE_YARD = (0.3, 3.7, 0.3, 3.7)
TEXTILE_ROOF = (0.3, 3.7, 2.3, 3.7)
TEXTILE_WORK = ((2.9, 1.5), (1.4, 1.5), (3.0, 0.65), (1.6, 0.65))


def textile_size(level):
	return 100 + level * 12, 80 + level * 12


def dye_vat(svg, rng, u, v, color):
	barrel(svg, u, v, 22, 26, rng, color)
	x, y = at(u, v)
	svg.line([(x + 4, y - 28), (x + 24, y - 52)], INK, 6)
	svg.line([(x + 4, y - 28), (x + 24, y - 52)], "#C9925F", 3)


def textile_back(level, winter):
	height, rise = textile_size(level)
	svg = canvas(4, winter)
	rng = seeded(f"textile_back{level}")
	ground_patch(svg, (2.0, 2.0), 1.96, "#C9B89C", rng, "#B7A488", 36)
	contact_shadow(svg, *TEXTILE_YARD)
	stone_base(svg, rng, *TEXTILE_YARD, 0, 4 + level * 3, 1)
	plank_floor(svg, rng, TEXTILE_YARD)
	inner_walls(svg, rng, TEXTILE_ROOF, min(height, 134), "#F0DDBE", "#8E6BA8", False)
	cloth_shelf(svg, rng, wall_sw(3.7, 3.7), 0.2, 1.5)
	cloth_shelf(svg, rng, wall_sw(3.7, 3.7), 1.9, 3.2)
	loom(svg, 2.55, 1.95, "#C8505A")
	loom(svg, 1.05, 1.95, "#4F93A0")
	if level >= 2:
		spinning_wheel(svg, 3.1, 1.0)
		rug(svg, 0.55, 1.4, 2.35, 3.2, "#8E6BA8")
	if level >= 3:
		table(svg, 1.3, 1.9, 0.9, 1.25, 34)
	for index, (u, v) in enumerate(((0.55, 1.9), (0.55, 1.3), (0.55, 0.7))[: level]):
		dye_vat(svg, rng, u, v, CLOTHS[index])
	for u, v, color in ((3.35, 0.5, "#F4A0B0"), (2.4, 0.4, "#FFD983")):
		x, y = at(u, v)
		shadow_dot(svg, x, y, 14)
		svg.ellipse(x, y - 8, 14, 10, color, tone(color, -0.55), 2.0)
		svg.curve([(x - 12, y - 8), (x, y - 14), (x + 12, y - 6)], tone(color, -0.25), 1.6)
	drifts(svg, ((0.3, 0.3, 6, 15), (3.6, 0.35, 6, 13), (0.3, 1.6, 6, 12)))
	save(svg, path("textile_workshop", level, "back"))


def textile_frame(svg, rng, height):
	u0, u1, v0, v1 = TEXTILE_ROOF
	for u in (u1, (u0 + u1) / 2, u0):
		post(svg, u, v0, height, "#A56A43", 0.06)
	beam(svg, wall_sw(v0, u1), (0.0, height - 4), (u1 - u0, height - 4), 10.0, TIMBER, rng)
	side = wall_se(u0, v0)
	length = v1 - v0
	quad(svg, side, 0, length, 0, 44, "#E9D0A0", INK, 2.0)
	boards(svg, side, 0, length, 0, 44, 0.15, "#8E6BA8", rng)
	for t in (0.04, length - 0.04):
		beam(svg, side, (t, 0), (t, height), 8.0, TIMBER, rng)
	beam(svg, side, (0, height - 4), (length, height - 4), 9.0, TIMBER, rng)


def drying_frame(svg, rng, u0, u1, v, height, first, winter):
	for u in (u1, u0):
		pole(svg, u, v, 0, height + 12, "#A56A43", 8)
	count = 3
	width = (u1 - u0 - 0.12) / count
	for i in range(count):
		a = u1 - 0.06 - width * i
		b = a - width + 0.04
		color = CLOTHS[(first + i) % len(CLOTHS)]
		low = 92 + rng.uniform(0, 30)
		points = [at(a, v, height), at(b, v, height), at(b, v, low + 8), at((a + b) / 2, v, low - 6), at(a, v, low)]
		svg.poly(points, color, tone(color, -0.55), 2.0)
		svg.line([at((a + b) / 2, v, height - 4), at((a + b) / 2, v, low + 4)], tone(color, 0.35), 3.0)
		svg.line([at(a - 0.02, v, low + 30), at(b + 0.02, v, low + 30)], "#FFF0CF", 4.0)
	svg.iso_line([(u1 + 0.08, v, height), (u0 - 0.08, v, height)], INK, 10)
	svg.iso_line([(u1 + 0.08, v, height), (u0 - 0.08, v, height)], "#C9925F", 6)
	if winter:
		snow_blob(svg, *at((u0 + u1) / 2, v, height + 6), 22, 6)


def textile_front(level, winter):
	height, rise = textile_size(level)
	u0, u1, v0, v1 = TEXTILE_ROOF
	svg = canvas(4, winter)
	rng = seeded(f"textile_front{level}")
	textile_frame(svg, rng, height)

	def loft(face, width):
		x, y = face(width / 2, height + rise * 0.42, 0.02)
		svg.circle(x, y, 17, FRAME, INK, 2.2)
		svg.circle(x, y, 11, "#FFCB66", INK, 1.6)
		for angle in range(0, 180, 45):
			dx, dy = 11 * math.cos(math.radians(angle)), 11 * math.sin(math.radians(angle))
			svg.line([(x - dx, y - dy), (x + dx, y + dy)], FRAME, 1.8)

	gambrel(svg, rng, TEXTILE_ROOF, height, rise, "plum", "u", "#F0DDBE", loft, 3, 16, winter)
	drying_frame(svg, rng, 0.35, 1.45, v0 - 0.12, height + rise * 0.6 + level * 18, 0, winter)
	if level >= 2:
		drying_frame(svg, rng, 2.75, 3.7, v0 - 0.12, height + rise * 0.4 + level * 10, 3, winter)
	if level >= 3:
		dormer(svg, rng, 2.0, v0 + 0.2, height + 24, "plum")
		flag(svg, *at(0.35, v0 - 0.12, height + rise * 0.6 + level * 18 + 12), "#FFD15C", 28, 28)
		lantern(svg, *at(2.0, v0 - 0.1, height - 30))
	save(svg, path("textile_workshop", level, "front"))


def textile_walls(level, winter):
	svg = canvas(4, winter)
	rng = seeded(f"textile_walls{level}")
	textile_frame(svg, rng, min(textile_size(level)[0], 134))
	plank_stack(svg, rng, 2.2, 3.4, 0.4, 3, 0.11, 3)
	stone_stack(svg, rng, 0.45, 0.45, 3, 2)
	save(svg, path("textile_workshop", level, "walls"))


def textile_record(level):
	record("textile_workshop", level, 4, TEXTILE_ROOF, (2.0, 0.3), work=TEXTILE_WORK[: 1 + level])


FARM_WORK = ((3.05, 1.2), (3.05, 2.2), (1.2, 3.05), (2.2, 3.05), (3.05, 4.4), (4.4, 3.05), (3.05, 0.7), (0.7, 3.05))
MILL_AT = (5.3, 3.25)


def hay_bale(svg, u, v, base=0):
	box3(svg, u, u + 0.42, v, v + 0.28, base, base + 22, "#E9B84E", "#8A5A2A", 2.0)
	for k in (0.12, 0.3):
		svg.iso_line([(u + k, v, base), (u + k, v, base + 22), (u + k, v + 0.28, base + 22)], "#8A5A2A", 2.4)


def farm_back(level, winter, phase=""):
	svg = canvas(6, winter)
	rng = seeded("farm_back")
	ground_patch(svg, (3.0, 3.0), 2.74, "#BE9A6C", rng, "#C7A072", 44)
	fence_run(svg, (5.85, 0.2), (5.85, 5.85), rng, 30)
	fence_run(svg, (5.85, 5.85), (0.2, 5.85), rng, 30)
	cast_shadow(svg, *FARM_PLAN, 0.4)
	contact_shadow(svg, *FARM_PLAN)
	plank_floor(svg, rng, FARM_PLAN, "#B58556")
	inner_walls(svg, rng, FARM_PLAN, 116, "#C4604A", "#8E3F35", False)
	for u, v in ((5.2, 4.1), (5.2, 4.55), (4.9, 5.2)):
		sack(svg, *at(u, v), "#E9D5B5", rng)
	barrel(svg, 4.3, 5.3, 14, 32, rng)
	farm_crops(svg, rng, phase)
	scarecrow(svg, *at(3.05, 0.45), rng)
	hay_bale(svg, 3.3, 4.6)
	hay_bale(svg, 3.3, 4.95)
	hay_bale(svg, 3.33, 4.75, 22)
	box3(svg, 4.4, 5.2, 3.35, 3.65, 0, 22, "#8E5D3E", INK, 2.0)
	svg.iso_poly([(4.45, 3.39, 22), (5.15, 3.39, 22), (5.15, 3.61, 22), (4.45, 3.61, 22)], "#8FD0E8", INK, 1.6)
	ground_decor(svg, rng, ((5.7, 3.1), (0.45, 3.05), (3.05, 5.65), (3.05, 3.05)), ((0.4, 0.4, "#FFF0D0"), (5.5, 0.35, "#F4A0B0")))
	drifts(svg, ((5.85, 3.0, 30, 9), (3.0, 5.85, 30, 9), (0.2, 3.0, 30, 9), (3.05, 3.05, 0, 20)))
	save(svg, path("farm", level, "back", phase))


def windmill(svg, rng, u, v, height, winter):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 56, 24)
	top = y - height
	svg.path(f"M{x - 46} {y} L{x - 28} {top} L{x + 28} {top} L{x + 46} {y} Q{x} {y + 24} {x - 46} {y} Z", "#F0DDBE", INK, 2.8)
	svg.path(f"M{x + 8} {top} L{x + 28} {top} L{x + 46} {y} Q{x + 30} {y + 10} {x + 14} {y + 12} Z", SHADOW, opacity=0.2)
	for k in (0.34, 0.68):
		half = 46 - 18 * k
		svg.path(f"M{x - half} {y - height * k} Q{x} {y - height * k + 16} {x + half} {y - height * k}", "none", TIMBER, 6.0)
	svg.path(f"M{x - 13} {y + 9} L{x - 13} {y - 34} Q{x} {y - 50} {x + 13} {y - 34} L{x + 13} {y + 10} Z", "#8E5D3E", INK, 2.4)
	svg.ellipse(x, y - height * 0.56, 9, 11, "#FFCB66", INK, 2.0)
	svg.path(f"M{x - 38} {top + 2} Q{x - 30} {top - 34} {x} {top - 46} Q{x + 30} {top - 34} {x + 38} {top + 2} Q{x} {top + 16} {x - 38} {top + 2} Z", "#B8454F", INK, 2.8)
	hub = (x - 6, top - 8)
	for degrees in (28, 118, 208, 298):
		angle = math.radians(degrees)
		dx, dy = math.cos(angle), -math.sin(angle)
		tip = (hub[0] + dx * 108, hub[1] + dy * 108)
		side = (-dy * 24, dx * 24)
		start = (hub[0] + dx * 26, hub[1] + dy * 26)
		sail = [start, tip, (tip[0] + side[0], tip[1] + side[1]), (start[0] + side[0], start[1] + side[1])]
		svg.poly(sail, "#FFF3DC", INK, 2.6)
		for k in (0.25, 0.5, 0.75):
			a = (start[0] + (tip[0] - start[0]) * k, start[1] + (tip[1] - start[1]) * k)
			svg.line([a, (a[0] + side[0], a[1] + side[1])], TIMBER, 2.6)
		svg.line([hub, tip], INK, 8)
		svg.line([hub, tip], "#A56A43", 4.6)
	svg.circle(hub[0], hub[1], 11, "#FFD15C", INK, 2.6)
	if winter:
		snow_blob(svg, x, top - 40, 24, 9)


def farm_front(level, winter):
	svg = canvas(6, winter)
	rng = seeded(f"farm_front{level}")
	u0, u1, v0, v1 = FARM_PLAN
	height = 108 if level == 2 else 116
	walls(svg, rng, u0, u1, v0, v1, height, 2, "boards", "#BF5B47")
	front = wall_sw(v0, u1)
	quad(svg, front, 0.4, 1.4, 0, 100, FRAME, INK, 2.2)
	quad(svg, front, 0.47, 1.33, 0, 94, "#4A2A22", INK, 1.8)
	for a, b in ((0.48, 0.89), (0.91, 1.32)):
		quad(svg, front, a, b, 1, 92, "#A9704C", FRAME, 3.6, out=0.025)
		stroke(svg, front, ((a, 3), (b, 90)), FRAME, 3.6, out=0.025)
		stroke(svg, front, ((a, 90), (b, 3)), FRAME, 3.6, out=0.025)
	window(svg, wall_se(u0, v0), 0.7, 1.08, 46, 82, rng, rise=10, lit=0.7)

	def loft(face, width):
		quad(svg, face, width / 2 - 0.3, width / 2 + 0.3, height + 8, height + 54, "#4A2A22", FRAME, 4.0)
		quad(svg, face, width / 2 - 0.26, width / 2 + 0.26, height + 9, height + 26, "#E9B84E", "#8A5A2A", 1.8, out=0.02)

	gambrel(svg, rng, FARM_PLAN, height, 92 if level == 2 else 104, "cocoa", "v", "#BF5B47", loft, 3, 12, winter)
	if level >= 3:
		windmill(svg, rng, *MILL_AT, 196, winter)
	save(svg, path("farm", level, "front"))


def farm_walls(level, winter):
	svg = canvas(6, winter)
	rng = seeded(f"farm_walls{level}")
	u0, u1, v0, v1 = FARM_PLAN
	walls(svg, rng, u0, u1, v0, v1, 70, 1, "boards", "#C4604A")
	for u, v in ((u1, v0), (u0, v0), (u0, v1)):
		post(svg, u, v, 116, "#B5754A", 0.06)
	plank_stack(svg, rng, 4.0, 5.0, 3.3, 3, 0.1, 3)
	save(svg, path("farm", level, "walls"))


def farm_record(level):
	record("farm", level, 6, FARM_PLAN, (4.8, FARM_PLAN[2]), work=FARM_WORK[: 2 + level * 2], fences=FARM_FENCES)


def build_services():
	for winter in (False, True):
		for level in (1, 2, 3):
			for back, front, wall_stage in (
				(healer_back, healer_front, healer_walls),
				(band_back, band_front, band_walls),
				(textile_back, textile_front, textile_walls),
			):
				back(level, winter)
				front(level, winter)
				wall_stage(level, winter)
		for level in (2, 3):
			for phase in FARM_PHASES if not winter else ("",):
				farm_back(level, winter, phase)
			farm_front(level, winter)
			farm_walls(level, winter)
	for level in (1, 2, 3):
		healer_record(level)
		band_record(level)
		textile_record(level)
	for level in (2, 3):
		farm_record(level)
