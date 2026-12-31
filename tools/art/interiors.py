import json

from svg import ASSETS
from iso import Building, at, SHADOW
from materials import (
	tone, seeded, wall_sw, wall_se, floor, quad, stroke, boards, plaster, beam, box3, ground_patch,
	cast_shadow, contact_shadow, shadow_dot, snow_blob, speckles, lerp,
)
from homestead import (
	INK, IRON, TIMBER, FRAME, MEADOW, ASHLAR, plank_door, window, chimney, barrel, sack, flowerpot, fence_run,
	scarecrow, ground_decor, drifts, stubble, wheat_clump, cabbage, flax_clump, arch_points,
)
from kit import block, walls, stone_base, crate, lantern, post, plank_stack, stone_stack, ROOFS

LAYER_SCALE = 1.5
DOOR_HEIGHT = 98
HEIGHTS = {3: 420, 4: 470, 6: 580}
WALL = 116
FLOOR_WOOD = "#C6935F"
BLANKETS = ("#C8505A", "#4F93A0", "#8E6BA8", "#D99A3E")

FEET = {"u": (1, 0), "v": (0, 1)}

records = {}


def canvas(size, winter):
	svg = Building(size, HEIGHTS[size], LAYER_SCALE)
	svg.winter = winter
	return svg


def save(svg, relative):
	svg.save(f"{relative}{'_winter' if svg.winter else ''}.svg")


def grid(size, u, v):
	return [round(size - u, 3), round(size - v, 3)]


def record(building, level, size, plan, door, work=(), rest=()):
	u0, u1, v0, v1 = plan
	records.setdefault(building, {})[str(level)] = {
		"footprint": [size, size],
		"front_rect": grid(size, u1, v1) + [round(u1 - u0, 3), round(v1 - v0, 3)],
		"door_point": grid(size, *door),
		"work_points": [grid(size, *point) for point in work],
		"rest_points": [{"point": grid(size, u, v), "height": height, "feet": list(FEET[axis])} for u, v, height, axis in rest],
	}


def plank_floor(svg, rng, plan, color=FLOOR_WOOD, step=0.23):
	u0, u1, v0, v1 = plan
	count = round((v1 - v0) / step)
	width = (v1 - v0) / count
	for i in range(count):
		a, b = v0 + i * width, v0 + (i + 1) * width
		own = tone(color, rng.uniform(-0.12, 0.1))
		svg.iso_poly([(u0, a, 0), (u1, a, 0), (u1, b, 0), (u0, b, 0)], own, tone(color, -0.35), 1.4)
		for _ in range(2):
			start = rng.uniform(u0 + 0.1, max(u0 + 0.2, u1 - 0.7))
			svg.iso_line([(start, a + width * 0.55, 0), (start + rng.uniform(0.3, 0.6), a + width * 0.55, 0)], tone(own, -0.18), 1.1, 0.8)


def inner_walls(svg, rng, plan, height, color="#EBD3A8", wainscot="#B57B4E", windows=True):
	u0, u1, v0, v1 = plan
	for surface, length, shade in ((wall_sw(v1, u1), u1 - u0, 0.0), (wall_se(u1, v0), v1 - v0, -0.14)):
		plaster(svg, surface, 0, length, 0, height, tone(color, shade + 0.1), tone(color, shade - 0.1), rng)
		boards(svg, surface, 0, length, 0, 40, 0.16, tone(wainscot, shade), rng, nails=False)
		stroke(svg, surface, ((0, 41), (length, 41)), tone(TIMBER, shade), 5.0)
		for t in (0.03, length - 0.03):
			beam(svg, surface, (t, 0), (t, height), 7.0, tone(TIMBER, shade), rng)
		beam(svg, surface, (0.0, height - 3), (length, height - 3), 8.0, tone(TIMBER, shade), rng)
		if windows:
			window(svg, surface, length * 0.56, length * 0.56 + 0.3, 56, 90, rng, rise=9, lit=0.8)
	for grow in (0.22, 0.12):
		svg.iso_poly([(u1, v0, 0), (u1, v1, 0), (u0, v1, 0), (u0, v1 - grow, 0), (u1 - grow, v1 - grow, 0), (u1 - grow, v0, 0)], SHADOW, opacity=0.1)


def rug(svg, u0, u1, v0, v1, color):
	for inset, fill in ((0.0, color), (0.08, "#FFF0CF"), (0.14, tone(color, -0.1)), (0.3, "#FFD983")):
		svg.iso_poly([(u0 + inset, v0 + inset, 0), (u1 - inset, v0 + inset, 0), (u1 - inset, v1 - inset, 0), (u0 + inset, v1 - inset, 0)], fill, tone(color, -0.5), 1.4)


