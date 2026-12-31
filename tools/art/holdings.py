import math

from materials import tone, seeded, wall_sw, wall_se, quad, stroke, boards, beam, box3, stonework, ground_patch, contact_shadow, cast_shadow, snow_blob, shadow_dot, leaves
from homestead import Gabled, IRON, TIMBER, FRAME, ASHLAR, plank_door, window, chimney, barrel, sack, flowerpot, scarecrow, ground_decor, drifts, soil_bed, cabbage, fish, net, drying_rack, fish_barrel, rock_lump, rails, mine_cart, rubble_pile, cut_blocks
from kit import ROOFS, block, walls, stone_base, hip_roof, dormer, lantern, lamp_post, flag, weathervane, crate, plank_stack, stone_stack, ingot_stack, log_pile, post
from iso import at, SHADOW
from svg import INK
import interiors as room
from interiors import canvas, save, record, plank_floor, inner_walls, bed, table, stool, fireplace, chest, rug, BLANKETS

DOOR = 98
SOIL = "#C3A070"


def path(name, level, layer, suffix=""):
	return f"buildings/{name}/level_{level}_{layer}{suffix}"


def roof_of(svg, plan, height, rise, roof_name, rng, columns=14, snow=0.5):
	palette, eave, barge, ridge = ROOFS[roof_name]
	u0, u1, v0, v1 = plan
	roof = Gabled(svg, u0, u1, v0, v1, height, rise, 0.14, "u", 6.0, 11.0)
	peak = [at(u0, v0, height), at(u0, (v0 + v1) / 2, height + rise), at(u0, v1, height)]
	svg.poly(peak, "#F0DDBE", INK, 2.0)
	for k in (0.3, 0.5, 0.7):
		top = height + rise * (1 - abs(k - 0.5) * 2)
		svg.iso_line([(u0, v0 + (v1 - v0) * k, height), (u0, v0 + (v1 - v0) * k, top)], TIMBER, 4.0)
	roof.rake(12)
	roof.eave_band(eave, rng)
	roof.body(palette, rng, 6, columns)
	roof.barge(barge)
	roof.ridge(ridge, 14)
	if svg.winter:
		roof.snow(snow, 9)
	return roof


def cone(svg, u, v, base, radius, rise, roof_name):
	palette, eave, barge, ridge = ROOFS[roof_name]
	x, y = at(u, v, base)
	ry = radius / 2
	svg.path(f"M{x - radius} {y} Q{x - radius * 0.3} {y - rise * 0.5} {x} {y - rise} Q{x + radius * 0.3} {y - rise * 0.5} {x + radius} {y} A{radius} {ry} 0 0 1 {x - radius} {y} Z", palette[0], INK, 2.6)
	for k in (0.3, 0.55, 0.78):
		r = radius * (1 - k)
		svg.path(f"M{x - r * 1.1} {y - rise * k * 0.85} A{r * 1.1} {r * 0.55} 0 0 0 {x + r * 1.1} {y - rise * k * 0.85}", "none", tone(palette[0], -0.3), 2.4)
	svg.path(f"M{x} {y - rise} Q{x + radius * 0.3} {y - rise * 0.5} {x + radius} {y} A{radius} {ry} 0 0 1 {x} {y + ry} Z", SHADOW, opacity=0.18)
	svg.circle(x, y - rise - 4, 5, barge, INK, 1.8)
	if svg.winter:
		snow_blob(svg, x, y - rise + 12, radius * 0.5, 9)
	return x, y - rise - 6


def turret(svg, rng, u, v, height, radius, roof_name, color):
	x, y = at(u, v)
	ry = radius / 2
	body = f"M{x - radius} {y - height} L{x - radius} {y} A{radius} {ry} 0 0 0 {x + radius} {y} L{x + radius} {y - height} Z"
	svg.path(body, color, INK, 2.6)
	svg.path(f"M{x + radius * 0.25} {y - height} L{x + radius * 0.25} {y + ry * 0.9} A{radius} {ry} 0 0 0 {x + radius} {y} L{x + radius} {y - height} Z", SHADOW, opacity=0.2)
	for h in (height * 0.36, height * 0.68):
		svg.path(f"M{x - radius} {y - h} A{radius} {ry} 0 0 0 {x + radius} {y - h}", "none", TIMBER, 6.0)
	for h in (height * 0.5, height * 0.84):
		svg.ellipse(x - radius * 0.2, y - h + ry, 8, 11, "#FFCB66", INK, 2.0)
	top = cone(svg, u, v, height, radius + 9, radius * 2.1, roof_name)
	flag(svg, *top, "#FFD15C", 24, 24)


def crane(svg, rng, u, v, height, reach=44):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 22, 9)
	post(svg, u, v, height, "#A56A43", 0.07)
	top = at(u, v, height)
	end = (top[0] - reach, top[1] + 8)
	svg.line([top, end], INK, 11)
	svg.line([top, end], TIMBER, 7)
	svg.line([(top[0], top[1] + 46), ((top[0] + end[0]) / 2, (top[1] + end[1]) / 2)], INK, 7)
	svg.line([(top[0], top[1] + 46), ((top[0] + end[0]) / 2, (top[1] + end[1]) / 2)], "#A56A43", 4)
	svg.line([end, (end[0], end[1] + 40)], "#E9D5B5", 2.4)
	box3_at = (end[0], end[1] + 56)
	svg.path(f"M{box3_at[0] - 17} {box3_at[1] - 16} h34 v26 h-34 Z", "#C9925F", INK, 2.2)
	svg.line([(box3_at[0] - 17, box3_at[1] - 16), (box3_at[0] + 17, box3_at[1] + 10)], INK, 1.6)
	if svg.winter:
		snow_blob(svg, top[0], top[1] - 2, 14, 6)


def house_beds(level):
	beds = []
	if level <= 2:
		beds = [("v", 1.15, 1.62, 1), ("v", 0.45, 1.62, 0), ("u", 1.62, 1.24, 2), ("u", 1.62, 0.62, 3)]
	elif level == 3:
		beds = [("v", 0.95, 1.82, 1), ("v", 0.35, 1.82, 0), ("u", 1.82, 1.1, 2), ("u", 1.82, 0.5, 3)]
	else:
		beds = [("v", 1.44, 1.82, 2), ("v", 0.86, 1.82, 1), ("v", 0.28, 1.82, 0), ("u", 1.82, 1.1, 3), ("u", 1.82, 0.5, 0)]
	bunked = {1: 0, 2: 2, 3: 4, 4: 5}[level]
	placed = []
	for index, (axis, u, v, color) in enumerate(beds):
		size = (0.44 if level <= 2 else 0.42, 0.96) if axis == "v" else (0.96, 0.44 if level <= 2 else 0.42)
		if level <= 2:
			size = (0.44, 0.96) if axis == "v" else (0.95, 0.44)
		placed.append((axis, u, u + size[0], v, v + size[1], color, index < bunked))
	return placed


