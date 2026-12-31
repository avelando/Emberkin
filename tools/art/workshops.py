import math

from iso import Building, at
from materials import (
	tone, seeded, wall_sw, wall_se, quad, stroke, boards, box3, stonework, ground_patch,
	cast_shadow, contact_shadow, shadow_dot, snow_blob, lerp,
)
from homestead import (
	Gabled, ASHLAR, TIMBER, FRAME, INK, IRON, plank_door, window, chimney, barrel, sack, ground_decor,
	drifts, save_building, fence_run, rock_lump,
)
from kit import (
	block, lantern, lamp_post, flag, weathervane, crate, plank_stack,
	stone_stack, ingot_stack, log_pile, post, IRON_LIGHT, ROOFS,
)

DIRT = "#C7A877"
DIRT_DEEP = "#B39163"
PAVING = "#C9BCAB"


def base_scene(svg, rng, size, fill=DIRT, inner=DIRT_DEEP):
	middle = size / 2
	ground_patch(svg, (middle, middle), middle - 0.04, fill, rng, inner, 28)


def greenery(svg, rng, size):
	ground_decor(
		svg, rng,
		((size - 0.1, size * 0.62), (0.1, size * 0.55), (size * 0.55, 0.08), (size - 0.3, 0.14)),
		pebbles=((0.16, size - 0.35, 5), (size * 0.34, 0.14, 4)),
	)


def footing(svg, plan, reach=0.55):
	cast_shadow(svg, *plan, reach)
	contact_shadow(svg, *plan)


def flame(svg, x, y, scale):
	def shape(k, lift):
		w, h = 20 * scale * k, 46 * scale * k
		return (
			f"M{x} {y - h - lift} C{x + w * 0.4} {y - h * 0.66} {x + w} {y - h * 0.5} {x + w * 0.8} {y - h * 0.2} "
			f"C{x + w * 0.6} {y + 4} {x - w * 0.6} {y + 4} {x - w * 0.8} {y - h * 0.2} "
			f"C{x - w} {y - h * 0.55} {x - w * 0.3} {y - h * 0.45} {x} {y - h - lift} Z"
		)
	svg.glow(x, y - 16, 62 * scale, 54 * scale, "#FFB347", 0.55)
	svg.path(shape(1.0, 0), "#F2703D", "#A8402A", 2.4)
	svg.path(shape(0.68, 0), "#FFB347")
	svg.path(shape(0.38, 0), "#FFE9A8")


def stone_ring(svg, rng, u, v, radius, count, stone):
	stones = sorted((math.tau * i / count for i in range(count)), key=lambda a: -(math.cos(a) + math.sin(a)))
	for angle in stones:
		x, y = at(u + math.cos(angle) * radius, v + math.sin(angle) * radius)
		rock_lump(svg, x, y, stone, rng)


def bench(svg, rng, u0, u1, v0, v1, level):
	for u, v in ((u1 - 0.07, (v0 + v1) / 2), (u0 + 0.07, (v0 + v1) / 2)):
		box3(svg, u - 0.05, u + 0.05, v - 0.05, v + 0.05, 0, 14, "#8E5D3E", INK, 1.6)
	if level == 1:
		svg.log((u1, (v0 + v1) / 2, 19), (u0, (v0 + v1) / 2, 19), 9)
	else:
		box3(svg, u0, u1, v0, v1, 14, 21, "#C9925F", INK, 1.8)
	if svg.winter:
		snow_blob(svg, *at((u0 + u1) / 2 + 0.1, (v0 + v1) / 2, 28), 14, 5)