def bed(svg, u0, u1, v0, v1, blanket, base=0, along="u"):
	legs = ((u0, v0), (u1, v0), (u0, v1), (u1, v1))
	if base == 0:
		svg.iso_poly([(u0 - 0.04, v0 - 0.04, 0), (u1 + 0.04, v0 - 0.04, 0), (u1 + 0.04, v1 + 0.04, 0), (u0 - 0.04, v1 + 0.04, 0)], SHADOW, opacity=0.22)
	box3(svg, u0, u1, v0, v1, base + 6, base + 17, "#8E5D3E", INK, 2.0)
	box3(svg, u0 + 0.03, u1 - 0.03, v0 + 0.03, v1 - 0.03, base + 17, base + 24, "#FFF3DC", "#8E6F5A", 1.6)
	if along == "u":
		box3(svg, u1 - 0.3, u1 - 0.07, v0 + 0.08, v1 - 0.08, base + 24, base + 31, "#FFFFFF", "#8E6F5A", 1.5)
		box3(svg, u0 + 0.02, u0 + (u1 - u0) * 0.58, v0 + 0.01, v1 - 0.01, base + 18, base + 27, blanket, tone(blanket, -0.55), 1.8)
		box3(svg, u1 - 0.05, u1 + 0.02, v0 - 0.02, v1 + 0.02, base, base + 34, "#A56A43", INK, 1.8)
	else:
		box3(svg, u0 + 0.08, u1 - 0.08, v1 - 0.3, v1 - 0.07, base + 24, base + 31, "#FFFFFF", "#8E6F5A", 1.5)
		box3(svg, u0 + 0.01, u1 - 0.01, v0 + 0.02, v0 + (v1 - v0) * 0.58, base + 18, base + 27, blanket, tone(blanket, -0.55), 1.8)
		box3(svg, u0 - 0.02, u1 + 0.02, v1 - 0.05, v1 + 0.02, base, base + 34, "#A56A43", INK, 1.8)
	for u, v in legs:
		box3(svg, u - 0.03, u + 0.03, v - 0.03, v + 0.03, base, base + 10, "#6E4430", INK, 1.4)


def table(svg, u0, u1, v0, v1, height=34):
	svg.iso_poly([(u0, v0, 0), (u1, v0, 0), (u1, v1, 0), (u0, v1, 0)], SHADOW, opacity=0.2)
	for u, v in ((u1 - 0.07, v1 - 0.07), (u0 + 0.07, v1 - 0.07), (u1 - 0.07, v0 + 0.07), (u0 + 0.07, v0 + 0.07)):
		box3(svg, u - 0.035, u + 0.035, v - 0.035, v + 0.035, 0, height - 6, "#8E5D3E", INK, 1.5)
	box3(svg, u0, u1, v0, v1, height - 6, height, "#C9925F", INK, 2.0)


def stool(svg, u, v):
	shadow_dot(svg, *at(u, v), 13)
	box3(svg, u - 0.1, u + 0.1, v - 0.1, v + 0.1, 12, 18, "#A56A43", INK, 1.6)
	for du, dv in ((-0.07, -0.07), (0.07, -0.07), (-0.07, 0.07), (0.07, 0.07)):
		box3(svg, u + du - 0.02, u + du + 0.02, v + dv - 0.02, v + dv + 0.02, 0, 12, "#6E4430", INK, 1.2)


def fireplace(svg, rng, u, v0, v1):
	box3(svg, u - 0.26, u, v0, v1, 0, 54, "#C9BCB0", INK, 2.0)
	front = wall_se(u - 0.26, v0)
	quad(svg, front, 0.1, v1 - v0 - 0.1, 4, 40, "#3A2233", INK, 1.8)
	x, y = front((v1 - v0) / 2, 8, 0.02)
	svg.glow(x, y - 10, 34, 30, "#FFB347", 0.7)
	svg.path(f"M{x} {y - 26} Q{x + 14} {y - 8} {x + 6} {y} Q{x} {y + 4} {x - 8} {y} Q{x - 13} {y - 9} {x} {y - 26} Z", "#F2703D", "#A8402A", 1.8)
	svg.path(f"M{x} {y - 14} Q{x + 7} {y - 4} {x} {y} Q{x - 6} {y - 4} {x} {y - 14} Z", "#FFE9A8")
	box3(svg, u - 0.31, u, v0 - 0.04, v1 + 0.04, 54, 62, "#8E5D3E", INK, 1.8)
	box3(svg, u - 0.16, u, v0 + 0.14, v1 - 0.14, 62, WALL, "#AFA2A0", INK, 1.8)
	for k, color in enumerate(("#6FA8C9", "#E8A0A8")):
		x, y = at(u - 0.2, v0 + 0.1 + k * 0.28, 62)
		svg.path(f"M{x - 5} {y - 13} h10 v13 h-10 Z", color, INK, 1.4)