HOUSE = {
	2: {"plan": (0.35, 2.65, 0.35, 2.65), "wall": 130, "rise": 96, "roof": "terracotta", "color": "#F6E2B8", "door": 1.99},
	3: {"plan": (0.2, 2.8, 0.2, 2.8), "wall": 176, "rise": 100, "roof": "terracotta", "color": "#F8E6C4", "door": 1.99},
	4: {"plan": (0.2, 2.8, 0.2, 2.8), "wall": 190, "rise": 116, "roof": "crimson", "color": "#FBEBD0", "door": 1.99},
}


def house_back(level, winter):
	spec = HOUSE[level]
	plan = spec["plan"]
	u0, u1, v0, v1 = plan
	svg = canvas(3, winter)
	rng = seeded(f"house_back{level}")
	cast_shadow(svg, *plan, 0.3)
	contact_shadow(svg, *plan)
	stone_base(svg, rng, *plan, 0, 8 + level * 2, 1)
	plank_floor(svg, rng, plan, "#C99563" if level < 4 else "#B98052")
	inner_walls(svg, rng, plan, min(spec["wall"], 140), "#EBD3A8" if level < 4 else "#F3DCC0", "#B57B4E" if level < 4 else "#9C6B8A")
	rug(svg, 0.5, 1.6, 0.5, 1.6, ("#C8505A", "#4F93A0", "#8E6BA8")[level - 2])
	fireplace(svg, rng, u1, v1 - 0.6, v1 - 0.08)
	for axis, a, b, c, d, color, bunk in house_beds(level):
		bed(svg, a, b, c, d, BLANKETS[color], 0, axis)
		if bunk:
			for u, v in ((a, c), (b, c), (a, d), (b, d)):
				box3(svg, u - 0.025, u + 0.025, v - 0.025, v + 0.025, 0, 88, "#8E5D3E", INK, 1.5)
			bed(svg, a, b, c, d, BLANKETS[(color + 2) % 4], 56, axis)
	table(svg, 0.62, 1.1, 0.62, 1.1)
	x, y = at(0.86, 0.86, 34)
	svg.ellipse(x, y - 2, 10, 5.5, "#E8A45A", INK, 1.6)
	lantern(svg, x + 15, y - 11)
	stool(svg, 0.42, 0.86)
	stool(svg, 0.86, 0.42)
	if level >= 3:
		chest(svg, u0 + 0.1, 1.25)
	save(svg, path("house", level, "back"))


def house_openings(svg, rng, level, plan, door):
	def openings(front, side, width, depth):
		t = plan[1] - door
		plank_door(svg, front, t - 0.32, t + 0.32, DOOR, ("#B5754A", "#4F93A0", "#8E3F52")[level - 2], rng, 16)
		for start in (t + 0.55, t + 1.15)[: 1 if width < 2.4 else 2]:
			window(svg, front, start, start + 0.38, 44, 84, rng, shutters="#6B9C78", flowers=True)
		for start in (0.3, width * 0.55):
			window(svg, side, start, start + 0.42, 44, 84, rng, shutters="#557F63", rise=12, lit=0.75)
		if level >= 3:
			for start in (0.25, width * 0.42, width * 0.72):
				window(svg, front, start, start + 0.34, 126, 160, rng, shutters="#6B9C78", flowers=level == 4)
			for start in (0.35, depth * 0.56):
				window(svg, side, start, start + 0.38, 126, 160, rng, lit=0.75)
			stroke(svg, front, ((0, 114), (width, 114)), TIMBER, 8.0)
			stroke(svg, side, ((0, 114), (depth, 114)), tone(TIMBER, -0.2), 8.0)
	return openings


def house_front(level, winter):
	spec = HOUSE[level]
	plan = spec["plan"]
	u0, u1, v0, v1 = plan
	wall, rise = spec["wall"], spec["rise"]
	svg = canvas(3, winter)
	rng = seeded(f"house_front{level}")
	roof = block(svg, rng, plan, wall, rise, spec["roof"], 2 if level < 4 else 3, "u", "plaster", spec["color"], house_openings(svg, rng, level, plan, spec["door"]), 9, 15, 0.14, 0, 0.5)
	chimney(svg, roof, 1.95, (v0 + v1) / 2 - 0.45, 0.28, wall + rise + 22, rng)
	for k, u in enumerate((1.05, 2.15)[: level - 1] if level < 4 else (2.15, 1.3)):
		dormer(svg, rng, u, v0 + 0.2, wall + 18, spec["roof"])
	if level >= 2:
		palette = ROOFS["ochre" if level < 4 else "slate"][0]
		door = spec["door"]
		porch = [(door + 0.45, v0 - 0.34, DOOR + 4), (door - 0.45, v0 - 0.34, DOOR + 4), (door - 0.45, v0, DOOR + 26), (door + 0.45, v0, DOOR + 26)]
		for u in (door + 0.42, door - 0.42):
			post(svg, u, v0 - 0.3, DOOR + 4, "#A56A43", 0.035)
		svg.iso_poly(porch, palette[0], INK, 2.4)
		for k in (0.25, 0.5, 0.75):
			svg.iso_line([(door + 0.45 - 0.9 * k, v0 - 0.34, DOOR + 4), (door + 0.45 - 0.9 * k, v0, DOOR + 26)], tone(palette[0], -0.3), 2.0)
		if winter:
			svg.iso_line([(door + 0.4, v0 - 0.1, DOOR + 22), (door - 0.4, v0 - 0.1, DOOR + 22)], "#F4F8FF", 8.0)
	if level >= 4:
		turret(svg, rng, u0 + 0.12, v1 - 0.3, wall + 100, 34, "slate", "#FBEBD0")
		lamp_post(svg, u1 + 0.02, v0 - 0.12, 72)
	ground_decor(svg, rng, ((u1 + 0.14, 0.5), (0.1, 1.9), (0.9, 0.08)), ((0.16, 0.7, "#FFF0D0"), (2.5, 0.1, "#F4A0B0")))
	barrel(svg, 0.14, 2.3, 13, 29, rng, "#6FA8C9")
	flowerpot(svg, *at(0.62, 0.1), "#F28A6A", rng)
	save(svg, path("house", level, "front"))