def campfire(level, winter):
	svg = Building(2, 250)
	svg.winter = winter
	rng = seeded("campfire")
	base_scene(svg, rng, 2, DIRT if level < 3 else PAVING, DIRT_DEEP if level < 3 else "#B7AA9C")
	greenery(svg, rng, 2)
	if level >= 3:
		for ring, count in ((0.78, 24), (0.62, 18)):
			for i in range(count):
				angle = math.tau * i / count
				x, y = at(1 + math.cos(angle) * ring, 1 + math.sin(angle) * ring)
				svg.ellipse(x, y, 11, 6, tone("#C9BFB8", rng.uniform(-0.12, 0.12)), "#75636C", 1.4)
		canopy_posts = ((1.86, 1.86, 118), (1.86, 1.0, 96), (1.0, 1.86, 96))
		for u, v, h in canopy_posts:
			post(svg, u, v, h, IRON)
		cloth = [(1.86, 1.0, 96), (1.86, 1.86, 122), (1.0, 1.86, 96), (1.35, 1.35, 86)]
		svg.iso_poly(cloth, "#C8505A", "#86303B", 2.4)
		for k in (0.25, 0.5, 0.75):
			svg.iso_line([(1.86, lerp(1.0, 1.86, k), lerp(96, 122, k)), (lerp(1.35, 1.0, k), lerp(1.35, 1.86, k), lerp(86, 96, k))], "#FFF0CF", 6.0)
		if winter:
			snow_blob(svg, *at(1.72, 1.72, 118), 34, 12)
	bench(svg, rng, 0.5, 1.45, 1.6, 1.82, level)
	if level == 1:
		bench(svg, rng, 1.6, 1.82, 0.5, 1.45, level)
	else:
		box3(svg, 1.62, 1.84, 0.5, 1.45, 14, 21, "#C9925F", INK, 1.8)
	cx, cy = at(1, 1)
	svg.ellipse(cx, cy, 46, 24, "#5E4438", opacity=0.75)
	stone_ring(svg, rng, 1, 1, 0.34 + 0.03 * level, 8 + level * 2, 8 + level)
	for du, dv in ((0.26, -0.2), (-0.2, 0.26), (0.2, 0.2)):
		svg.log((1 + du, 1 + dv, 6), (1 - du * 0.4, 1 - dv * 0.4, 24), 7)
	flame(svg, cx, cy - 4, 0.8 + 0.12 * level)
	if level == 2:
		for u, v in ((0.62, 1.38), (1.38, 0.62)):
			a = at(u, v)
			svg.line([a, at(1, 1, 92)], INK, 8)
			svg.line([a, at(1, 1, 92)], "#A56A43", 4.6)
	if level >= 3:
		for u, v in ((0.58, 1.42), (1.42, 0.58), (1.45, 1.45)):
			svg.line([at(u, v), at(1, 1, 104)], INK, 6.6)
			svg.line([at(u, v), at(1, 1, 104)], IRON, 3.6)
	if level >= 2:
		x, y = at(1, 1, 58)
		top = at(1, 1, 98)
		svg.line([top, (x, y - 14)], IRON, 2.4)
		body = f"M{x - 17} {y - 10} Q{x - 20} {y + 14} {x} {y + 15} Q{x + 20} {y + 14} {x + 17} {y - 10} Z"
		svg.path(body, IRON if level >= 3 else "#8E5D3E", INK, 2.2)
		svg.ellipse(x, y - 10, 17, 6, "#E8A45A", INK, 2.0)
	if level >= 2:
		lamp_post(svg, 0.2, 1.62, 56 + level * 8, level >= 3)
	bench(svg, rng, 0.42, 1.3, 0.16, 0.36, level)
	if level == 1:
		log_pile(svg, 1.5, 0.16, 2, 2, 0.34, 7)
	else:
		barrel(svg, 1.68, 0.24, 12, 24, rng)
		crate(svg, 0.14, 0.9, 0.24, 18)
	drifts(svg, ((0.2, 0.3, 0, 14), (1.8, 1.0, 0, 12)))
	save_building(svg, "campfire", level)


def hoist(svg, rng, u, v, height, level):
	x, y = at(u, v, height)
	color = IRON if level >= 3 else TIMBER
	beam_end = (x - 26, y + 6)
	svg.line([(x, y), beam_end], INK, 10)
	svg.line([(x, y), beam_end], color, 6)
	svg.line([beam_end, (beam_end[0], beam_end[1] + 28)], "#E9D5B5", 2.2)
	sack(svg, beam_end[0], beam_end[1] + 58, "#D8B98C", rng)


