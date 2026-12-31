import math

from materials import tone, seeded, wall_sw, wall_se, quad, stroke, boards, beam, box3, shingles, ground_patch, contact_shadow, cast_shadow, snow_blob, shadow_dot
from homestead import IRON, TIMBER, FRAME, plank_door, window, barrel, flowerpot, ground_decor, drifts, fence_run
from kit import ROOFS, stone_base, hip_roof, lantern, lamp_post, flag, weathervane, crate, plank_stack, post, walls, block
from iso import at, SHADOW
from svg import INK, Svg
from interiors import canvas, save, record, plank_floor, inner_walls, table, stool, rug, FARM_FENCES
from shapes import around, arc, drum, pole

SOIL = "#C3A070"
PLAN = (1.2, 2.75, 1.2, 2.75)
WORK = ((1.6, 0.7), (0.7, 1.6), (0.65, 0.65))
WALLS = {"optician": "#A9CBD6", "beauty_salon": "#F2C3CC", "boutique": "#C9B0DC"}
TRIM = {"optician": "#4F7F93", "beauty_salon": "#B8556B", "boutique": "#6E4F8E"}


def path(name, level, layer):
	return f"buildings/{name}/level_{level}_{layer}"


def shop_height(level):
	return 108 + level * 14


def shop_openings(svg, rng, name, level, front, side, width, depth):
	door = width * 0.3
	plank_door(svg, front, door - 0.27, door + 0.27, 98, TRIM[name], rng, 18)
	window(svg, front, width * 0.6, width * 0.6 + 0.42 + level * 0.04, 36, 92, rng, rise=14 if name == "beauty_salon" else 6, lit=1.0)
	window(svg, side, depth * 0.34, depth * 0.34 + 0.46, 42, 90, rng, shutters=TRIM[name], rise=12, lit=0.75)


def striped_awning(svg, width, door_t, height, color, v0, u1, span):
	front = wall_sw(v0, u1)
	out = wall_sw(v0 - 0.22, u1)
	count = 7
	for i in range(count):
		a, b = door_t + span * i / count, door_t + span * (i + 1) / count
		own = color if i % 2 == 0 else "#FFF0CF"
		svg.poly([front(a, height + 20), front(b, height + 20), out(b, height), out(a, height)], own, tone(color, -0.5), 1.6)
		p, q = out(a, height), out(b, height)
		svg.path(f"M{p[0]} {p[1]} Q{(p[0] + q[0]) / 2} {(p[1] + q[1]) / 2 + 16} {q[0]} {q[1]} Z", own, tone(color, -0.5), 1.6)


def spectacles(svg, x, y, size):
	for dx in (-27 * size, 27 * size):
		svg.circle(x + dx, y, 22 * size, "#BFE6F4", INK, 11 * size)
		svg.circle(x + dx, y, 22 * size, "none", "#FFD15C", 6 * size)
		svg.line([(x + dx - 11 * size, y - 4 * size), (x + dx - 2 * size, y - 13 * size)], "#FFFFFF", 4 * size)
	svg.path(f"M{x - 7 * size} {y - 4} Q{x} {y - 14 * size} {x + 7 * size} {y - 4}", "none", INK, 9 * size)
	svg.path(f"M{x - 7 * size} {y - 4} Q{x} {y - 14 * size} {x + 7 * size} {y - 4}", "none", "#FFD15C", 5 * size)


def scissors(svg, x, y, size):
	for side in (-1, 1):
		svg.line([(x - 18 * side * size, y + 22 * size), (x + 20 * side * size, y - 34 * size)], INK, 12 * size)
		svg.line([(x - 18 * side * size, y + 22 * size), (x + 20 * side * size, y - 34 * size)], "#E4E9EF", 7 * size)
		svg.circle(x - 21 * side * size, y + 30 * size, 11 * size, "none", INK, 11 * size)
		svg.circle(x - 21 * side * size, y + 30 * size, 11 * size, "none", "#E9587A", 6.5 * size)
	svg.circle(x, y - 6 * size, 4.5 * size, "#FFD15C", INK, 1.6)