def house_walls(level, winter):
	spec = HOUSE[level]
	plan = spec["plan"]
	svg = canvas(3, winter)
	rng = seeded(f"house_walls{level}")
	walls(svg, rng, *plan, spec["wall"], 2, "plaster", spec["color"])
	house_openings(svg, rng, level, plan, spec["door"])(wall_sw(plan[2], plan[1]), wall_se(plan[0], plan[2]), plan[1] - plan[0], plan[3] - plan[2])
	plank_stack(svg, rng, 1.9, 2.7, 0.02, 2, 0.09, 3)
	save(svg, path("house", level, "walls"))


def house_record(level):
	spec = HOUSE[level]
	rest = []
	for axis, a, b, c, d, color, bunk in house_beds(level):
		pillow = ((a + b) / 2, d - 0.185) if axis == "v" else (b - 0.185, (c + d) / 2)
		rest.append((*pillow, 29, axis))
		if bunk:
			rest.append((*pillow, 85, axis))
	record("house", level, 3, spec["plan"], (spec["door"], spec["plan"][2]), rest=rest)


YARD = (0.3, 3.7, 0.3, 3.7)
STATIONS = ((2.85, 2.9), (1.45, 2.9), (3.0, 1.55), (1.55, 1.55), (2.25, 2.15))


def shop_roof_plan(name):
	return (0.3, 3.7, 2.45, 3.7) if name == "stockyard" else (0.3, 3.7, 2.1, 3.7)


def shop_height(level):
	return 96 + level * 20, 42 + level * 20


def shop_floor(svg, rng, name, level):
	contact_shadow(svg, *YARD)
	stone_base(svg, rng, *YARD, 0, 4 + level * 3, 1)
	if name in ("stockyard", "sawmill", "lumber_hut") and level < 3:
		ground_patch(svg, (2.0, 2.0), 1.72, SOIL, rng, "#D3B483", 36)
		u0, u1, v0, v1 = shop_roof_plan(name)
		plank_floor(svg, rng, (u0, u1, v0, v1), "#B99066")
	elif level < 3:
		plank_floor(svg, rng, YARD)
	else:
		for i in range(8):
			for j in range(8):
				a, b = 0.3 + i * 0.425, 0.3 + j * 0.425
				color = tone("#C9BFB8", rng.uniform(-0.14, 0.14))
				svg.iso_poly([(a, b, 0), (a + 0.425, b, 0), (a + 0.425, b + 0.425, 0), (a, b + 0.425, 0)], color, "#8C7D84", 1.4)


def shelves(svg, rng, surface, length, goods):
	for h in (24, 64):
		for start in (0.2, length * 0.52):
			width = length * 0.4
			stroke(svg, surface, ((start, h), (start + width, h)), TIMBER, 5.0)
			for i in range(4):
				x, y = surface(start + 0.12 + i * width / 4.4, h + 3, 0.04)
				color = goods[(i + h) % len(goods)]
				if h < 40:
					svg.path(f"M{x - 9} {y} Q{x - 13} {y - 20} {x} {y - 22} Q{x + 13} {y - 20} {x + 9} {y} Z", color, INK, 1.6)
				else:
					svg.path(f"M{x - 6} {y} L{x - 6} {y - 18} L{x + 6} {y - 18} L{x + 6} {y} Z", color, INK, 1.4)


def saw_blade(svg, x, y, radius):
	teeth = []
	for i in range(24):
		angle = math.tau * i / 24
		reach = radius * (1.16 if i % 2 else 0.96)
		teeth.append((x + math.cos(angle) * reach, y + math.sin(angle) * reach))
	svg.poly(teeth, "#C9CFD6", INK, 2.0)
	svg.circle(x, y, radius * 0.28, "#8E96A0", INK, 1.8)