def warehouse(level, winter):
	svg = Building(3, 420)
	svg.winter = winter
	rng = seeded("warehouse")
	base_scene(svg, rng, 3, PAVING, "#B7AA9C")
	greenery(svg, rng, 3)
	plan = (0.55, 2.7, 1.02, 2.62)
	wall, rise = 66 + level * 24, 72
	footing(svg, plan)

	def openings(front, side, width, depth):
		door = (0.62, 1.54)
		quad(svg, front, door[0] - 0.07, door[1] + 0.07, 0, 72, FRAME, INK, 2.2)
		quad(svg, front, door[0], door[1], 0, 66, "#4A2A22", INK, 1.8)
		middle = sum(door) / 2
		for a, b in ((door[0] + 0.01, middle - 0.01), (middle + 0.01, door[1] - 0.01)):
			boards(svg, front, a, b, 1, 64, 0.14, "#A9704C", rng, out=0.02, nails=False)
			quad(svg, front, a, b, 1, 64, "none", IRON if level >= 3 else FRAME, 3.4, out=0.02)
			stroke(svg, front, ((a, 3), (b, 62)), IRON if level >= 3 else FRAME, 3.4, out=0.02)
		window(svg, front, 0.2, 0.4, 30, 54, rng, rise=8)
		window(svg, side, 0.3, 0.55, 30, 56, rng, rise=8, lit=0.7)
		window(svg, side, 1.0, 1.25, 30, 56, rng, rise=8, lit=0.7)
		if level >= 2:
			for t in (0.3, 1.02):
				window(svg, side, t, t + 0.25, 84, 108, rng, rise=8, lit=0.7)
			quad(svg, front, 0.84, 1.32, 80, 80 + 36, "#4A2A22", FRAME, 3.6)
			stroke(svg, front, ((1.08, 80), (1.08, 116)), FRAME, 3.0)
		if level >= 3:
			x, y = front(0.36, 108, 0.03)
			svg.circle(x, y, 17, IRON, INK, 2.2)
			svg.circle(x, y, 12.5, "#FFF3D8", INK, 1.4)
			svg.line([(x, y), (x, y - 9)], INK, 2.4)
			svg.line([(x, y), (x + 7, y + 2)], INK, 2.4)

	roof = block(svg, rng, plan, wall, rise, "cocoa", level, "v", "boards" if level == 1 else "plaster", "#B9835A" if level == 1 else "#E3C99E", openings, 7, 12)
	if level >= 2:
		hoist(svg, rng, (plan[0] + plan[1]) / 2 - 0.02, plan[2] - 0.05, wall + 28, level)
	if level >= 3:
		box3(svg, 1.4, 1.84, 1.6, 2.04, wall + rise - 26, wall + rise + 26, "#C9BFB8", INK, 2.0)
		window(svg, wall_sw(1.6, 1.84), 0.12, 0.32, wall + rise - 6, wall + rise + 18, rng, rise=8)
		tip = (1.62, 1.82, wall + rise + 66)
		svg.iso_poly([(1.9, 1.54, wall + rise + 24), (1.34, 1.54, wall + rise + 24), tip], "#8E5A46", INK, 2.4)
		svg.iso_poly([(1.34, 1.54, wall + rise + 24), (1.34, 2.1, wall + rise + 24), tip], "#6B3F33", INK, 2.4)
		weathervane(svg, *at(*tip))
		if winter:
			snow_blob(svg, *at(1.62, 1.82, wall + rise + 52), 24, 9)
	crate(svg, 2.5, 0.45, 0.36, 28)
	crate(svg, 2.5, 0.86, 0.3, 22)
	crate(svg, 2.54, 0.52, 0.26, 20, 28)
	barrel(svg, 0.32, 1.2, 14, 30, rng)
	barrel(svg, 0.3, 1.62, 14, 30, rng, "#6FA8C9")
	sack(svg, *at(0.34, 0.62), "#E9D5B5", rng)
	sack(svg, *at(0.62, 0.38), "#D8B98C", rng)
	if level >= 2:
		sack(svg, *at(0.3, 0.3), "#C9A87C", rng)
		crate(svg, 1.95, 0.22, 0.3, 24)
	if level >= 3:
		lamp_post(svg, 1.2, 0.2, 70)
		crate(svg, 2.0, 0.27, 0.24, 18, 24)
		barrel(svg, 0.34, 2.05, 14, 30, rng)
	drifts(svg, ((2.85, 1.5, 0, 17), (0.2, 2.4, 0, 16), (1.6, 0.12, 0, 15)))
	save_building(svg, "warehouse", level)


def axe_stump(svg, rng, u, v):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 18)
	svg.cylinder(u, v, 0, 17, 17, "#8E5D3E", "#EBC08C", INK)
	svg.ellipse(x, y - 17, 9, 4.5, "none", "#A56A43", 1.8)
	svg.line([(x + 2, y - 20), (x + 30, y - 50)], INK, 8)
	svg.line([(x + 2, y - 20), (x + 30, y - 50)], "#C9925F", 4.4)
	svg.path(f"M{x - 11} {y - 22} Q{x - 7} {y - 38} {x + 3} {y - 36} L{x + 12} {y - 26} L{x + 2} {y - 17} Z", IRON_LIGHT, INK, 2.2)


class SlopeAlongU:
	def __init__(self, roof, u):
		self.height = roof.height_at(u)

	def height_at(self, _):
		return self.height