def big_hat(svg, x, y, size, level):
	svg.ellipse(x, y, 48 * size, 17 * size, "#E8617A", INK, 3.0)
	crown = f"M{x - 27 * size} {y - 4 * size} Q{x - 26 * size} {y - 46 * size} {x} {y - 46 * size} Q{x + 26 * size} {y - 46 * size} {x + 27 * size} {y - 4 * size} Q{x} {y + 9 * size} {x - 27 * size} {y - 4 * size} Z"
	svg.path(crown, "#F07E93", INK, 3.0)
	svg.path(f"M{x - 27 * size} {y - 15 * size} Q{x} {y - 2 * size} {x + 27 * size} {y - 15 * size}", "none", "#FFF0CF", 9 * size)
	if level >= 2:
		for dx, dy in ((16, -12), (24, -18), (15, -21)):
			svg.circle(x + dx * size, y + dy * size, 6 * size, "#FFD983", "#8A5A2A", 1.6)
	if level >= 3:
		feather = f"M{x - 16 * size} {y - 26 * size} Q{x - 62 * size} {y - 52 * size} {x - 46 * size} {y - 84 * size} Q{x - 20 * size} {y - 66 * size} {x - 16 * size} {y - 26 * size} Z"
		svg.path(feather, "#8FD0C8", "#2F6E68", 2.4)
		svg.line([(x - 16 * size, y - 26 * size), (x - 42 * size, y - 72 * size)], "#2F6E68", 2.2)


def mannequin(svg, u, v, color):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 16, 7)
	svg.line([(x, y), (x, y - 22)], INK, 5)
	svg.path(f"M{x - 17} {y - 18} Q{x - 7} {y - 34} {x - 9} {y - 42} Q{x - 13} {y - 58} {x} {y - 58} Q{x + 13} {y - 58} {x + 9} {y - 42} Q{x + 7} {y - 34} {x + 17} {y - 18} Q{x} {y - 11} {x - 17} {y - 18} Z", color, tone(color, -0.55), 2.2)
	svg.line([(x - 8, y - 41), (x + 8, y - 41)], "#FFF0CF", 3.0)
	svg.circle(x, y - 66, 8, "#F6E4C4", INK, 2.0)


def yard_back(name, level, winter):
	svg = canvas(3, winter)
	rng = seeded(f"{name}_back{level}")
	ground_patch(svg, (1.5, 1.5), 1.36, "#CFC4BC" if level >= 2 else SOIL, rng, "#B7AA9C" if level >= 2 else "#D3B483", 30)
	cast_shadow(svg, *PLAN, 0.3)
	contact_shadow(svg, *PLAN)
	stone_base(svg, rng, *PLAN, 0, 6 + level * 2, 1)
	plank_floor(svg, rng, PLAN)
	inner_walls(svg, rng, PLAN, min(shop_height(level), 134), "#F5E6CE", TRIM[name], False)
	u0, u1, v0, v1 = PLAN
	back = wall_sw(v1, u1)
	if name == "optician":
		for h in (48, 78):
			stroke(svg, back, ((0.2, h), (1.35, h)), TIMBER, 5.0)
			for i in range(3 + (level >= 2)):
				x, y = back(0.35 + i * 0.3, h + 10, 0.03)
				svg.circle(x - 6, y, 5, "#BFE6F4", INK, 2.0)
				svg.circle(x + 6, y, 5, "#BFE6F4", INK, 2.0)
	elif name == "beauty_salon":
		for i in range(min(level, 2)):
			x, y = back(0.4 + i * 0.65, 72, 0.03)
			svg.ellipse(x, y, 18, 27, "#FFD15C", INK, 2.4)
			svg.ellipse(x, y, 13, 21, "#CFEAF2", INK, 1.6)
			svg.line([(x - 6, y - 4), (x + 2, y - 14)], "#FFFFFF", 3.0)
			stool(svg, u1 - 0.4 - i * 0.65, v1 - 0.35)
	else:
		stroke(svg, back, ((0.15, 84), (1.4, 84)), IRON, 4.5)
		for i in range(5):
			color = ("#C8505A", "#4F93A0", "#FFD983", "#8CC56B", "#F4A0B0")[i]
			x, y = back(0.28 + i * 0.24, 82, 0.05)
			svg.path(f"M{x - 4} {y} L{x + 4} {y} L{x + 13} {y + 40} Q{x} {y + 46} {x - 13} {y + 40} Z", color, tone(color, -0.55), 1.6)
	rug(svg, u0 + 0.25, u1 - 0.45, v0 + 0.25, v1 - 0.45, TRIM[name])
	for u, v in WORK[:level]:
		x, y = at(u - 0.02, v + 0.36)
		table(svg, u - 0.22, u + 0.14, v + 0.22, v + 0.5, 28)
		x, y = at(u - 0.04, v + 0.36, 28)
		if name == "optician":
			svg.circle(x - 6, y - 5, 5, "#BFE6F4", INK, 2.0)
			svg.circle(x + 6, y - 5, 5, "#BFE6F4", INK, 2.0)
		elif name == "beauty_salon":
			svg.path(f"M{x - 8} {y} v-14 h8 v14 Z", "#8FD0C8", INK, 1.6)
			svg.path(f"M{x + 3} {y} v-10 h7 v10 Z", "#F4A0B0", INK, 1.6)
		else:
			svg.path(f"M{x - 12} {y - 2} L{x} {y - 9} L{x + 12} {y - 1} L{x} {y + 5} Z", "#F4A0B0", "#8A3A4E", 1.8)
	drifts(svg, ((0.35, 0.35, 0, 13), (2.75, 0.5, 0, 11), (0.5, 2.75, 0, 11)))
	save(svg, path(name, level, "back"))