def chest(svg, u, v):
	box3(svg, u, u + 0.24, v, v + 0.44, 0, 22, "#A56A43", INK, 1.8)
	box3(svg, u - 0.01, u + 0.25, v - 0.01, v + 0.45, 22, 29, "#C9925F", INK, 1.8)
	x, y = at(u, v + 0.22, 18)
	svg.circle(x, y, 3.2, "#FFD15C", INK, 1.2)


HOUSE_PLAN = (0.35, 2.65, 0.35, 2.65)


def house_floor(svg, rng):
	ground_patch(svg, (1.5, 1.5), 1.46, MEADOW, rng)
	u0, u1, v0, v1 = HOUSE_PLAN
	contact_shadow(svg, u0, u1, v0, v1)
	stone_base(svg, rng, u0, u1, v0, v1, 0, 7, 1)
	plank_floor(svg, rng, HOUSE_PLAN)


def house_back(winter=False):
	svg = canvas(3, winter)
	rng = seeded("house_back")
	cast_shadow(svg, *HOUSE_PLAN, 0.3)
	house_floor(svg, rng)
	inner_walls(svg, rng, HOUSE_PLAN, WALL)
	rug(svg, 0.6, 1.75, 0.65, 1.75, "#C8505A")
	fireplace(svg, rng, 2.65, 1.5, 2.02)
	bed(svg, 1.52, 2.52, 2.12, 2.58, BLANKETS[0])
	bed(svg, 0.42, 1.42, 2.12, 2.58, BLANKETS[1])
	bed(svg, 2.1, 2.57, 0.42, 1.42, BLANKETS[2], 0, "v")
	for u, v in ((2.1, 0.42), (2.57, 0.42), (2.1, 1.42), (2.57, 1.42)):
		box3(svg, u - 0.03, u + 0.03, v - 0.03, v + 0.03, 0, 92, "#8E5D3E", INK, 1.6)
	bed(svg, 2.1, 2.57, 0.42, 1.42, BLANKETS[3], 58, "v")
	chest(svg, 1.7, 0.45)
	table(svg, 0.9, 1.45, 0.95, 1.5)
	x, y = at(1.18, 1.22, 34)
	svg.ellipse(x, y - 2, 11, 6, "#E8A45A", INK, 1.6)
	lantern(svg, x + 18, y - 12)
	stool(svg, 0.62, 1.2)
	stool(svg, 1.2, 0.66)
	flowerpot(svg, *at(0.55, 1.9), "#F28A6A", rng)
	save(svg, "buildings/house/level_1_back")


def house_openings(rng):
	def openings(front, side, width, depth):
		plank_door(svg_of[0], front, 0.34, 0.98, DOOR_HEIGHT, "#B5754A", rng, 16)
		window(svg_of[0], front, 1.42, 1.82, 44, 84, rng, shutters="#6B9C78", flowers=True)
		window(svg_of[0], side, 0.45, 0.85, 44, 84, rng, shutters="#557F63", rise=12, lit=0.75)
		window(svg_of[0], side, 1.45, 1.85, 44, 84, rng, shutters="#557F63", rise=12, lit=0.75)
	return openings


svg_of = [None]


def house_front(winter=False):
	svg = canvas(3, winter)
	svg_of[0] = svg
	rng = seeded("house_front")
	roof = block(svg, rng, HOUSE_PLAN, WALL, 92, "terracotta", 1, "u", "plaster", "#F6E2B8", house_openings(rng), 8, 14, 0.14, 0, 0.5)
	chimney(svg, roof, 1.9, 0.92, 0.28, WALL + 112, rng)
	if winter:
		snow_blob(svg, *at(2.04, 1.06, WALL + 131), 18, 8)
	ground_decor(svg, rng, ((2.86, 0.5), (0.14, 1.9), (0.9, 0.14)), ((0.22, 0.7, "#FFF0D0"), (2.5, 0.16, "#F4A0B0")))
	barrel(svg, 0.2, 2.35, 13, 29, rng, "#6FA8C9")
	flowerpot(svg, *at(0.7, 0.2), "#F28A6A", rng)
	save(svg, "buildings/house/level_1_front")