def lumber_hut(level, winter):
	svg = Building(2, 320)
	svg.winter = winter
	rng = seeded("lumber_hut")
	base_scene(svg, rng, 2)
	greenery(svg, rng, 2)
	plan = (0.6, 1.72, 0.66, 1.74)
	wall, rise = 56 + level * 14, 62
	footing(svg, plan, 0.45)

	def openings(front, side, width, depth):
		plank_door(svg, front, 0.34, 0.76, 56, "#8E5D3E", rng, 10)
		window(svg, side, 0.38, 0.66, 28, 52, rng, rise=8, lit=0.75)
		x, y = side(0.9, wall - 18, 0.04)
		if level >= 3:
			svg.path(f"M{x - 26} {y - 8} L{x + 20} {y + 14} L{x + 18} {y + 22} L{x - 28} {y} Z", IRON_LIGHT, INK, 1.8)
			for k in range(8):
				svg.line([(x - 24 + k * 5.6, y + 2 + k * 2.7), (x - 26 + k * 5.6, y + 8 + k * 2.7)], INK, 1.4)

	roof = block(svg, rng, plan, wall, rise, "moss", level, "v", "logs", "#A8714A", openings, 6, 9)
	if level >= 2:
		chimney(svg, SlopeAlongU(roof, 1.2), 1.2, 1.3, 0.2, wall + rise + 6, rng)
	if level >= 3:
		x, y = at(1.3, 1.4, wall + rise + 24)
		svg.line([(x, y), (x, y - 26)], INK, 10)
		svg.line([(x, y), (x, y - 26)], IRON, 6.5)
		svg.ellipse(x, y - 27, 7, 3, INK)
		flag(svg, *at((plan[0] + plan[1]) / 2, plan[2] - 0.1, wall + rise), "#6E9A55", 24, 34)
	log_pile(svg, 0.14, 0.68, 1 + level, 2 + level, 0.34, 9)
	axe_stump(svg, rng, 0.42, 0.3)
	if level >= 2:
		log_pile(svg, 1.44, 0.14, 2, 2, 0.36, 9)
		for u in (1.0, 1.28):
			a, b = at(u - 0.08, 0.24), at(u + 0.08, 0.4, 28)
			svg.line([a, b], INK, 7)
			svg.line([a, b], "#A56A43", 4)
			a, b = at(u + 0.08, 0.24), at(u - 0.08, 0.4, 28)
			svg.line([a, b], INK, 7)
			svg.line([a, b], "#A56A43", 4)
		svg.log((1.4, 0.34, 30), (0.88, 0.34, 30), 8)
	if level >= 3:
		lamp_post(svg, 1.86, 0.62, 60)
		for u in (0.14, 0.5):
			stroke(svg, wall_sw(0.66, u + 0.02), ((0.0, 4), (0.0, 58)), IRON, 4.4)
	drifts(svg, ((1.85, 1.4, 0, 14), (0.15, 0.2, 0, 13)))
	save_building(svg, "lumber_hut", level)


def crane(svg, rng, u, v, height, reach, level):
	color = IRON if level >= 3 else "#B5754A"
	x, y = at(u, v)
	shadow_dot(svg, x, y, 18)
	box3(svg, u - 0.16, u + 0.16, v - 0.16, v + 0.16, 0, 12, "#C9BFB8", INK, 1.8)
	top = (x, y - height)
	tip = (x - reach, y - height + reach * 0.34)
	tail = (x + reach * 0.34, y - height - reach * 0.12)
	svg.line([(x, y - 12), top], INK, 13)
	svg.line([(x, y - 12), top], color, 8.5)
	for h in range(30, int(height) - 10, 24):
		svg.line([(x - 4, y - h), (x + 4, y - h - 14)], tone(color, 0.3), 2.2)
	svg.line([tail, tip], INK, 11)
	svg.line([tail, tip], color, 7)
	svg.line([(x, y - height * 0.66), (tip[0] * 0.55 + x * 0.45, tip[1] * 0.55 + top[1] * 0.45)], INK, 7)
	svg.line([(x, y - height * 0.66), (tip[0] * 0.55 + x * 0.45, tip[1] * 0.55 + top[1] * 0.45)], color, 4)
	svg.line([(top[0], top[1] - 20), tip], INK, 1.8)
	svg.line([(top[0], top[1] - 20), tail], INK, 1.8)
	svg.line([top, (top[0], top[1] - 20)], INK, 6)
	svg.circle(tip[0], tip[1] + 4, 7, IRON_LIGHT, INK, 2.0)
	hook = (tip[0], tip[1] + reach * 0.62)
	svg.line([(tip[0], tip[1] + 10), hook], "#E9D5B5", 2.4)
	svg.poly([(hook[0], hook[1] - 6), (hook[0] - 20, hook[1] + 14), (hook[0] + 20, hook[1] + 14)], "none", INK, 2.0)
	for dy, shade in ((14, 0.05), (22, -0.12)):
		svg.path(f"M{hook[0] - 26} {hook[1] + dy} h52 v8 h-52 Z", tone("#D9AA70", shade), INK, 1.8)
	box_x, box_y = tail
	svg.path(f"M{box_x - 9} {box_y - 2} h20 v18 h-20 Z", "#8D8490", INK, 2.0)
	if svg.winter:
		snow_blob(svg, top[0], top[1] - 21, 10, 4)