def box_shell(svg, rng, name, level, height):
	u0, u1, v0, v1 = PLAN
	walls(svg, rng, u0, u1, v0, v1, height, min(level, 2), "plaster", WALLS[name])
	front, side = wall_sw(v0, u1), wall_se(u0, v0)
	shop_openings(svg, rng, name, level, front, side, u1 - u0, v1 - v0)
	return front, side


def optician_front(level, winter):
	svg = canvas(3, winter)
	rng = seeded(f"optician_front{level}")
	u0, u1, v0, v1 = PLAN
	height = shop_height(level)
	front, side = box_shell(svg, rng, "optician", level, height)
	svg.iso_poly([(u0, v0, height), (u1, v0, height), (u1, v1, height), (u0, v1, height)], "#7E7482", INK, 2.4)
	for surface, length in ((wall_se(u0, v0), v1 - v0),):
		quad(svg, surface, 0, length, height, height + 14, tone(WALLS["optician"], -0.24), INK, 2.0)
		stroke(svg, surface, ((0, height + 14), (length, height + 14)), FRAME, 6.0)
	if level >= 3:
		cu, cv = (u0 + u1) / 2 - 0.1, v1 - 0.55
		x, y = at(cu, cv, height)
		svg.path(f"M{x - 46} {y} Q{x - 44} {y - 62} {x} {y - 64} Q{x + 44} {y - 62} {x + 46} {y} Q{x} {y + 22} {x - 46} {y} Z", "#D9E2EC", INK, 2.8)
		svg.path(f"M{x - 8} {y - 62} Q{x + 4} {y - 30} {x + 2} {y + 10}", "none", "#8E96A0", 5.0)
		svg.line([(x + 2, y - 40), (x + 56, y - 86)], INK, 18)
		svg.line([(x + 2, y - 40), (x + 56, y - 86)], "#C9925F", 12)
		svg.ellipse(x + 58, y - 88, 8, 10, "#BFE6F4", INK, 2.4)
	step = (u1 - u0) / 5
	rises = (34, 70, 104, 70, 34)
	points = [front(0, height)]
	for i, rise in enumerate(rises):
		points += [front(i * step, height + rise), front((i + 1) * step, height + rise)]
	points.append(front(u1 - u0, height))
	svg.poly(points, WALLS["optician"], INK, 2.6)
	for i, rise in enumerate(rises):
		stroke(svg, front, ((i * step - 0.02, height + rise), ((i + 1) * step + 0.02, height + rise)), FRAME, 8.0)
	beam(svg, front, (0.0, height), (u1 - u0, height), 8.0, TIMBER, rng)
	x, y = front((u1 - u0) / 2, height + 34, 0.05)
	spectacles(svg, x, y, 0.6 + level * 0.06)
	if level >= 2:
		striped_awning(svg, u1 - u0, (u1 - u0) * 0.52, 98, "#4F93A0", v0, u1, 0.7)
		lamp_post(svg, 0.3, 0.95, 68)
	if winter:
		for i, rise in enumerate(rises):
			snow_blob(svg, *front(i * step + step / 2, height + rise + 4), 14, 5)
	save(svg, path("optician", level, "front"))