def house_walls(winter=False):
	svg = canvas(3, winter)
	rng = seeded("house_walls")
	u0, u1, v0, v1 = HOUSE_PLAN
	walls(svg, rng, u0, u1, v0, v1, 58, 1, "boards", "#C89A66")
	front = wall_sw(v0, u1)
	quad(svg, front, 0.34, 0.98, 0, 58, "#4A2A22", INK, 2.0)
	for t in (0.32, 1.0):
		beam(svg, front, (t, 0), (t, DOOR_HEIGHT + 8), 9.0, TIMBER, rng)
	beam(svg, front, (0.28, DOOR_HEIGHT + 4), (1.04, DOOR_HEIGHT + 4), 9.0, TIMBER, rng)
	for u, v in ((u1, v0), (u0, v0), (u0, v1)):
		post(svg, u, v, WALL, "#B5754A", 0.05)
	plank_stack(svg, rng, 0.55, 1.35, 0.04, 2, 0.08, 3)
	save(svg, "buildings/house/level_1_walls")


FARM_PLAN = (3.85, 5.65, 3.85, 5.65)
FARM_BEDS = ((0.45, 2.7, 0.45, 2.7), (3.4, 5.55, 0.45, 2.7), (0.45, 2.7, 3.4, 5.55))
FARM_PHASES = ("", "_spring", "_summer")


def sprout(svg, x, y, rng):
	svg.ellipse(x + 2, y + 1, 7, 3, SHADOW, opacity=0.25)
	for lean in (-6, 0, 6):
		svg.path(f"M{x} {y} Q{x + lean * 0.3} {y - 8} {x + lean} {y - rng.uniform(8, 13)}", "none", "#3F7A55", 3.6)
		svg.path(f"M{x} {y} Q{x + lean * 0.3} {y - 8} {x + lean} {y - rng.uniform(8, 12)}", "none", "#8CC56B", 2.0)


def green_wheat(svg, x, y, rng):
	svg.ellipse(x + 3, y + 1, 11, 4, SHADOW, opacity=0.25)
	for i in range(7):
		lean = (i - 3) * 3.0 + rng.uniform(-1.5, 1.5)
		tall = rng.uniform(19, 27) - abs(i - 3) * 1.4
		svg.path(f"M{x + (i - 3) * 1.4} {y} Q{x + lean * 0.4} {y - tall * 0.6} {x + lean} {y - tall}", "none", "#4E8A4A", 3.4)
		svg.path(f"M{x + (i - 3) * 1.4} {y} Q{x + lean * 0.4} {y - tall * 0.6} {x + lean} {y - tall}", "none", rng.choice(("#8CC56B", "#A8D47A")), 2.0)


def farm_crops(svg, rng, phase):
	for index, (u0, u1, v0, v1) in enumerate(FARM_BEDS):
		box3(svg, u0, u1, v0, v1, 0, 8, "#8E5D3E", "#4E2F25", 2.0)
		speckles(svg, floor(8), u0 + 0.04, u1 - 0.04, v0 + 0.04, v1 - 0.04, 140, ("#6E4430", "#B5825A", "#5A3626"), rng, (0.9, 2.2), 0.9)
		rows = 4
		spots = []
		for row in range(rows):
			v = v0 + (v1 - v0) * (row + 0.5) / rows
			svg.iso_line([(u1 - 0.08, v - 0.14, 8), (u0 + 0.08, v - 0.14, 8)], "#5F3A29", 5.0, 0.9)
			for k in range(7):
				spots.append((u0 + (u1 - u0) * (k + 0.5) / 7, v))
		if svg.winter:
			plant = stubble
		elif phase == "_spring":
			plant = sprout
		elif phase == "_summer":
			plant = (green_wheat, cabbage, flax_clump)[index]
		else:
			plant = (wheat_clump, cabbage, wheat_clump)[index]
		for u, v in sorted(spots, key=lambda spot: -(spot[0] + spot[1])):
			plant(svg, *at(u, v, 8), rng)


def farm_back(winter=False, phase=""):
	svg = canvas(6, winter)
	rng = seeded("farm_back")
	ground_patch(svg, (3.0, 3.0), 2.96, MEADOW, rng, "#C7A072", 44)
	fence_run(svg, (5.85, 0.2), (5.85, 5.85), rng, 30)
	fence_run(svg, (5.85, 5.85), (0.2, 5.85), rng, 30)
	u0, u1, v0, v1 = FARM_PLAN
	cast_shadow(svg, *FARM_PLAN, 0.4)
	contact_shadow(svg, *FARM_PLAN)
	plank_floor(svg, rng, FARM_PLAN, "#B58556")
	inner_walls(svg, rng, FARM_PLAN, WALL, "#C4604A", "#8E3F35", False)
	for u, v in ((5.2, 4.1), (5.2, 4.55), (4.9, 5.2)):
		sack(svg, *at(u, v), "#E9D5B5", rng)
	barrel(svg, 4.3, 5.3, 14, 32, rng)
	crate(svg, 5.2, 5.1, 0.34, 26)
	farm_crops(svg, rng, phase)
	scarecrow(svg, *at(3.05, 0.45), rng)
	fence_run(svg, (0.2, 5.85), (0.2, 0.2), rng, 30)
	fence_run(svg, (0.2, 0.2), (2.5, 0.2), rng, 30)
	fence_run(svg, (3.6, 0.2), (5.85, 0.2), rng, 30)
	ground_decor(svg, rng, ((5.7, 3.1), (0.45, 3.05), (3.05, 5.65), (3.05, 3.05)), ((0.4, 0.4, "#FFF0D0"), (5.5, 0.35, "#F4A0B0")))
	drifts(svg, ((5.85, 3.0, 30, 9), (3.0, 5.85, 30, 9), (0.2, 3.0, 30, 9), (3.05, 3.05, 0, 20)))
	save(svg, f"buildings/farm/level_1_back{phase}")