def workbench(svg, rng, u, v, level):
	for du, dv in ((0.04, 0.04), (0.56, 0.04), (0.04, 0.26), (0.56, 0.26)):
		post(svg, u + du, v + dv, 24, "#8E5D3E", 0.03)
	box3(svg, u, u + 0.6, v, v + 0.3, 24, 31, "#C9925F", INK, 1.8)
	x, y = at(u + 0.3, v + 0.14, 31)
	svg.line([(x - 18, y - 2), (x + 4, y - 9)], INK, 6)
	svg.line([(x - 18, y - 2), (x + 4, y - 9)], "#A56A43", 3)
	svg.path(f"M{x + 1} {y - 17} L{x + 13} {y - 11} L{x + 9} {y - 3} L{x - 3} {y - 9} Z", IRON_LIGHT if level >= 3 else "#B9AFA8", INK, 1.8)


def anvil(svg, u, v):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 18)
	svg.cylinder(u, v, 0, 12, 14, "#8E5D3E", "#EBC08C", INK)
	svg.path(f"M{x - 20} {y - 32} L{x + 14} {y - 32} L{x + 10} {y - 24} L{x + 4} {y - 22} L{x + 7} {y - 14} L{x - 9} {y - 14} L{x - 6} {y - 22} Q{x - 16} {y - 24} {x - 20} {y - 32} Z", IRON, INK, 2.0)
	svg.line([(x - 15, y - 30), (x + 10, y - 30)], IRON_LIGHT, 2.0)


def builder_workshop(level, winter):
	svg = Building(3, 410)
	svg.winter = winter
	rng = seeded("builder_workshop")
	base_scene(svg, rng, 3)
	greenery(svg, rng, 3)
	plan = (0.45, 1.85, 1.45, 2.75)
	wall, rise = 62 + level * 16, 62
	crane(svg, rng, 2.55, 2.1, 132 + level * 26, 60 + level * 6, level)
	footing(svg, plan)

	def openings(front, side, width, depth):
		quad(svg, front, 0.2, 0.86, 0, 62, FRAME, INK, 2.2)
		quad(svg, front, 0.27, 0.79, 0, 56, "#4A2A22", INK, 1.8)
		for t, h in ((0.36, 30), (0.5, 40), (0.66, 30)):
			x, y = front(t, h, 0.02)
			svg.line([(x, y - 12), (x, y + 12)], "#C9925F", 3.6)
			svg.circle(x, y - 13, 5, IRON_LIGHT, INK, 1.4)
		window(svg, front, 1.0, 1.2, 28, 54, rng, rise=8)
		window(svg, side, 0.5, 0.8, 30, 58, rng, rise=8, lit=0.7)
		if level >= 2:
			window(svg, side, 0.5, 0.8, 70, 92, rng, rise=8, lit=0.7)

	block(svg, rng, plan, wall, rise, "ochre", level, "u", "boards" if level == 1 else "plaster", "#B5825A" if level == 1 else "#EAD3A8", openings, 6, 10)
	plank_stack(svg, rng, 1.95, 2.8, 0.3, 1 + level, 0.11, 4)
	workbench(svg, rng, 0.5, 0.62, level)
	if level >= 2:
		stone_stack(svg, rng, 0.14, 1.5, 3, 2)
		barrel(svg, 1.55, 0.3, 13, 28, rng)
	if level >= 3:
		anvil(svg, 0.3, 0.35)
		ingot_stack(svg, 1.35, 0.72, 2)
		lamp_post(svg, 0.14, 1.2, 66)
	else:
		x, y = at(0.3, 0.3)
		sack(svg, x, y, "#D8B98C", rng)
	drifts(svg, ((2.85, 1.3, 0, 16), (1.4, 0.12, 0, 15)))
	save_building(svg, "builder_workshop", level)


def spool(svg, x, y, color):
	shadow_dot(svg, x, y, 12)
	svg.path(f"M{x - 10} {y - 24} h20 v22 h-20 Z", color, tone(color, -0.55), 2.0)
	for dy in (-19, -13, -7):
		svg.line([(x - 9, y + dy), (x + 9, y + dy + 3)], tone(color, 0.35), 1.6)
	for dy in (-26, -2):
		svg.ellipse(x, y + dy, 13, 5, "#C9925F", INK, 1.8)


def clothesline(svg, u0, u1, v, height, colors):
	for u in (u1, u0):
		post(svg, u, v, height, "#A56A43", 0.035)
	a, b = at(u1, v, height - 4), at(u0, v, height - 4)
	sag = [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 7), b]
	svg.curve(sag, "#E9D5B5", 2.6)
	for i, color in enumerate(colors):
		t = (i + 0.5) / len(colors)
		x, y = lerp(a[0], b[0], t), lerp(a[1], b[1], t) + 7 * 4 * t * (1 - t)
		svg.path(f"M{x - 10} {y - 4} L{x + 10} {y + 5} L{x + 9} {y + 34} Q{x} {y + 27} {x - 11} {y + 25} Z", color, tone(color, -0.55), 1.8)
		svg.line([(x - 4, y + 2), (x - 5, y + 23)], tone(color, 0.35), 2.0)
		svg.circle(x - 8, y - 3, 2.2, "#C9925F", INK, 1.0)