def salon_front(level, winter):
	svg = canvas(3, winter)
	rng = seeded(f"salon_front{level}")
	u0, u1, v0, v1 = PLAN
	height = shop_height(level) - 8
	rise = 58 + level * 10
	front, side = box_shell(svg, rng, "beauty_salon", level, height)
	over, count = 0.12, 14
	a, b = u0 - over, u1 + over

	def curve(i):
		u = a + (b - a) * i / count
		return u, height - 4 + rise * math.sin(math.pi * i / count) ** 0.8

	for i in reversed(range(count)):
		(ua, ha), (ub, hb) = curve(i), curve(i + 1)
		own = tone(("#E9728A", "#F6E4C4")[i % 2], 0.1 - 0.36 * abs(i - 3) / count)
		svg.iso_poly([(ua, v0 - over, ha), (ub, v0 - over, hb), (ub, v1 + over, hb), (ua, v1 + over, ha)], own, tone(own, -0.45), 1.8)
	face = [at(u0, v0, height)] + [at(u0 + (u1 - u0) * i / count, v0, height - 8 + rise * math.sin(math.pi * i / count) ** 0.8) for i in range(count + 1)] + [at(u1, v0, height)]
	svg.poly(face, "#F5E6CE", INK, 2.4)
	rim = [at(curve(i)[0], v0 - over, curve(i)[1]) for i in range(count + 1)]
	svg.line(rim, "#8A3A4E", 13.0)
	svg.line(rim, "#FFD15C", 6.0)
	beam(svg, front, (0.0, height), (u1 - u0, height), 8.0, TIMBER, rng)
	x, y = front((u1 - u0) / 2, height + rise * 0.42, 0.05)
	scissors(svg, x, y, 0.72 + level * 0.08)
	if level >= 2:
		striped_awning(svg, u1 - u0, (u1 - u0) * 0.52, 96, "#E9728A", v0, u1, 0.72)
		px, py = at(0.55, 1.05)
		shadow_dot(svg, px, py, 14, 6)
		svg.path(f"M{px - 9} {py - 70} h18 v68 q-9 6 -18 0 Z", "#FFF3DC", INK, 2.4)
		for k in range(4):
			svg.line([(px - 8, py - 60 + k * 16), (px + 8, py - 50 + k * 16)], "#C8505A" if k % 2 else "#4F93A0", 6.0)
		svg.circle(px, py - 76, 9, "#FFD15C", INK, 2.0)
	if level >= 3:
		x, y = at((u0 + u1) / 2, v0 - over, height - 4 + rise)
		svg.circle(x, y - 24, 22, "#FFD15C", INK, 2.6)
		svg.circle(x, y - 24, 15, "#CFEAF2", INK, 2.0)
		svg.line([(x - 8, y - 26), (x + 1, y - 35)], "#FFFFFF", 3.4)
		for side_x in (-1, 1):
			svg.path(f"M{x} {y - 2} Q{x + side_x * 34} {y - 20} {x + side_x * 30} {y + 8} Q{x + side_x * 14} {y + 6} {x} {y - 2} Z", "#E9587A", "#8A3A4E", 2.2)
	if winter:
		for i in (4, 7, 10):
			u, h = curve(i)
			snow_blob(svg, *at(u, (v0 + v1) / 2, h + 3), 26, 10)
	save(svg, path("beauty_salon", level, "front"))