def station(svg, rng, name, u, v, level, index):
	if name == "warehouse":
		if index % 2:
			crate(svg, u - 0.18, v - 0.18, 0.36, 24)
			crate(svg, u - 0.12, v - 0.12, 0.24, 18, 24, "#C9925F")
		else:
			sack(svg, *at(u, v), "#D8B98C", rng)
			sack(svg, *at(u - 0.22, v + 0.1), "#E8CFA0", rng)
	elif name == "stockyard":
		if index % 3 == 0:
			log_pile(svg, u - 0.3, v - 0.15, 1 + level // 2, 3, 0.55, 8)
		elif index % 3 == 1:
			stone_stack(svg, rng, u - 0.25, v - 0.2, 3, 1 + level // 2)
		else:
			ingot_stack(svg, u - 0.2, v - 0.15, 1 + level, 3)
	elif name == "lumber_hut":
		x, y = at(u, v)
		shadow_dot(svg, x, y, 22, 9)
		svg.path(f"M{x - 17} {y - 20} L{x - 17} {y - 2} Q{x} {y + 8} {x + 17} {y - 2} L{x + 17} {y - 20} Z", "#8E5D3E", INK, 2.2)
		svg.ellipse(x, y - 20, 17, 8, "#EBC08C", INK, 2.0)
		svg.line([(x - 2, y - 22), (x + 16, y - 42)], INK, 6)
		svg.line([(x - 2, y - 22), (x + 16, y - 42)], "#A56A43", 3.4)
		svg.path(f"M{x - 8} {y - 20} L{x + 2} {y - 30} L{x + 8} {y - 22} Z", "#C9CFD6", INK, 1.6)
	elif name == "sawmill":
		table(svg, u - 0.3, u + 0.3, v - 0.16, v + 0.16, 30)
		x, y = at(u, v, 30)
		saw_blade(svg, x, y - 13, 15 + level * 2)
		log_at = at(u + 0.3, v, 38)
		svg.line([log_at, at(u + 0.05, v, 38)], INK, 17)
		svg.line([log_at, at(u + 0.05, v, 38)], "#A56A43", 12)
	elif name == "builder_workshop":
		table(svg, u - 0.3, u + 0.3, v - 0.18, v + 0.18, 34)
		x, y = at(u, v, 34)
		svg.line([(x - 18, y - 4), (x + 6, y + 6)], "#8E5D3E", 5)
		svg.path(f"M{x + 2} {y - 14} h14 v8 h-14 Z", "#8E96A0", INK, 1.6)
		svg.line([(x + 8, y - 6), (x + 2, y + 2)], "#A56A43", 4)


GOODS = {
	"warehouse": ("#D8B98C", "#E8A45A", "#6FA8C9", "#C8505A"),
	"stockyard": ("#A56A43", "#B7ADAB", "#8E96A0"),
	"lumber_hut": ("#8E5D3E", "#C9925F", "#8E96A0"),
	"sawmill": ("#C9925F", "#E6B184", "#8E96A0"),
	"builder_workshop": ("#6FA8C9", "#FFD983", "#C8505A", "#8E96A0"),
}
SHOP_ROOF = {"warehouse": "ochre", "stockyard": "slate", "lumber_hut": "moss", "sawmill": "sand", "builder_workshop": "crimson"}
SHOP_WOOD = {"warehouse": "#8E6B3E", "stockyard": "#5E6B85", "lumber_hut": "#5F7F4F", "sawmill": "#B5754A", "builder_workshop": "#A8434E"}
SLOTS = {"warehouse": (0, 0, 0), "stockyard": (0, 0, 0), "lumber_hut": (3, 4, 5), "sawmill": (2, 3, 4), "builder_workshop": (3, 4, 5)}


def shop_back(name, level, winter):
	plan = shop_roof_plan(name)
	u0, u1, v0, v1 = plan
	height, rise = shop_height(level)
	svg = canvas(4, winter)
	rng = seeded(f"{name}_back{level}")
	cast_shadow(svg, *plan, 0.3)
	shop_floor(svg, rng, name, level)
	inner_walls(svg, rng, plan, min(height, 134), "#EBD6B4", SHOP_WOOD[name], False)
	shelves(svg, rng, wall_sw(v1, u1), u1 - u0, GOODS[name])
	for index, (u, v) in enumerate(STATIONS[: 2 + level]):
		station(svg, rng, name, u, v, level, index)
	if name == "warehouse":
		barrel(svg, 0.6, 1.0, 17, 30, rng)
		if level >= 2:
			barrel(svg, 0.62, 1.5, 17, 30, rng, "#6FA8C9")
	elif name == "lumber_hut":
		log_pile(svg, 0.45, 0.5, 2 + level // 2, 3, 0.7, 9)
	elif name == "sawmill":
		plank_stack(svg, rng, 0.45, 1.5, 0.45, 1 + level, 0.11, 3)
	elif name == "builder_workshop":
		stone_stack(svg, rng, 0.5, 0.55, 3, level)
		plank_stack(svg, rng, 2.4, 3.5, 0.42, level, 0.11, 3)
	drifts(svg, ((0.3, 0.3, 6, 15), (3.6, 0.35, 6, 13), (0.3, 1.6, 6, 12)))
	lamp_post(svg, 3.6, 0.45, 62 + level * 6, level >= 2) if level >= 2 else None
	save(svg, path(name, level, "back"))


def shop_frame(svg, rng, name, height, plan):
	u0, u1, v0, v1 = plan
	for u in (u1, (u0 + u1) / 2, u0):
		post(svg, u, v0, height, "#A56A43", 0.06)
	beam(svg, wall_sw(v0, u1), (0.0, height - 4), (u1 - u0, height - 4), 10.0, TIMBER, rng)
	side = wall_se(u0, v0)
	length = v1 - v0
	quad(svg, side, 0, length, 0, 44, "#E9D0A0", INK, 2.0)
	boards(svg, side, 0, length, 0, 44, 0.15, SHOP_WOOD[name], rng)
	for t in (0.04, length - 0.04):
		beam(svg, side, (t, 0), (t, height), 8.0, TIMBER, rng)
	beam(svg, side, (0, 46), (length, 46), 7.0, TIMBER, rng)
	beam(svg, side, (0, height - 4), (length, height - 4), 9.0, TIMBER, rng)


def shop_front(name, level, winter):
	plan = shop_roof_plan(name)
	u0, u1, v0, v1 = plan
	height, rise = shop_height(level)
	svg = canvas(4, winter)
	rng = seeded(f"{name}_front{level}")
	shop_frame(svg, rng, name, height, plan)
	roof = roof_of(svg, plan, height, rise, SHOP_ROOF[name], rng)
	palette = ROOFS[SHOP_ROOF[name]][0]
	if level >= 2:
		if name in ("warehouse", "builder_workshop"):
			dormer(svg, rng, 2.0, v0 + 0.2, height + 14, SHOP_ROOF[name])
		elif name == "sawmill":
			chimney(svg, roof, 1.0, (v0 + v1) / 2 - 0.45, 0.32, height + rise + 30, rng)
	if name == "warehouse":
		if level >= 2:
			x, y = at(u0, (v0 + v1) / 2, height - 8)
			svg.line([(x, y), (x + 30, y + 4)], INK, 9)
			svg.line([(x + 28, y + 4), (x + 28, y + 40)], "#E9D5B5", 2.4)
			sack(svg, x + 28, y + 68, "#D8B98C", rng)
		if level >= 3:
			turret(svg, rng, u0 + 0.3, v0 + 0.25, height + rise + 40, 36, "ochre", "#F0DDBE")
	elif name == "stockyard":
		if level >= 2:
			crane(svg, rng, 0.45, 1.1, height + 40 + level * 14, 40 + level * 8)
		if level >= 3:
			crane(svg, rng, 3.45, 2.35, height + 70, 40)
	elif name == "lumber_hut":
		x, y = at((u0 + u1) / 2, v0 - 0.1, height - 30)
		saw_blade(svg, x, y, 17)
		if level >= 2:
			crane(svg, rng, 0.45, 1.3, height + 30 + level * 12, 40)
		if level >= 3:
			turret(svg, rng, u0 + 0.3, v1 - 0.4, height + rise + 50, 30, "moss", "#C9925F")
	elif name == "sawmill":
		x, y = at(u0, v0 + 0.45, 70)
		saw_blade(svg, x + 6, y, 24 + level * 7)
		if level >= 3:
			chimney(svg, roof, 2.6, (v0 + v1) / 2 - 0.45, 0.32, height + rise + 44, rng)
	elif name == "builder_workshop":
		crane(svg, rng, 0.45, 1.0, height + 20 + level * 22, 34 + level * 8) if level >= 2 else None
		if level >= 3:
			turret(svg, rng, u0 + 0.3, v1 - 0.35, height + rise + 36, 32, "crimson", "#F0DDBE")
	for i in range(12):
		t = i * (u1 - u0) / 12
		front = wall_sw(v0 - 0.16, u1)
		a, b = front(t, height - 12), front(t + (u1 - u0) / 12, height - 12)
		color = palette[0] if i % 2 else "#FFF0CF"
		svg.path(f"M{a[0]} {a[1]} Q{(a[0] + b[0]) / 2} {(a[1] + b[1]) / 2 + 13 + level * 2} {b[0]} {b[1]} Z", color, tone(color, -0.55), 1.6)
	save(svg, path(name, level, "front"))


def shop_walls(name, level, winter):
	plan = shop_roof_plan(name)
	height, rise = shop_height(level)
	svg = canvas(4, winter)
	rng = seeded(f"{name}_walls{level}")
	shop_frame(svg, rng, name, min(height, 134), plan)
	plank_stack(svg, rng, 2.2, 3.4, 0.4, 3, 0.11, 3)
	stone_stack(svg, rng, 0.45, 0.45, 3, 2)
	save(svg, path(name, level, "walls"))


def shop_record(name, level):
	slots = SLOTS[name][level - 1]
	record(name, level, 4, shop_roof_plan(name), (2.0, YARD[2]), work=[(u, v - 0.45) for u, v in STATIONS[:slots]])


MINE_HEAD = (1.5, 3.0, 1.5, 3.0)
MINE_WORK = ((2.2, 1.0), (1.1, 1.0), (1.0, 2.1), (3.0, 0.85))


def mine_back(level, winter):
	svg = canvas(4, winter)
	rng = seeded(f"mine_back{level}")
	cast_shadow(svg, 0.5, 3.6, 0.5, 3.6, 0.2)
	ground_patch(svg, (2.0, 2.0), 1.75, "#BBA98F", rng, "#A8978A", 30)
	for x, y, radius in ((3.75, 3.75, 66), (3.75, 2.8, 54), (2.8, 3.75, 54), (3.8, 1.9, 42), (1.9, 3.8, 42), (3.3, 3.3, 72), (3.8, 1.1, 28), (1.1, 3.8, 28)):
		rock_lump(svg, *at(x, y, radius * 0.45), radius, rng)
	x, y = at(3.0, 3.0)
	svg.path(f"M{x - 40} {y} L{x - 40} {y - 70} Q{x} {y - 122} {x + 40} {y - 70} L{x + 40} {y} Z", "#3A2233", INK, 3.0)
	for dx in (-40, 40):
		svg.line([(x + dx, y + 2), (x + dx, y - 72)], INK, 14)
		svg.line([(x + dx, y + 2), (x + dx, y - 72)], "#A56A43", 9)
	svg.line([(x - 48, y - 78), (x + 48, y - 78)], INK, 15)
	svg.line([(x - 48, y - 78), (x + 48, y - 78)], TIMBER, 10)
	lantern(svg, x, y - 58)
	rails(svg, 2.0, 0.4, 2.6, rng)
	mine_cart(svg, 2.0, 1.55, rng)
	rubble_pile(svg, 3.2, 1.2, rng, 0.9)
	cut_blocks(svg, 0.8, 1.55, rng)
	if level >= 2:
		ingot_stack(svg, 0.55, 2.5, level, 3)
		lamp_post(svg, 0.5, 0.9, 70)
	if level >= 3:
		rubble_pile(svg, 1.2, 2.8, rng, 0.8)
		crate(svg, 0.55, 0.45, 0.34, 26)
	drifts(svg, ((3.4, 3.4, 90, 26), (0.6, 0.6, 0, 15), (3.5, 1.6, 40, 16)))
	save(svg, path("mine", level, "back"))


def headframe(svg, rng, level, height):
	u0, u1, v0, v1 = MINE_HEAD
	for u, v in ((u1, v1), (u0, v1), (u1, v0), (u0, v0)):
		top = at((u0 + u1) / 2 + (u - (u0 + u1) / 2) * 0.55, (v0 + v1) / 2 + (v - (v0 + v1) / 2) * 0.55, height)
		svg.line([at(u, v), top], INK, 12)
		svg.line([at(u, v), top], "#A56A43", 8)
	for h in (height * 0.4, height * 0.72):
		k = 1 - 0.45 * h / height
		a, b, c = ((u0 + u1) / 2 + (u1 - u0) / 2 * k, (v0 + v1) / 2 - (v1 - v0) / 2 * k), ((u0 + u1) / 2 - (u1 - u0) / 2 * k, (v0 + v1) / 2 - (v1 - v0) / 2 * k), ((u0 + u1) / 2 - (u1 - u0) / 2 * k, (v0 + v1) / 2 + (v1 - v0) / 2 * k)
		svg.iso_line([(*a, h), (*b, h), (*c, h)], INK, 9)
		svg.iso_line([(*a, h), (*b, h), (*c, h)], TIMBER, 5.5)


def mine_front(level, winter):
	svg = canvas(4, winter)
	rng = seeded(f"mine_front{level}")
	height = 96 + level * 40
	headframe(svg, rng, level, height)
	um, vm = 2.25, 2.25
	x, y = at(um, vm, height + 10)
	svg.circle(x, y, 17 + level * 3, "none", INK, 8)
	svg.circle(x, y, 17 + level * 3, "none", IRON, 4.5)
	for i in range(6):
		angle = math.tau * i / 6
		svg.line([(x, y), (x + math.cos(angle) * (16 + level * 3), y + math.sin(angle) * (16 + level * 3))], IRON, 2.6)
	svg.line([(x + 17 + level * 3, y), (x + 17 + level * 3, y + height * 0.55)], "#E9D5B5", 2.4)
	if level >= 2:
		roof_of(svg, (um - 0.55, um + 0.55, vm - 0.5, vm + 0.5), height + 44, 34 + level * 8, "cocoa" if level == 2 else "slate", rng, 7)
		for u, v in ((um + 0.45, vm - 0.45), (um - 0.45, vm - 0.45), (um - 0.45, vm + 0.45)):
			svg.iso_line([(u, v, height - 4), (u, v, height + 46)], TIMBER, 6.0)
	if level >= 3:
		cx, cy = at(um, vm, height + 44 + 70)
		flag(svg, cx, cy, "#FFD15C", 28, 30)
	save(svg, path("mine", level, "front"))


def mine_walls(level, winter):
	svg = canvas(4, winter)
	rng = seeded(f"mine_walls{level}")
	headframe(svg, rng, level, 96)
	plank_stack(svg, rng, 2.4, 3.4, 0.5, 2, 0.11, 3)
	save(svg, path("mine", level, "walls"))


def mine_record(level):
	record("mine", level, 4, MINE_HEAD, (2.0, 0.45), work=MINE_WORK[: 1 + level])


FISH_HUTS = {1: (1.55, 2.75, 1.55, 2.75), 2: (1.35, 2.75, 1.35, 2.75), 3: (1.3, 2.75, 1.3, 2.75)}
FISH_WORK = ((0.95, 2.35), (2.35, 0.95), (0.6, 1.4), (1.4, 0.6), (0.75, 0.75))


def fishing_back(level, winter):
	plan = FISH_HUTS[level]
	svg = canvas(3, winter)
	rng = seeded(f"fishing_back{level}")
	cast_shadow(svg, *plan, 0.3)
	for i in range(11):
		a = 0.2 + i * 0.236
		color = tone("#B99066", rng.uniform(-0.12, 0.1))
		svg.iso_poly([(0.2, a, 0), (2.85, a, 0), (2.85, a + 0.236, 0), (0.2, a + 0.236, 0)], color, "#7E5A40", 1.4)
	contact_shadow(svg, *plan)
	inner_walls(svg, rng, plan, 112, "#CFE0DC", "#4F7F93", False)
	shelves(svg, rng, wall_sw(plan[3], plan[1]), plan[1] - plan[0], ("#8EC3D6", "#D8B98C"))
	drying_rack(svg, 1.0, 2.6 - 0.1, 2.75, 0, rng) if level >= 2 else None
	drying_rack(svg, 0.3, 1.2, 2.15, 0, rng)
	fish_barrel(svg, 2.35, 0.45, rng)
	if level >= 2:
		fish_barrel(svg, 2.65, 0.75, rng)
		crate(svg, 0.35, 0.35, 0.3, 22)
	table(svg, 1.0, 1.35, 0.95, 1.3, 30)
	x, y = at(1.17, 1.12, 32)
	fish(svg, x, y - 3, 30, -18, "#8EC3D6", "#E8F4F8")
	if level >= 3:
		lamp_post(svg, 0.3, 0.9, 72)
	drifts(svg, ((0.4, 0.4, 0, 14), (2.6, 0.4, 0, 12)))
	save(svg, path("fishing_house", level, "back"))


def fishing_openings(svg, rng, level, plan):
	def openings(front, side, width, depth):
		plank_door(svg, front, width / 2 - 0.3, width / 2 + 0.3, DOOR, "#4F93A0", rng, 15)
		window(svg, side, depth * 0.3, depth * 0.3 + 0.4, 46, 86, rng, shutters="#C8505A", rise=12, lit=0.75)
		net(svg, side, depth * 0.68, depth * 0.96, 92, 30, rng)
	return openings


def fishing_front(level, winter):
	plan = FISH_HUTS[level]
	svg = canvas(3, winter)
	rng = seeded(f"fishing_front{level}")
	roof = block(svg, rng, plan, 108 + level * 8, 62 + level * 10, "slate", min(level, 3), "u", "boards", "#6FA0B4", fishing_openings(svg, rng, level, plan), 7, 9, 0.14, 0, 0.5)
	if level >= 2:
		chimney(svg, roof, plan[1] - 0.3, (plan[2] + plan[3]) / 2 - 0.2, 0.24, 108 + level * 8 + 62 + level * 10 + 18, rng)
	if level >= 3:
		turret(svg, rng, plan[0] + 0.05, plan[3] - 0.1, 250, 28, "crimson", "#FBEBD0")
	x, y = at((plan[0] + plan[1]) / 2, plan[2] - 0.05, 112 + level * 4)
	fish(svg, x, y, 30 + level * 6, 0, "#FFD15C", "#FFF0B8")
	save(svg, path("fishing_house", level, "front"))


def fishing_walls(level, winter):
	plan = FISH_HUTS[level]
	svg = canvas(3, winter)
	rng = seeded(f"fishing_walls{level}")
	walls(svg, rng, *plan, 108 + level * 8, 1, "boards", "#6FA0B4")
	fishing_openings(svg, rng, level, plan)(wall_sw(plan[2], plan[1]), wall_se(plan[0], plan[2]), plan[1] - plan[0], plan[3] - plan[2])
	plank_stack(svg, rng, 0.3, 1.2, 0.3, 2, 0.1, 3)
	save(svg, path("fishing_house", level, "walls"))


def fishing_record(level):
	plan = FISH_HUTS[level]
	record("fishing_house", level, 3, plan, ((plan[0] + plan[1]) / 2, plan[2]), work=FISH_WORK[: 2 + level])


FIRE_WORK = ((2.3, 1.5), (1.5, 2.3), (0.75, 1.5), (1.5, 0.75), (2.2, 0.8), (0.8, 2.2))


def fire_rect(level):
	return (0.35, 2.65, 0.35, 2.65) if level == 3 else (1.1, 1.9, 1.1, 1.9)


def log_bench(svg, u0, u1, v0, v1):
	box3(svg, u0, u1, v0, v1, 8, 18, "#A56A43", INK, 1.8)
	for u, v in ((u0 + 0.08, v0 + 0.08), (u1 - 0.08, v1 - 0.08)):
		box3(svg, u - 0.04, u + 0.04, v - 0.04, v + 0.04, 0, 8, "#6E4430", INK, 1.4)


def flame(svg, x, y, size):
	svg.glow(x, y - 16 * size, 56 * size, 46 * size, "#FFB347", 0.65)
	svg.path(f"M{x} {y - 52 * size} Q{x + 30 * size} {y - 20 * size} {x + 15 * size} {y} Q{x} {y + 9 * size} {x - 17 * size} {y} Q{x - 27 * size} {y - 19 * size} {x} {y - 52 * size} Z", "#F2703D", "#A8402A", 2.4)
	svg.path(f"M{x} {y - 30 * size} Q{x + 15 * size} {y - 8 * size} {x} {y} Q{x - 14 * size} {y - 8 * size} {x} {y - 30 * size} Z", "#FFE9A8")


def campfire_back(level, winter):
	svg = canvas(3, winter)
	rng = seeded(f"campfire_back{level}")
	ground_patch(svg, (1.5, 1.5), 1.3 + level * 0.05, SOIL if level < 3 else "#CFC4BC", rng, "#D3B483" if level < 3 else "#B7AA9C", 30)
	if level >= 2:
		for i in range(22):
			angle = math.tau * i / 22
			x, y = at(1.5 + math.cos(angle) * 0.82, 1.5 + math.sin(angle) * 0.82)
			svg.ellipse(x, y, 12, 6.5, tone("#C9BFB8", rng.uniform(-0.12, 0.12)), "#75636C", 1.4)
	log_bench(svg, 0.55, 2.0, 2.45, 2.7)
	log_bench(svg, 2.45, 2.7, 0.55, 2.0)
	for i in range(10):
		angle = math.tau * i / 10
		rock_lump(svg, *at(1.5 + math.cos(angle) * 0.36, 1.5 + math.sin(angle) * 0.36, 5), 9, rng)
	x, y = at(1.5, 1.5)
	svg.log((1.72, 1.3, 5), (1.38, 1.6, 20), 7)
	svg.log((1.3, 1.72, 5), (1.6, 1.38, 20), 7)
	flame(svg, x, y - 6, 0.8 + 0.18 * level)
	log_pile(svg, 2.2, 2.25, 1 + level, 2, 0.4, 8)
	if level >= 2:
		barrel(svg, 2.5, 0.3, 13, 26, rng)
		crate(svg, 0.2, 2.35, 0.3, 22)
	drifts(svg, ((0.4, 0.5, 0, 14), (2.6, 1.6, 0, 12), (1.6, 2.6, 18, 14)))
	save(svg, path("campfire", level, "back"))


def campfire_front(level, winter):
	svg = canvas(3, winter)
	rng = seeded(f"campfire_front{level}")
	if level < 3:
		for u, v in ((1.12, 1.88), (1.88, 1.12)):
			svg.line([at(u, v), at(1.5, 1.5, 92 + level * 12)], INK, 8)
			svg.line([at(u, v), at(1.5, 1.5, 92 + level * 12)], "#A56A43", 4.8)
		x, y = at(1.5, 1.5, 58)
		svg.line([at(1.5, 1.5, 92 + level * 12), (x, y - 12)], IRON, 2.4)
		body = f"M{x - 18} {y - 10} Q{x - 21} {y + 15} {x} {y + 16} Q{x + 21} {y + 15} {x + 18} {y - 10} Z"
		svg.path(body, IRON if level == 2 else "#8E5D3E", INK, 2.4)
		svg.ellipse(x, y - 10, 18, 6, "#E8A45A", INK, 2.0)
		if level == 2:
			for u, v in ((2.75, 2.75), (2.75, 0.5), (0.5, 2.75)):
				post(svg, u, v, 124, "#A56A43", 0.045)
			cloth = [(2.75, 0.5, 124), (2.75, 2.75, 158), (0.5, 2.75, 124), (1.9, 1.9, 118)]
			svg.iso_poly(cloth, "#C8505A", "#86303B", 2.6)
			for k in (0.25, 0.5, 0.75):
				svg.iso_line([(2.75, 0.5 + 2.25 * k, 124 + 34 * k), (1.9 - 1.4 * k, 1.9 + 0.85 * k, 118 + 6 * k)], "#FFF0CF", 8.0)
			if winter:
				snow_blob(svg, *at(2.5, 2.5, 150), 44, 16)
	else:
		for u, v in ((2.6, 2.6), (0.4, 2.6), (2.6, 0.4), (0.4, 0.4)):
			post(svg, u, v, 140, "#A56A43", 0.055)
		top = hip_roof(svg, rng, (0.4, 2.6, 0.4, 2.6), 140, 96, "crimson", 0.14, 5, 10)
		flag(svg, *top, "#FFD15C", 26, 30)
		for u, v in ((0.4, 0.4), (2.6, 0.4)):
			x, y = at(u, v, 112)
			lantern(svg, x, y)
	save(svg, path("campfire", level, "front"))


def campfire_walls(level, winter):
	svg = canvas(3, winter)
	rng = seeded(f"campfire_walls{level}")
	for u, v in ((2.6, 2.6), (0.4, 2.6), (2.6, 0.4), (0.4, 0.4)):
		post(svg, u, v, 60 + level * 20, "#C9925F", 0.05)
	plank_stack(svg, rng, 0.5, 1.4, 0.3, 2, 0.1, 3)
	stone_stack(svg, rng, 2.35, 0.45, 3, 2)
	save(svg, path("campfire", level, "walls"))


def campfire_record(level):
	record("campfire", level, 3, fire_rect(level), (1.5, 0.35), work=FIRE_WORK[: 3 + level])


SHED = (4.0, 5.65, 4.0, 5.65)
ORCHARD_FENCES = (((0.2, 0.2), (0.2, 5.85)), ((0.2, 0.2), (2.5, 0.2)), ((3.6, 0.2), (5.85, 0.2)))
ORCHARD_WORK = ((2.95, 4.6), (4.6, 2.95), (2.95, 3.4), (3.4, 2.95), (2.95, 1.6), (1.6, 2.95))
ORCHARD_PHASES = ("", "_spring", "_summer")


def orchard_trees(level):
	spots = [(1.0, 1.1), (2.0, 1.1), (1.0, 2.2), (2.0, 2.2), (1.0, 4.0), (2.0, 4.0), (1.0, 5.0), (2.0, 5.0), (4.0, 1.1), (5.0, 1.1), (4.0, 2.2), (5.0, 2.2)]
	if level >= 2:
		spots += [(5.1, 3.2), (3.95, 3.95)]
	if level >= 3:
		spots += [(3.0, 5.3)]
	return sorted((spot for spot in spots if not (spot[0] > 3.6 and spot[1] > 3.9)), key=lambda spot: -(spot[0] + spot[1]))


def fruit_tree(svg, rng, u, v, phase, level):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 30, 13)
	height = 34 + level * 3
	svg.line([(x, y + 2), (x, y - height)], INK, 13)
	svg.line([(x, y + 2), (x, y - height)], "#A56A43", 8.5)
	crown = y - height - 20
	if svg.winter:
		for dx, dy in ((-26, -16), (24, -20), (-10, -34), (12, -32)):
			svg.line([(x, y - height + 4), (x + dx, crown + dy + 14)], INK, 6)
			svg.line([(x, y - height + 4), (x + dx, crown + dy + 14)], "#A56A43", 3)
			snow_blob(svg, x + dx, crown + dy + 12, 9, 5)
		return
	leaf = {"": "#7FA64E", "_spring": "#F7C3D0", "_summer": "#5E9E4C"}[phase]
	size = 25 + level * 2
	for dx, dy, r in ((-18, 4, 0.82), (18, 2, 0.82), (0, -14, 1.0), (0, 8, 0.8)):
		svg.circle(x + dx, crown + dy, size * r + 2.5, tone(leaf, -0.5))
	for dx, dy, r in ((-18, 4, 0.82), (18, 2, 0.82), (0, -14, 1.0), (0, 8, 0.8)):
		svg.circle(x + dx, crown + dy, size * r, leaf)
		svg.circle(x + dx - size * 0.22, crown + dy - size * 0.28, size * r * 0.5, tone(leaf, 0.22))
	if phase == "_spring":
		for _ in range(14):
			svg.circle(x + rng.uniform(-30, 30), crown + rng.uniform(-28, 20), 3.0, "#FFF4F7")
	else:
		fruit = "#E0503F" if phase == "" else "#A8C94C"
		for _ in range(9 if phase == "" else 5):
			fx, fy = x + rng.uniform(-28, 28), crown + rng.uniform(-24, 20)
			svg.circle(fx, fy, 5.0, fruit, tone(fruit, -0.55), 1.4)
			svg.circle(fx - 1.6, fy - 1.8, 1.4, "#FFF4E0")


def basket(svg, u, v):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 16, 7)
	svg.path(f"M{x - 15} {y - 14} L{x - 11} {y + 2} Q{x} {y + 7} {x + 11} {y + 2} L{x + 15} {y - 14} Z", "#C9925F", INK, 2.0)
	for dx, dy in ((-8, -16), (0, -19), (8, -16), (-3, -14), (5, -13)):
		svg.circle(x + dx, y + dy, 5, "#E0503F", "#7E2A26", 1.4)


def beehive(svg, u, v):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 18, 8)
	for i, width in enumerate((34, 30, 24, 14)):
		svg.ellipse(x, y - 8 - i * 11, width / 2, 8, "#E9B84E", "#8A5A2A", 2.0)
	svg.ellipse(x, y - 12, 5, 4, "#3A2233")