def dye_vat(svg, rng, u, v, color):
	barrel(svg, u, v, 16, 24, rng, color)
	x, y = at(u, v, 24)
	svg.line([(x + 2, y), (x + 18, y - 26)], INK, 6)
	svg.line([(x + 2, y), (x + 18, y - 26)], "#C9925F", 3)


def textile_workshop(level, winter):
	svg = Building(3, 420)
	svg.winter = winter
	rng = seeded("textile_workshop")
	base_scene(svg, rng, 3, "#C9B89C", "#B7A488")
	greenery(svg, rng, 3)
	plan = (0.9, 2.5, 1.3, 2.7)
	wall, rise = 60 + level * 24, 66
	footing(svg, plan)

	def openings(front, side, width, depth):
		plank_door(svg, front, 0.2, 0.66, 62, "#8E6BA8", rng, 12)
		window(svg, front, 1.0, 1.3, 32, 62, rng, shutters="#8E6BA8", flowers=True)
		window(svg, side, 0.28, 0.55, 32, 62, rng, rise=10, lit=0.75)
		window(svg, side, 0.82, 1.09, 32, 62, rng, rise=10, lit=0.75)
		if level >= 2:
			window(svg, front, 0.3, 0.56, 84, 108, rng, flowers=True)
			window(svg, front, 0.96, 1.22, 84, 108, rng, flowers=True)
			x0, y0 = side(0.2, 92, 0.05)
			x1, y1 = side(1.2, 92, 0.05)
			svg.line([(x0, y0), (x1, y1)], INK, 5)
			for i, color in enumerate(("#F4A0B0", "#FFD983", "#6FA8C9")):
				t = 0.3 + i * 0.32
				x, y = side(t, 90, 0.06)
				svg.path(f"M{x - 10} {y - 4} L{x + 10} {y + 6} L{x + 10} {y + 36} L{x - 10} {y + 26} Z", color, tone(color, -0.55), 1.8)

	if level >= 3:
		u, v = 0.82, 2.55
		x, y = at(u, v)
		radius, height = 34, 186
		svg.path(f"M{x - radius} {y - height} L{x - radius} {y} A{radius} {radius / 2} 0 0 0 {x + radius} {y} L{x + radius} {y - height} Z", svg.gradient([(0, "#F2DFC0"), (1, "#A88A84")], 0, 0, 1, 0), INK, 2.4)
		for h in range(12, 56, 14):
			svg.path(f"M{x - radius} {y - h} Q{x} {y - h + radius * 0.72} {x + radius} {y - h}", "none", "#8D7F86", 2.0)
		for h in (90, 146):
			svg.ellipse(x - 12, y - h, 8, 12, FRAME, INK, 2.0)
			svg.ellipse(x - 12, y - h, 4.5, 8, "#FFCB66", INK, 1.4)
		svg.path(f"M{x - radius - 10} {y - height + 4} L{x} {y - height - 72} L{x + radius + 10} {y - height + 4} Q{x} {y - height + 30} {x - radius - 10} {y - height + 4} Z", svg.gradient([(0, "#A886BE"), (1, "#5C3F74")], 0, 0, 1, 0), INK, 2.6)
		for k in (0.3, 0.58, 0.82):
			half = (radius + 10) * k
			h = y - height - 72 + 76 * k
			svg.path(f"M{x - half} {h} Q{x} {h + 22 * k} {x + half} {h}", "none", "#5C3F74", 2.0)
		flag(svg, x, y - height - 70, "#F4A0B0", 24, 26)
		if winter:
			snow_blob(svg, x - 2, y - height - 50, 20, 11)
	block(svg, rng, plan, wall, rise, "plum", level, "u", "plaster", "#F3DEC0", openings, 7, 11)
	clothesline(svg, 1.0, 2.7, 0.7, 70, ("#F4A0B0", "#FFF0D0", "#6FA8C9", "#FFD983")[: 2 + level])
	dye_vat(svg, rng, 0.4, 1.3, "#C8505A")
	if level >= 2:
		dye_vat(svg, rng, 0.36, 0.78, "#4B7BA3")
	spool(svg, *at(0.55, 0.32), "#6FA8C9")
	spool(svg, *at(0.92, 0.22), "#E8A0A8")
	if level >= 2:
		spool(svg, *at(0.34, 0.14), "#FFD983")
	if level >= 3:
		lamp_post(svg, 2.82, 0.45, 68)
	drifts(svg, ((2.85, 1.6, 0, 16), (0.2, 2.0, 0, 15), (1.6, 0.14, 0, 15)))
	save_building(svg, "textile_workshop", level)