def barn_openings(svg, rng):
	def openings(front, side, width, depth):
		quad(svg, front, 0.34, 1.34, 0, DOOR_HEIGHT + 6, FRAME, INK, 2.2)
		quad(svg, front, 0.41, 1.27, 0, DOOR_HEIGHT, "#4A2A22", INK, 1.8)
		for a, b in ((0.42, 0.83), (0.85, 1.26)):
			boards(svg, front, a, b, 1, DOOR_HEIGHT - 2, 0.11, "#A9704C", rng, out=0.025, nails=False)
			quad(svg, front, a, b, 1, DOOR_HEIGHT - 2, "none", FRAME, 3.6, out=0.025)
			stroke(svg, front, ((a, 3), (b, DOOR_HEIGHT - 4)), FRAME, 3.6, out=0.025)
			stroke(svg, front, ((a, DOOR_HEIGHT - 4), (b, 3)), FRAME, 3.6, out=0.025)
		window(svg, side, 0.7, 1.08, 46, 82, rng, rise=10, lit=0.7)
	return openings


def farm_front(winter=False):
	svg = canvas(6, winter)
	rng = seeded("farm_front")
	block(svg, rng, FARM_PLAN, WALL, 80, "cocoa", 1, "v", "boards", "#BF5B47", barn_openings(svg, rng), 7, 11, 0.16, 0, 0.55, ("#E9B84E", "#F4CA62", "#DDA843"))
	save(svg, "buildings/farm/level_1_front")


def farm_walls(winter=False):
	svg = canvas(6, winter)
	rng = seeded("farm_walls")
	u0, u1, v0, v1 = FARM_PLAN
	walls(svg, rng, u0, u1, v0, v1, 58, 1, "boards", "#C4604A")
	front = wall_sw(v0, u1)
	quad(svg, front, 0.34, 1.34, 0, 58, "#4A2A22", INK, 2.0)
	for u, v in ((u1, v0), (u0, v0), (u0, v1)):
		post(svg, u, v, WALL, "#B5754A", 0.06)
	plank_stack(svg, rng, 4.0, 5.0, 3.3, 3, 0.1, 3)
	save(svg, "buildings/farm/level_1_walls")


TEXTILE_YARD = (0.3, 3.7, 0.3, 3.7)
TEXTILE_ROOF = (0.3, 3.7, 2.15, 3.7)


def loom(svg, u, v, color):
	box3(svg, u, u + 0.6, v, v + 0.36, 0, 8, "#8E5D3E", INK, 1.6)
	for du in (0.56, 0.02):
		box3(svg, u + du, u + du + 0.05, v + 0.14, v + 0.2, 0, 74, "#A56A43", INK, 1.6)
	box3(svg, u, u + 0.63, v + 0.14, v + 0.2, 70, 78, "#C9925F", INK, 1.6)
	front = wall_sw(v + 0.16, u + 0.58)
	for i in range(11):
		stroke(svg, front, ((0.04 + i * 0.05, 30), (0.04 + i * 0.05, 70)), "#FFF0CF", 1.6)
	quad(svg, front, 0.03, 0.55, 22, 42, color, tone(color, -0.55), 1.8)
	for h in (28, 34):
		stroke(svg, front, ((0.04, h), (0.54, h)), tone(color, 0.4), 2.0)
	box3(svg, u, u + 0.63, v + 0.1, v + 0.24, 16, 22, "#A56A43", INK, 1.5)


def spinning_wheel(svg, u, v):
	shadow_dot(svg, *at(u, v), 24)
	x, y = at(u, v, 30)
	for dx in (-12, 14):
		svg.line([(x + dx * 0.4, y), (x + dx, y + 30)], INK, 6)
		svg.line([(x + dx * 0.4, y), (x + dx, y + 30)], "#A56A43", 3)
	svg.circle(x, y, 21, "none", INK, 7.0)
	svg.circle(x, y, 21, "none", "#C9925F", 3.8)
	for dx, dy in ((0, 21), (18, 10), (18, -10)):
		svg.line([(x - dx, y - dy), (x + dx, y + dy)], "#8E5D3E", 2.4)
	svg.circle(x, y, 4, IRON, INK, 1.4)
	svg.line([(x + 14, y - 16), (x + 32, y - 4)], "#FFF0CF", 1.6)
	svg.ellipse(x + 33, y - 2, 7, 9, "#F4A0B0", "#8A3A4E", 1.6)