def orchard_back(level, winter, phase=""):
	svg = canvas(6, winter)
	rng = seeded(f"orchard_back{level}")
	ground_patch(svg, (3.0, 3.0), 2.74, "#BE9A6C", rng, "#C7A072", 44)
	fence_panels(svg, rng)
	cast_shadow(svg, *SHED, 0.4)
	contact_shadow(svg, *SHED)
	u0, u1, v0, v1 = SHED
	plank_floor(svg, rng, SHED)
	inner_walls(svg, rng, SHED, 116, "#D9C08A", "#7E8F4E", False)
	for u, v in ((5.2, 5.2), (5.2, 4.6), (4.6, 5.25)):
		crate(svg, u - 0.18, v - 0.18, 0.36, 24)
	for u, v in orchard_trees(level):
		fruit_tree(svg, rng, u, v, phase, level)
	for u, v in ((3.45, 1.5), (1.5, 3.3)):
		basket(svg, u, v)
	if level >= 2:
		barrel(svg, 3.5, 4.4, 24, 34, rng)
		box3(svg, 3.35, 3.7, 4.55, 4.9, 0, 44, "#A56A43", INK, 2.0)
		basket(svg, 4.4, 3.4)
	if level >= 3:
		for u in (5.0, 5.45):
			beehive(svg, u, 3.6)
	ground_decor(svg, rng, ((5.7, 3.1), (0.45, 3.05), (3.05, 5.65)), ((0.4, 0.4, "#FFF0D0"), (5.5, 0.35, "#F4A0B0")))
	drifts(svg, ((5.85, 3.0, 30, 9), (3.0, 5.85, 30, 9), (3.05, 3.05, 0, 20)))
	save(svg, path("orchard", level, "back", phase))