def mansard(svg, rng, plan, height, rise, roof_name, winter):
	palette, eave, barge, ridge = ROOFS[roof_name]
	u0, u1, v0, v1 = plan
	over, inset = 0.14, 0.3
	low = [(u1 + over, v0 - over), (u0 - over, v0 - over), (u0 - over, v1 + over)]
	high = [(u1 - inset, v0 + inset), (u0 + inset, v0 + inset), (u0 + inset, v1 - inset)]
	for first, shade in ((1, -0.18), (0, 0.04)):
		a, b, c, d = low[first], low[first + 1], high[first + 1], high[first]

		def surface(s, depth, out=0.0, a=a, b=b, c=c, d=d):
			u = (a[0] + (b[0] - a[0]) * s) * (1 - depth) + (d[0] + (c[0] - d[0]) * s) * depth
			v = (a[1] + (b[1] - a[1]) * s) * (1 - depth) + (d[1] + (c[1] - d[1]) * s) * depth
			x, y = at(u, v, height - 6 + (rise + 6) * depth)
			return (x, y - 14 * depth * (1 - depth) - out)

		svg.poly([surface(0, 0), surface(1, 0), surface(1, 1), surface(0, 1)], tone(palette[0], shade - 0.3), INK, 2.6)
		shingles(svg, surface, 4, 9, [tone(color, shade) for color in palette], rng)
		svg.line([surface(0, 0), surface(1, 0)], tone(eave, shade), 9.0)
		svg.line([surface(0, 0), surface(0, 1)], barge, 7.0)
		svg.line([surface(1, 0), surface(1, 1)], barge, 7.0)
	top = [(u1 - inset, v0 + inset, height + rise), (u0 + inset, v0 + inset, height + rise), (u0 + inset, v1 - inset, height + rise), (u1 - inset, v1 - inset, height + rise)]
	svg.iso_poly(top, tone(palette[0], 0.2), INK, 2.6)
	svg.iso_line(top + top[:1], barge, 6.0)
	if winter:
		svg.iso_poly(top, "#F4F8FF", "#A9B8D8", 2.4)


def boutique_front(level, winter):
	svg = canvas(3, winter)
	rng = seeded(f"boutique_front{level}")
	u0, u1, v0, v1 = PLAN
	height = shop_height(level) - 6
	rise = 62 + level * 8
	front, side = box_shell(svg, rng, "boutique", level, height)
	mansard(svg, rng, PLAN, height, rise, "plum", winter)
	if level >= 2:
		for t in ((u1 - u0) * 0.3, (u1 - u0) * 0.72)[: level - 1]:
			window(svg, wall_sw(v0 + 0.02, u1), t - 0.18, t + 0.18, height + 8, height + 46, rng, rise=14, lit=1.0)
	x, y = at((u0 + u1) / 2, (v0 + v1) / 2, height + rise)
	big_hat(svg, x, y - 8, 0.72 + level * 0.12, level)
	if level >= 2:
		striped_awning(svg, u1 - u0, (u1 - u0) * 0.52, 98, "#8E6BA8", v0, u1, 0.74)
		mannequin(svg, 0.5, 1.15, "#4F93A0")
	if level >= 3:
		mannequin(svg, 2.3, 0.55, "#C8505A")
		lamp_post(svg, 0.3, 1.9, 68)
	save(svg, path("boutique", level, "front"))


FRONTS = {"optician": optician_front, "beauty_salon": salon_front, "boutique": boutique_front}


def shop_walls(name, level, winter):
	svg = canvas(3, winter)
	rng = seeded(f"{name}_walls{level}")
	u0, u1, v0, v1 = PLAN
	walls(svg, rng, u0, u1, v0, v1, shop_height(level), 1, "plaster", WALLS[name])
	shop_openings(svg, rng, name, level, wall_sw(v0, u1), wall_se(u0, v0), u1 - u0, v1 - v0)
	plank_stack(svg, rng, 0.3, 1.1, 0.3, 2, 0.1, 3)
	save(svg, path(name, level, "walls"))


def shop_record(name, level):
	u0, u1, v0, v1 = PLAN
	record(name, level, 3, PLAN, (u1 - (u1 - u0) * 0.3, v0), work=WORK[:level])