def cloth_shelf(svg, rng, surface, t0, t1):
	for h in (50, 80):
		stroke(svg, surface, ((t0, h), (t1, h)), TIMBER, 6.0, out=0.08)
		t = t0 + 0.06
		while t < t1 - 0.14:
			color = rng.choice(("#F4A0B0", "#6FA8C9", "#FFD983", "#8CC56B", "#A886BE", "#FFF0CF"))
			quad(svg, surface, t, t + 0.13, h + 3, h + 17, color, tone(color, -0.55), 1.4, out=0.08)
			t += 0.17


def textile_floor(svg, rng):
	ground_patch(svg, (2.0, 2.0), 1.96, "#C9B89C", rng, "#B7A488", 36)
	contact_shadow(svg, *TEXTILE_YARD)
	stone_base(svg, rng, *TEXTILE_YARD, 0, 6, 1)
	plank_floor(svg, rng, TEXTILE_YARD)


def textile_back(winter=False):
	svg = canvas(4, winter)
	rng = seeded("textile_back")
	textile_floor(svg, rng)
	inner_walls(svg, rng, TEXTILE_ROOF, WALL, "#F0DDBE", "#8E6BA8", False)
	cloth_shelf(svg, rng, wall_sw(3.7, 3.7), 0.2, 1.5)
	cloth_shelf(svg, rng, wall_sw(3.7, 3.7), 1.9, 3.2)
	loom(svg, 2.55, 3.1, "#C8505A")
	loom(svg, 1.0, 3.1, "#4F93A0")
	rug(svg, 0.55, 1.8, 0.55, 1.75, "#8E6BA8")
	spinning_wheel(svg, 1.15, 1.5)
	table(svg, 2.3, 3.3, 1.2, 1.8, 36)
	x, y = at(2.8, 1.5, 36)
	svg.path(f"M{x - 30} {y - 4} L{x - 2} {y - 18} L{x + 30} {y - 2} L{x + 2} {y + 12} Z", "#6FA8C9", "#2A3F5E", 1.8)
	svg.line([(x - 8, y - 5), (x + 16, y + 3)], IRON, 3.0)
	for u, v, color in ((0.55, 2.6, "#C8505A"), (0.55, 2.05, "#4B7BA3")):
		barrel(svg, u, v, 17, 28, rng, color)
	for u, v, color in ((3.35, 0.6, "#F4A0B0"), (3.4, 0.95, "#FFD983")):
		x, y = at(u, v)
		shadow_dot(svg, x, y, 14)
		svg.ellipse(x, y - 8, 14, 10, color, tone(color, -0.55), 2.0)
		svg.curve([(x - 12, y - 8), (x, y - 14), (x + 12, y - 6)], tone(color, -0.25), 1.6)
	drifts(svg, ((0.3, 0.3, 6, 15), (3.6, 0.35, 6, 13), (0.3, 1.6, 6, 12)))
	save(svg, "buildings/textile_workshop/level_1_back")


def textile_structure(svg, rng, height):
	u0, u1, v0, v1 = TEXTILE_ROOF
	for u in (u1, (u0 + u1) / 2, u0):
		post(svg, u, v0, height, "#A56A43", 0.06)
	beam(svg, wall_sw(v0, u1), (0.0, height - 4), (u1 - u0, height - 4), 10.0, TIMBER, rng)
	side = wall_se(u0, v0)
	walls_length = v1 - v0
	quad(svg, side, 0, walls_length, 0, 44, "#E9D0A0", INK, 2.0)
	boards(svg, side, 0, walls_length, 0, 44, 0.15, "#B57B4E", rng)
	for t in (0.04, walls_length - 0.04):
		beam(svg, side, (t, 0), (t, height), 8.0, TIMBER, rng)
	beam(svg, side, (0, 46), (walls_length, 46), 7.0, TIMBER, rng)
	beam(svg, side, (0, height - 4), (walls_length, height - 4), 9.0, TIMBER, rng)