def fence_panels(svg, rng):
	from homestead import fence_run
	fence_run(svg, (5.85, 0.2), (5.85, 5.85), rng, 30)
	fence_run(svg, (5.85, 5.85), (0.2, 5.85), rng, 30)


def shed_openings(svg, rng):
	def openings(front, side, width, depth):
		plank_door(svg, front, width / 2 - 0.34, width / 2 + 0.34, DOOR, "#8E6B3E", rng, 15)
		window(svg, side, depth * 0.34, depth * 0.34 + 0.45, 46, 86, rng, shutters="#C8505A", rise=12, lit=0.75)
	return openings


def orchard_front(level, winter):
	svg = canvas(6, winter)
	rng = seeded(f"orchard_front{level}")
	roof = block(svg, rng, SHED, 112 + level * 8, 66 + level * 10, "sage", level, "v", "boards", "#C9925F", shed_openings(svg, rng), 7, 11, 0.16, 0, 0.55)
	if level >= 3:
		u, v = 4.82, 4.82
		x, y = at(u, v, 112 + level * 8 + 66 + level * 10 + 6)
		svg.path(f"M{x - 16} {y} h32 v-28 h-32 Z", "#FBEBD0", INK, 2.2)
		svg.path(f"M{x - 22} {y - 28} L{x} {y - 48} L{x + 22} {y - 28} Z", "#C8505A", INK, 2.2)
		weathervane(svg, x, y - 48)
	x, y = at((SHED[0] + SHED[1]) / 2, SHED[2] - 0.05, 116 + level * 6)
	svg.circle(x, y, 11 + level * 2, "#E0503F", INK, 2.4)
	svg.line([(x, y - 11 - level * 2), (x + 5, y - 20 - level * 2)], "#4E7A3A", 3.4)
	save(svg, path("orchard", level, "front"))