BARN = {1: (4.35, 5.35, 4.35, 5.35), 2: (3.75, 5.65, 4.05, 5.65), 3: (3.55, 5.65, 3.75, 5.65)}
PASTURE_WORK = ((3.05, 4.5), (4.5, 3.05), (2.3, 3.05), (3.05, 2.3))
ANIMALS = {
	1: (("chicken", 1.2, 1.3), ("chicken", 2.2, 1.0), ("chicken", 1.0, 3.6), ("chicken", 3.9, 1.6), ("chicken", 1.9, 4.4), ("chicken", 4.8, 1.1), ("chicken", 2.6, 2.0)),
	2: (("sheep", 1.3, 1.4), ("sheep", 2.6, 1.1), ("sheep", 1.2, 3.9), ("sheep", 4.4, 1.5), ("sheep", 2.0, 4.8), ("chicken", 4.9, 3.0), ("chicken", 3.6, 1.0)),
	3: (("cattle", 1.4, 1.6), ("cattle", 4.4, 1.5), ("cattle", 1.5, 4.4), ("sheep", 2.9, 1.0), ("sheep", 1.0, 3.0), ("chicken", 4.9, 3.0)),
}
ANIMAL_KINDS = ("chicken", "sheep", "cattle")


def coop(svg, rng, winter):
	u0, u1, v0, v1 = BARN[1]
	for u, v in ((u1 - 0.08, v1 - 0.08), (u0 + 0.08, v1 - 0.08), (u1 - 0.08, v0 + 0.08), (u0 + 0.08, v0 + 0.08)):
		post(svg, u, v, 34, "#8E5D3E", 0.05)
	roof = block(svg, rng, BARN[1], 70, 52, "crimson", 1, "v", "boards", "#D9AA70", None, 5, 7, 0.16, 34, 0.5)
	face = wall_sw(v0, u1)
	quad(svg, face, 0.34, 0.66, 40, 84, "#4A2A22", FRAME, 3.4)
	for offset in (0.36, 0.64):
		svg.iso_line([(u1 - offset, v0, 36), (u1 - offset, v0 - 0.55, 0)], "#8E5D3E", 6.0)
	for k in (0.2, 0.4, 0.6, 0.8):
		svg.iso_line([(u1 - 0.36, v0 - 0.55 * k, 36 * (1 - k)), (u1 - 0.64, v0 - 0.55 * k, 36 * (1 - k))], "#C9925F", 4.0)
	return roof


def pasture_ground(svg, rng):
	ground_patch(svg, (3.0, 3.0), 2.74, "#A9B86A", rng, "#BE9A6C", 60)
	for u, v, size in ((1.4, 2.6, 0.55), (3.6, 1.4, 0.45), (2.8, 4.6, 0.5)):
		ground_patch(svg, (u, v), size, "#C7A072", rng, "#D3B483", 10)
	fence_run(svg, (5.85, 0.2), (5.85, 5.85), rng, 30)
	fence_run(svg, (5.85, 5.85), (0.2, 5.85), rng, 30)


def trough(svg, u, v, fill):
	box3(svg, u, u + 0.8, v, v + 0.3, 0, 20, "#8E5D3E", INK, 2.0)
	svg.iso_poly([(u + 0.05, v + 0.04, 20), (u + 0.75, v + 0.04, 20), (u + 0.75, v + 0.26, 20), (u + 0.05, v + 0.26, 20)], fill, INK, 1.6)


def pasture_back(level, winter, phase=""):
	svg = canvas(6, winter)
	rng = seeded("pasture_back")
	pasture_ground(svg, rng)
	cast_shadow(svg, *BARN[level], 0.4)
	contact_shadow(svg, *BARN[level])
	u0, u1, v0, v1 = BARN[level]
	if level >= 2:
		plank_floor(svg, rng, BARN[level], "#B58556")
		inner_walls(svg, rng, BARN[level], 96, "#D9C08A", "#7E5A40", False)
	trough(svg, 2.4, 0.55, "#8FD0E8")
	if level >= 2:
		trough(svg, 0.55, 2.2, "#E9C75A")
	if level >= 3:
		for u, v, base in ((4.55, 2.6, 0), (4.95, 2.6, 0), (4.75, 2.62, 22)):
			box3(svg, u, u + 0.38, v, v + 0.3, base, base + 22, "#E9B84E", "#8A5A2A", 2.0)
		barrel(svg, 3.3, 5.3, 20, 34, rng, "#E4E9EF")
		barrel(svg, 3.3, 4.85, 20, 34, rng, "#E4E9EF")
	ground_decor(svg, rng, ((5.7, 3.1), (0.45, 3.05), (3.05, 5.65)), ((0.4, 0.4, "#FFF0D0"), (5.5, 0.35, "#F4A0B0")))
	drifts(svg, ((5.85, 3.0, 30, 9), (3.0, 5.85, 30, 9), (0.2, 3.0, 30, 9), (3.05, 3.05, 0, 20)))
	save(svg, path("pasture", level, "back"))