def textile_front(winter=False):
	from homestead import Gabled
	svg = canvas(4, winter)
	rng = seeded("textile_front")
	u0, u1, v0, v1 = TEXTILE_ROOF
	height, rise = 122, 76
	textile_structure(svg, rng, height)
	palette, eave, barge, ridge = ROOFS["plum"]
	roof = Gabled(svg, u0, u1, v0, v1, height, rise, 0.14, "u", 6.0, 11.0)
	peak = [at(u0, v0, height), at(u0, (v0 + v1) / 2, height + rise), at(u0, v1, height)]
	svg.poly(peak, "#F0DDBE", INK, 2.0)
	for k in (0.3, 0.5, 0.7):
		svg.iso_line([(u0, lerp(v0, v1, k), height), (u0, lerp(v0, v1, k), height + rise * (1 - abs(k - 0.5) * 2))], TIMBER, 4.0)
	roof.rake(12)
	roof.eave_band(eave, rng)
	roof.body(palette, rng, 6, 18)
	roof.barge(barge)
	roof.ridge(ridge, 14)
	if winter:
		roof.snow(0.5, 9)
	for i in range(12):
		t = i * (u1 - u0) / 12
		front = wall_sw(v0 - 0.16, u1)
		a, b = front(t, height - 12), front(t + (u1 - u0) / 12, height - 12)
		color = "#F4A0B0" if i % 2 else "#FFF0CF"
		svg.path(f"M{a[0]} {a[1]} Q{(a[0] + b[0]) / 2} {(a[1] + b[1]) / 2 + 17} {b[0]} {b[1]} Z", color, tone(color, -0.55), 1.6)
	save(svg, "buildings/textile_workshop/level_1_front")


def textile_walls(winter=False):
	svg = canvas(4, winter)
	rng = seeded("textile_walls")
	textile_structure(svg, rng, WALL)
	plank_stack(svg, rng, 2.2, 3.4, 0.4, 3, 0.11, 3)
	stone_stack(svg, rng, 0.45, 0.45, 3, 2)
	save(svg, "buildings/textile_workshop/level_1_walls")


def stage_plan(size):
	return (0.35, size - 0.35, 0.35, size - 0.35)


def cleared(svg, rng, size):
	ground_patch(svg, (size / 2, size / 2), size / 2 - 0.04, "#C3A070", rng, "#D3B483", 10 * size)


def stake(svg, u, v):
	post(svg, u, v, 26, "#C9925F", 0.035)
	x, y = at(u, v, 26)
	svg.path(f"M{x} {y - 2} L{x + 14} {y - 8} L{x} {y - 14} Z", "#D9654F", "#6E2730", 1.6)


def stage_lot(size, winter):
	svg = canvas(size, winter)
	rng = seeded(f"lot{size}")
	cleared(svg, rng, size)
	u0, u1, v0, v1 = stage_plan(size)
	for a, b in (((u1, v0), (u1, v1)), ((u1, v1), (u0, v1)), ((u0, v1), (u0, v0)), ((u0, v0), (u1, v0))):
		svg.iso_line([(*a, 18), (*b, 18)], INK, 3.4)
		svg.iso_line([(*a, 18), (*b, 18)], "#FFF0CF", 1.6)
	for u, v in ((u1, v1), (u0, v1), (u1, v0), (u0, v0)):
		stake(svg, u, v)
	plank_stack(svg, rng, u0 + 0.2, u0 + 1.1, u0 + 0.15, 2, 0.1, 3)
	stone_stack(svg, rng, size - 1.2, size - 1.4, 3, 2)
	drifts(svg, ((0.6, size - 0.6, 0, 16), (size - 0.6, 0.6, 0, 16), (size / 2, size / 2, 0, 22)))
	save(svg, f"world/stage_{size}_lot")


def stage_foundation(size, winter):
	svg = canvas(size, winter)
	rng = seeded(f"foundation{size}")
	cleared(svg, rng, size)
	u0, u1, v0, v1 = stage_plan(size)
	contact_shadow(svg, u0, u1, v0, v1)
	stone_base(svg, rng, u0, u1, v0, v1, 0, 15, 1)
	svg.iso_poly([(u0, v0, 15), (u1, v0, 15), (u1, v1, 15), (u0, v1, 15)], "#B7ADAB", INK, 1.8)
	svg.iso_poly([(u0 + 0.2, v0 + 0.2, 15), (u1 - 0.2, v0 + 0.2, 15), (u1 - 0.2, v1 - 0.2, 15), (u0 + 0.2, v1 - 0.2, 15)], "#9A8468", INK, 1.6)
	count = round((v1 - v0 - 0.4) / 0.4)
	for i in range(count):
		v = v0 + 0.3 + i * 0.4
		box3(svg, u0 + 0.22 if i < count / 2 else (u0 + u1) / 2, u1 - 0.22, v, v + 0.1, 15, 21, "#C9925F", INK, 1.4)
	plank_stack(svg, rng, 0.1, 0.9, 0.04, 2, 0.08, 3)
	drifts(svg, ((u1, v1, 15, 12), (u0, v1, 15, 12), (size / 2, size / 2, 15, 20)))
	save(svg, f"world/stage_{size}_foundation")