def saw_blade(svg, x, y, radius):
	points = []
	for i in range(32):
		angle = math.tau * i / 32
		reach = radius * (1.0 if i % 2 else 0.83)
		points.append((x + math.cos(angle) * reach, y + math.sin(angle) * reach))
	svg.poly(points, IRON_LIGHT, INK, 2.6)
	svg.circle(x, y, radius * 0.62, "#AEB6C0", "#8D8490", 2.0)
	svg.path(f"M{x - radius * 0.55} {y - radius * 0.15} Q{x - radius * 0.3} {y - radius * 0.6} {x + radius * 0.2} {y - radius * 0.55}", "none", "#FFFFFF", 3.4)
	svg.circle(x, y, radius * 0.2, IRON, INK, 2.0)


def sawmill(level, winter):
	svg = Building(3, 410)
	svg.winter = winter
	rng = seeded("sawmill")
	base_scene(svg, rng, 3, "#D1AE78", "#C29A64")
	greenery(svg, rng, 3)
	for _ in range(150):
		x, y = at(rng.uniform(0.3, 2.6), rng.uniform(0.3, 2.6))
		svg.ellipse(x, y, rng.uniform(1.5, 4), rng.uniform(1, 2), rng.choice(("#F0D29A", "#E3BC80", "#FFE6B5")), opacity=0.9)
	plan = (0.55, 2.55, 1.35, 2.7)
	u0, u1, v0, v1 = plan
	height, rise = 74 + level * 14, 56
	footing(svg, plan, 0.4)
	quad(svg, wall_sw(v1, u1), 0, u1 - u0, 0, height, "#7A5038", INK, 2.0)
	boards(svg, wall_sw(v1, u1), 0, u1 - u0, 0, height, 0.14, "#8E6044", rng)
	if level >= 2:
		quad(svg, wall_se(u1, v0), 0, v1 - v0, 0, height, "#6E4630", INK, 2.0)
		boards(svg, wall_se(u1, v0), 0, v1 - v0, 0, height, 0.14, "#7E533A", rng)
	if level >= 3:
		stonework(svg, wall_sw(v1 - 0.03, u1), 0, u1 - u0, 0, 36, 3, 0.2, ASHLAR, "#75636C", rng)
	for u, v in ((u1, v0), (u1, v1), (u0, v1)):
		post(svg, u, v, height, "#A56A43", 0.07)
	plank_stack(svg, rng, 0.75, 1.45, 2.1, 1 + level, 0.11, 4)
	post(svg, u0, v0, height, "#A56A43", 0.07)
	svg.beam((u1, v0, height), (u0, v0, height), 9, "#8E5D3E", INK)
	svg.beam((u0, v0, height), (u0, v1, height), 9, "#7A4A33", INK)
	roof = Gabled(svg, u0, u1, v0, v1, height, rise, 0.2, "u", 6.0, 11.0)
	palette, eave, barge, ridge = ROOFS["slate"]
	roof.rake(12)
	roof.eave_band(eave, rng)
	roof.body(palette, rng, 6, 10)
	roof.barge(barge)
	roof.ridge(ridge)
	svg.iso_poly([(u0, v0, height), (u0, (v0 + v1) / 2, height + rise), (u0, v1, height)], "#B5825A", INK, 2.2)
	for k in (0.3, 0.5, 0.7):
		svg.iso_line([(u0, lerp(v0, v1, k), height), (u0, lerp(v0, v1, k), height + rise * (1 - abs(k - 0.5) * 2) * 0.96)], "#7A4A33", 2.0)
	roof.barge(barge)
	if winter:
		roof.snow(0.5, 6)
	if level >= 3:
		x, y = at(2.3, 2.1, height + rise + 6)
		svg.path(f"M{x - 13} {y} L{x - 11} {y - 62} L{x + 11} {y - 62} L{x + 13} {y} Z", svg.gradient([(0, "#8A8292"), (1, "#453C4C")], 0, 0, 1, 0), INK, 2.4)
		for dy in (-14, -48):
			svg.line([(x - 13, y + dy), (x + 13, y + dy)], IRON_LIGHT, 3.0)
		svg.ellipse(x, y - 63, 14, 5, IRON, INK, 2.0)
		for dx, dy, r in ((4, -76, 9), (14, -92, 12)):
			svg.circle(x + dx, y + dy, r, "#F4F8FF", "#C9DAF0", 2.0)
	box3(svg, 0.95, 2.25, 0.55, 1.0, 0, 26, "#A56A43", INK, 2.0)
	box3(svg, 0.9, 2.3, 0.52, 1.03, 26, 33, "#C9925F", INK, 2.0)
	bx, by = at(1.55, 0.72, 44)
	saw_blade(svg, bx, by, 30 + level * 3)
	svg.log((2.55, 0.86, 47), (1.82, 0.86, 47), 15)
	log_pile(svg, 2.3, 0.16, 1 + min(level, 2), 2 + min(level, 2), 0.4, 11)
	plank_stack(svg, rng, 0.14, 0.82, 0.3, 1 + level, 0.11, 4)
	if level >= 2:
		plank_stack(svg, rng, 0.14, 0.7, 1.02, level, 0.11, 3)
	if level >= 3:
		x, y = at(0.3, 2.35, 34)
		saw_blade(svg, x, y, 26)
		lamp_post(svg, 1.5, 0.14, 66)
	drifts(svg, ((2.8, 1.6, 0, 16), (1.2, 0.12, 0, 15), (1.2, 0.75, 33, 9)))
	save_building(svg, "sawmill", level)