def stable_openings(svg, rng):
	def openings(front, side, width, depth):
		quad(svg, front, width / 2 - 0.55, width / 2 + 0.55, 0, 82, FRAME, INK, 2.2)
		quad(svg, front, width / 2 - 0.48, width / 2 + 0.48, 0, 76, "#4A2A22", INK, 1.8)
		quad(svg, front, width / 2 - 0.47, width / 2 + 0.47, 2, 40, "#A9704C", FRAME, 3.6, out=0.025)
		stroke(svg, front, ((width / 2 - 0.47, 3), (width / 2 + 0.47, 39)), FRAME, 3.6, out=0.025)
		stroke(svg, front, ((width / 2 - 0.47, 39), (width / 2 + 0.47, 3)), FRAME, 3.6, out=0.025)
		for t in (depth * 0.25, depth * 0.62):
			window(svg, side, t, t + 0.36, 42, 72, rng, rise=8, lit=0.7)
	return openings


def pasture_front(level, winter):
	svg = canvas(6, winter)
	rng = seeded(f"pasture_front{level}")
	u0, u1, v0, v1 = BARN[level]
	if level == 1:
		coop(svg, rng, winter)
	else:
		height = 88 + level * 8
		walls(svg, rng, u0, u1, v0, v1, height, min(level, 2), "boards", "#B57B4E")
		stable_openings(svg, rng)(wall_sw(v0, u1), wall_se(u0, v0), u1 - u0, v1 - v0)
		top = hip_roof(svg, rng, BARN[level], height, 62 + level * 16, "cocoa" if level == 2 else "crimson", 0.2, 5, 14)
		if level >= 3:
			cu, cv = (u0 + u1) / 2, (v0 + v1) / 2
			base = height + 62 + level * 16 - 24
			box3(svg, cu - 0.24, cu + 0.24, cv - 0.24, cv + 0.24, base, base + 40, "#F0DDBE", INK, 2.2)
			top = hip_roof(svg, rng, (cu - 0.26, cu + 0.26, cv - 0.26, cv + 0.26), base + 40, 36, "crimson", 0.1, 2, 4)
		weathervane(svg, *top)
	save(svg, path("pasture", level, "front"))


def pasture_walls(level, winter):
	svg = canvas(6, winter)
	rng = seeded(f"pasture_walls{level}")
	u0, u1, v0, v1 = BARN[level]
	walls(svg, rng, u0, u1, v0, v1, 56, 1, "boards", "#B57B4E")
	for u, v in ((u1, v0), (u0, v0), (u0, v1)):
		post(svg, u, v, 96, "#B5754A", 0.06)
	plank_stack(svg, rng, 4.0, 5.0, 3.0, 3, 0.1, 3)
	save(svg, path("pasture", level, "walls"))


def pasture_record(level):
	u0, u1, v0, v1 = BARN[level]
	animals = [(kind, u, v) for kind, u, v in ANIMALS[level]]
	record("pasture", level, 6, BARN[level], ((u0 + u1) / 2, v0), work=PASTURE_WORK[: 1 + level], fences=FARM_FENCES, animals=animals)