def frame_posts(svg, size, sides, height):
	u0, u1, v0, v1 = stage_plan(size)
	spans = max(2, round((u1 - u0) / 1.2))
	for axis, fixed in sides:
		points = [u0 + (u1 - u0) * i / spans for i in range(spans + 1)]
		place = (lambda t: (t, fixed)) if axis == "u" else (lambda t: (fixed, t))
		for t in reversed(points):
			post(svg, *place(t), height, "#C9925F", 0.055)
		svg.beam((*place(u1), height), (*place(u0), height), 9, "#B5754A", INK)
		for i in range(spans):
			svg.iso_line([(*place(points[i]), 14), (*place(points[i + 1]), height - 10)], INK, 6.0)
			svg.iso_line([(*place(points[i]), 14), (*place(points[i + 1]), height - 10)], "#A56A43", 3.4)


def stage_frame(size, winter):
	u0, u1, v0, v1 = stage_plan(size)
	back = canvas(size, winter)
	rng = seeded(f"frame{size}")
	cleared(back, rng, size)
	stone_base(back, rng, u0, u1, v0, v1, 0, 10, 1)
	plank_floor(back, rng, (u0, u1, v0, v1), "#B99066", 0.4)
	frame_posts(back, size, (("u", v1), ("v", u1)), WALL)
	drifts(back, ((u1, v1, WALL, 10), (u0, v1, WALL, 10), (size / 2, size / 2, 0, 20)))
	save(back, f"world/stage_{size}_frame_back")
	front = canvas(size, winter)
	frame_posts(front, size, (("u", v0), ("v", u0)), WALL)
	drifts(front, ((u1, v0, WALL, 10), (u0, v0, WALL, 10)))
	save(front, f"world/stage_{size}_frame_front")


def scaffold(size, winter):
	svg = canvas(size, winter)
	rng = seeded(f"scaffold{size}")
	low, high = 0.12, size - 0.12
	spans = max(2, round((high - low) / 1.1))
	points = [low + (high - low) * i / spans for i in range(spans + 1)]
	for place in ((lambda t: (t, low)), (lambda t: (low, t))):
		for t in reversed(points):
			post(svg, *place(t), 128, "#C9925F", 0.03)
		for h in (62, 122):
			svg.beam((*place(high), h), (*place(low), h), 8, "#D9AA70", INK)
		for i in range(spans):
			svg.iso_line([(*place(points[i]), 6), (*place(points[i + 1]), 60)], INK, 4.6)
			svg.iso_line([(*place(points[i]), 6), (*place(points[i + 1]), 60)], "#A56A43", 2.6)
	for k in range(2):
		a, b = at(low + 0.06 + k * 0.16, low, 0), at(low + 0.06 + k * 0.16, low + 0.34, 128)
		svg.line([a, b], INK, 5.4)
		svg.line([a, b], "#C9925F", 3.0)
	plank_stack(svg, rng, size - 1.1, size - 0.3, 0.0, 2, 0.08, 3)
	drifts(svg, tuple((t, low, 126, 9) for t in points))
	save(svg, f"world/scaffold_{size}")


def build_interiors():
	records.clear()
	for winter in (False, True):
		house_back(winter)
		house_front(winter)
		house_walls(winter)
		for phase in FARM_PHASES if not winter else ("",):
			farm_back(winter, phase)
		farm_front(winter)
		farm_walls(winter)
		textile_back(winter)
		textile_front(winter)
		textile_walls(winter)
		for size in (3, 4, 6):
			stage_lot(size, winter)
			stage_foundation(size, winter)
			stage_frame(size, winter)
			scaffold(size, winter)
	record("house", 1, 3, HOUSE_PLAN, (1.99, 0.35), rest=(
		(2.34, 2.35, 31, "u"), (1.24, 2.35, 31, "u"), (2.33, 1.24, 31, "v"), (2.33, 1.24, 89, "v"),
	))
	record("farm", 1, 6, FARM_PLAN, (4.8, 3.85), work=(
		(3.05, 1.2), (3.05, 2.2), (1.2, 3.05), (2.2, 3.05), (3.05, 4.4), (4.4, 3.05),
	))
	record("textile_workshop", 1, 4, TEXTILE_ROOF, (1.9, 0.3), work=(
		(2.85, 2.8), (1.3, 2.8), (1.5, 1.15), (2.8, 0.95),
	))
	target = ASSETS / "buildings" / "interiors.json"
	target.write_text(json.dumps(records, indent="\t") + "\n", encoding="utf-8", newline="\n")