def orchard_walls(level, winter):
	svg = canvas(6, winter)
	rng = seeded(f"orchard_walls{level}")
	walls(svg, rng, *SHED, 112 + level * 8, 1, "boards", "#C9925F")
	shed_openings(svg, rng)(wall_sw(SHED[2], SHED[1]), wall_se(SHED[0], SHED[2]), SHED[1] - SHED[0], SHED[3] - SHED[2])
	plank_stack(svg, rng, 2.6, 3.7, 4.2, 3, 0.11, 3)
	save(svg, path("orchard", level, "walls"))


def orchard_record(level):
	record("orchard", level, 6, SHED, (4.82, SHED[2]), work=ORCHARD_WORK[: 3 + level], fences=ORCHARD_FENCES)


def build_holdings():
	for winter in (False, True):
		for level in (2, 3, 4):
			house_back(level, winter)
			house_front(level, winter)
			house_walls(level, winter)
		for level in (1, 2, 3):
			for name in SHOP_ROOF:
				shop_back(name, level, winter)
				shop_front(name, level, winter)
				shop_walls(name, level, winter)
			mine_back(level, winter)
			mine_front(level, winter)
			mine_walls(level, winter)
			fishing_back(level, winter)
			fishing_front(level, winter)
			fishing_walls(level, winter)
			campfire_back(level, winter)
			campfire_front(level, winter)
			campfire_walls(level, winter)
			for phase in ORCHARD_PHASES if not winter else ("",):
				orchard_back(level, winter, phase)
			orchard_front(level, winter)
			orchard_walls(level, winter)
	for level in (2, 3, 4):
		house_record(level)
	for level in (1, 2, 3):
		for name in SHOP_ROOF:
			shop_record(name, level)
		mine_record(level)
		fishing_record(level)
		campfire_record(level)
		orchard_record(level)