def chicken(svg):
	svg.ellipse(0, 0, 13, 5, SHADOW, opacity=0.25)
	for dx in (-3, 4):
		svg.line([(dx, -6), (dx, 0)], "#D99A3E", 2.4)
	svg.path("M-13 -16 Q-12 -3 1 -4 Q13 -5 12 -15 Q6 -12 2 -18 Q-6 -12 -13 -22 Z", "#FFF3DC", INK, 2.0)
	svg.circle(8, -21, 7.5, "#FFF3DC", INK, 2.0)
	svg.path("M5 -28 Q8 -34 10 -28 Q13 -31 13 -26 Z", "#E0503F", INK, 1.2)
	svg.path("M14 -23 L21 -20 L14 -17 Z", "#FFB347", INK, 1.2)
	svg.circle(10, -23, 1.5, INK)
	svg.path("M-7 -13 Q0 -8 4 -13", "none", "#D9C4A8", 2.0)


def sheep(svg):
	svg.ellipse(0, 0, 30, 9, SHADOW, opacity=0.25)
	for dx in (-15, -5, 8, 17):
		svg.line([(dx, -14), (dx, 0)], "#6E4F4F", 6.0)
	for dx, dy, r in ((-16, -24, 13), (-3, -31, 15), (11, -28, 13), (-8, -19, 14), (9, -19, 13)):
		svg.circle(dx, dy, r + 1.6, INK)
	for dx, dy, r in ((-16, -24, 13), (-3, -31, 15), (11, -28, 13), (-8, -19, 14), (9, -19, 13)):
		svg.circle(dx, dy, r, "#FBF4E6")
	svg.ellipse(22, -33, 9, 11, "#8E6E66", INK, 2.0)
	svg.ellipse(13, -40, 6, 3.4, "#8E6E66", INK, 1.6)
	svg.circle(22, -43, 6, "#FBF4E6", INK, 1.6)
	svg.circle(25, -35, 1.6, INK)


def cattle(svg):
	svg.ellipse(0, 0, 44, 12, SHADOW, opacity=0.25)
	for dx in (-26, -13, 12, 24):
		svg.path(f"M{dx - 4} -22 h8 v21 h-8 Z", "#F6E4C4", INK, 2.0)
		svg.path(f"M{dx - 4} -5 h8 v6 h-8 Z", "#6E4F4F", INK, 1.4)
	svg.path("M-34 -30 Q-36 -50 -12 -50 L14 -50 Q32 -48 31 -34 Q30 -17 12 -17 L-18 -17 Q-34 -17 -34 -30 Z", "#F6E4C4", INK, 2.4)
	for body in ("M-28 -46 Q-12 -52 -10 -38 Q-18 -28 -30 -34 Z", "M4 -49 Q20 -46 16 -34 Q6 -30 2 -40 Z"):
		svg.path(body, "#B5754A")
	svg.line([(-34, -40), (-42, -18)], INK, 4.0)
	svg.circle(-42, -16, 4, "#B5754A", INK, 1.6)
	svg.path("M22 -58 Q22 -68 36 -66 Q48 -66 47 -52 Q48 -36 36 -35 Q22 -36 23 -48 Z", "#F6E4C4", INK, 2.4)
	svg.ellipse(36, -41, 11, 7, "#F4B8B0", INK, 1.8)
	for dx in (32, 41):
		svg.circle(dx, -41, 1.6, INK)
		svg.circle(dx - 1, -53, 2.0, INK)
	for side in (-1, 1):
		svg.path(f"M{35 + side * 8} -63 Q{35 + side * 17} -70 {35 + side * 14} -76", "none", "#E9D5B5", 4.0)
	svg.ellipse(20, -59, 7, 4, "#B5754A", INK, 1.6)


def build_animals():
	box = (-50, -84, 104, 100)
	for kind, painter in zip(ANIMAL_KINDS, (chicken, sheep, cattle)):
		svg = Svg(*box, 1.25)
		painter(svg)
		svg.save(f"world/animals/{kind}.svg")


def build_trades():
	build_animals()
	for winter in (False, True):
		for level in (1, 2, 3):
			for name, front in FRONTS.items():
				yard_back(name, level, winter)
				front(level, winter)
				shop_walls(name, level, winter)
			pasture_back(level, winter)
			pasture_front(level, winter)
			pasture_walls(level, winter)
	for level in (1, 2, 3):
		for name in FRONTS:
			shop_record(name, level)
		pasture_record(level)