def rack_roof(svg, rng, plan, height, roof_name, level):
	u0, u1, v0, v1 = plan
	palette, eave, barge, ridge = ROOFS[roof_name]
	for u, v in ((u1, v1), (u0, v1), (u1, v0), (u0, v0)):
		post(svg, u, v, height, IRON if level >= 3 else "#A56A43", 0.05)
	roof = Gabled(svg, u0, u1, v0, v1, height, 36, 0.14, "u", 4.0, 9.0)
	roof.rake(9)
	roof.eave_band(eave, rng)
	roof.body(palette, rng, 4, 11)
	roof.barge(barge)
	roof.ridge(ridge, 10)
	if svg.winter:
		roof.snow(0.45, 7)


def stockyard(level, winter):
	svg = Building(3, 340)
	svg.winter = winter
	rng = seeded("stockyard")
	base_scene(svg, rng, 3, "#BFA885", "#AC9370")
	greenery(svg, rng, 3)
	height = 22 + level * 3
	fence_run(svg, (2.9, 0.1), (2.9, 2.9), rng, height)
	fence_run(svg, (2.9, 2.9), (0.1, 2.9), rng, height)
	if level >= 2:
		rack_roof(svg, rng, (0.5, 2.55, 2.05, 2.65), 58 + level * 14, "sand", level)
		log_pile(svg, 1.7, 2.15, level, 2 + level // 2, 0.55, 10)
		plank_stack(svg, rng, 0.7, 1.5, 2.14, level + 2, 0.11, 3)
	else:
		log_pile(svg, 1.9, 2.3, 2, 3, 0.55, 10)
	stone_stack(svg, rng, 1.95, 0.95, 2 + level // 2, 1 + level)
	plank_stack(svg, rng, 0.4, 1.35, 1.25, 1 + level * 2, 0.12, 4)
	if level >= 2:
		ingot_stack(svg, 1.45, 0.5, level, 2 + level // 2)
	else:
		crate(svg, 1.5, 0.6, 0.3, 20)
	if level >= 2:
		stone_stack(svg, rng, 2.3, 0.2, 2, level)
	if level >= 3:
		x, y = at(0.35, 1.95)
		svg.line([(x, y), (x, y - 112)], INK, 10)
		svg.line([(x, y), (x, y - 112)], IRON, 6)
		svg.line([(x - 6, y - 108), (x + 46, y - 86)], INK, 8)
		svg.line([(x - 6, y - 108), (x + 46, y - 86)], IRON, 4.4)
		svg.line([(x + 44, y - 85), (x + 44, y - 56)], "#E9D5B5", 2.2)
		crate(svg, 0.16, 1.55, 0.22, 16, 40)
		flag(svg, x, y - 112, "#D99A3E", 26, 28)
		lamp_post(svg, 2.75, 0.12, 62)
	fence_run(svg, (0.1, 2.9), (0.1, 1.2), rng, height)
	fence_run(svg, (1.2, 0.1), (0.1, 0.1), rng, height)
	sx, sy = at(0.55, 0.45)
	post(svg, 0.55, 0.45, 38, "#8E5D3E", 0.04)
	svg.path(f"M{sx - 24} {sy - 62} h48 v27 h-48 Z", "#D9A877", INK, 2.4)
	for i, color in enumerate(("#B5754A", "#B9AFA8", "#8E93A6")[: level]):
		svg.path(f"M{sx - 18 + i * 13} {sy - 55} h10 v12 h-10 Z", color, INK, 1.6)
	if winter:
		snow_blob(svg, sx, sy - 63, 25, 6)
	drifts(svg, ((2.8, 1.5, 0, 14), (1.6, 0.14, 0, 16), (0.2, 0.9, 0, 13)))
	save_building(svg, "stockyard", level)


def build_workshops():
	for winter in (False, True):
		for level in (1, 2, 3):
			for build in (campfire, warehouse, lumber_hut, builder_workshop, textile_workshop, sawmill, stockyard):
				build(level, winter)
