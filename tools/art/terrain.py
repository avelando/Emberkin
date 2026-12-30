import math

from svg import Svg, smooth_d, poly_d, ellipse_d
from materials import tone, seeded, lerp, flower, pebble, blades, crag, SHADE

GRASS_BASE = "#F4F4F2"
GRASS_DARK = "#CCD1C2"
GRASS_DEEP = "#B6BDAB"
GRASS_LIGHT = "#FFFFFF"
WATER_BASE = "#57A0C2"
WATER_DEEP = "#4A8CB4"
WATER_SHALLOW = "#8FD0D2"
FOAM = "#F4FBFF"
EARTH_LIT = ("#D29C66", "#945F3E")
EARTH_SHADE = ("#A8754D", "#684331")
WALL_HEIGHT = 21.0

CORNERS = ((0.0, -32.0), (64.0, 0.0), (0.0, 32.0), (-64.0, 0.0))
EDGES = ((0, 1), (1, 2), (2, 3), (3, 0))
CORNER_NEIGHBOURS = ((3, 1), (0, 2), (1, 3), (2, 0))
FAR_EDGES = (0, 3)
ATLAS_COLUMNS = 6
ATLAS_CELL = (136, 88)
ATLAS_CENTRE = (68, 36)


def diamond(grow=0.0):
	return [(0, -32 - grow / 2), (64 + grow, 0), (0, 32 + grow / 2), (-64 - grow, 0)]


def tile_canvas():
	return Svg(-66, -34, 132, 68, 2)


def inside(rng, margin):
	while True:
		x, y = rng.uniform(-60, 60), rng.uniform(-28, 28)
		if abs(x) / 64 + abs(y) / 32 < 1.0 - margin:
			return x, y


def grass_tuft(svg, x, y, rng, height=8.0):
	svg.ellipse(x + 2, y + 0.5, 9, 3, GRASS_DEEP, opacity=0.55)
	for i in range(5):
		lean = (i - 2) * 2.8 + rng.uniform(-1, 1)
		tall = height * rng.uniform(0.7, 1.15) * (1 - abs(i - 2) * 0.12)
		base = x + (i - 2) * 1.4
		color = GRASS_LIGHT if i in (1, 2) else GRASS_DARK
		svg.path(f"M{base - 1.6:.2f} {y:.2f} Q{base + lean * 0.3:.2f} {y - tall * 0.65:.2f} {base + lean:.2f} {y - tall:.2f} Q{base + lean * 0.3 + 1.4:.2f} {y - tall * 0.4:.2f} {base + 1.8:.2f} {y:.2f} Z", color, GRASS_DEEP, 0.9)


def ground_tile(name, tufts, mounds, clovers):
	svg = tile_canvas()
	rng = seeded(name)
	svg.poly(diamond(1.2), GRASS_BASE)
	for _ in range(mounds):
		x, y = inside(rng, 0.45)
		rx = rng.uniform(11, 19)
		svg.ellipse(x + 2, y + 2.5, rx, rx * 0.42, GRASS_DARK, opacity=0.4)
		svg.ellipse(x - 1, y - 0.5, rx * 0.9, rx * 0.36, GRASS_LIGHT, opacity=0.6)
		svg.ellipse(x + 0.5, y + 1, rx * 0.8, rx * 0.3, GRASS_BASE)
	for _ in range(26):
		x, y = inside(rng, 0.14)
		svg.line([(x, y), (x + rng.uniform(-1.5, 1.5), y - rng.uniform(2, 4))], rng.choice((GRASS_DARK, GRASS_DARK, GRASS_LIGHT)), 1.4)
	for _ in range(clovers):
		x, y = inside(rng, 0.3)
		for dx, dy in ((-2.6, 0), (2.6, 0), (0, -2.4)):
			svg.ellipse(x + dx, y + dy, 2.7, 1.9, GRASS_DARK)
	placed = []
	while len(placed) < tufts:
		x, y = inside(rng, 0.24)
		if all(math.hypot(x - a, (y - b) * 2) > 26 for a, b in placed):
			placed.append((x, y))
	for x, y in sorted(placed, key=lambda p: p[1]):
		grass_tuft(svg, x, y + 3, rng)
	svg.save(f"world/{name}.svg")


def patches():
	svg = Svg(0, 0, 320, 80, 1)
	for index, color in enumerate(("#7F9270", "#FFFFFF")):
		rng = seeded(f"patch{index}")
		cx = 80 + index * 160
		for _ in range(11):
			x, y = cx + rng.uniform(-38, 38), 40 + rng.uniform(-13, 13)
			rx = rng.uniform(22, 40)
			svg.glow(x, y, rx, rx * 0.45, color, 0.06 if index == 0 else 0.16)
	svg.save("world/ground_patch.svg")


def decor():
	svg = Svg(0, 0, 256, 40, 2)
	rng = seeded("decor")
	for index, petal in enumerate(("#FFF6E0", "#F6A9B8", "#FFD45E")):
		cx = 32 + index * 64
		for dx, dy in ((-13, 2), (2, -5), (13, 5)):
			x, y = cx + dx, 26 + dy
			svg.ellipse(x + 1.5, y + 1, 6, 2.2, SHADE, opacity=0.2)
			blades(svg, x, y, "#6FA852", rng, 8, 3)
			flower(svg, x, y - 8, petal, 3.4)
	for x, y, r, color in ((211, 27, 8, "#C2B8B0"), (225, 32, 5.5, "#AFA5A8"), (232, 24, 4, "#D3C8BA")):
		pebble(svg, x, y, r, color, rng)
	svg.save("world/decor.svg")


def dirt_path():
	svg = tile_canvas()
	rng = seeded("path")
	svg.poly(diamond(1.2), "#DDBB8C")
	for _ in range(7):
		x, y = inside(rng, 0.35)
		rx = rng.uniform(10, 20)
		svg.ellipse(x, y, rx, rx * 0.42, rng.choice(("#D2AC7C", "#E8CA9C", "#CBA374")), opacity=0.6)
	for _ in range(55):
		x, y = inside(rng, 0.08)
		svg.ellipse(x, y, rng.uniform(0.9, 2), rng.uniform(0.7, 1.2), rng.choice(("#B98E62", "#F1DAB4", "#A87F58")), opacity=0.85)
	for _ in range(6):
		x, y = inside(rng, 0.28)
		r = rng.uniform(3, 6)
		svg.ellipse(x + 1.2, y + 1.6, r, r * 0.55, "#8E6844", opacity=0.45)
		svg.ellipse(x, y, r, r * 0.6, rng.choice(("#E9D9BE", "#D6C3A6")), "#A9855F", 1.0)
		svg.ellipse(x - r * 0.25, y - r * 0.2, r * 0.45, r * 0.2, "#FFF4DE")
	svg.save("world/path.svg")


def water():
	svg = tile_canvas()
	rng = seeded("water")
	svg.poly(diamond(1.2), WATER_BASE)
	for _ in range(5):
		x, y = inside(rng, 0.5)
		rx = rng.uniform(16, 26)
		svg.glow(x, y, rx, rx * 0.45, WATER_DEEP, 0.75)
	for _ in range(3):
		x, y = inside(rng, 0.35)
		svg.curve([(x - 8, y), (x, y + 2.4), (x + 8, y)], "#79BAD3", 2.0, 0.8)
	svg.save("world/water.svg")


def ripples():
	svg = Svg(0, 0, 192, 40, 2)
	for index in range(2):
		rng = seeded(f"ripple{index}")
		cx = 48 + index * 96
		for dx, dy, width in ((-18, -5, 20), (10, 6, 24), (14, -9, 12)):
			x, y = cx + dx + rng.uniform(-4, 4), 20 + dy + rng.uniform(-2, 2)
			svg.curve([(x - width / 2, y), (x - width / 6, y + 3), (x + width / 6, y + 1), (x + width / 2, y - 2)], FOAM, 2.2, 0.85)
		for dx, dy in ((-6, 9), (26, -1)):
			x, y = cx + dx, 20 + dy
			svg.line([(x - 2.5, y), (x + 2.5, y)], "#FFFFFF", 1.4, 0.8)
	svg.save("world/water_ripple.svg")


def mix_point(a, b, t):
	return (lerp(a[0], b[0], t), lerp(a[1], b[1], t))


def shifted(points, dy):
	return [(x, y + dy) for x, y in points]


def along(start, end, count):
	return [mix_point(start, end, i / count) for i in range(count + 1)]


def earth_wall(svg, line, drops, colors, rng):
	bottom = []
	for i, ((x, y), drop) in enumerate(zip(line, drops)):
		jitter = 0 if i in (0, len(line) - 1) else rng.uniform(-2.2, 2.2)
		bottom.append((x, y + drop + jitter))
	shallow = line + [(x, y + 9) for x, y in reversed(bottom)]
	svg.poly(shallow, WATER_SHALLOW, opacity=0.4)
	svg.poly(line + [(x, y + 4) for x, y in reversed(bottom)], WATER_SHALLOW, opacity=0.55)
	svg.poly(line + bottom[::-1], svg.gradient([(0, colors[0]), (1, colors[1])]))
	strata = [(x, y + drop * 0.55) for (x, y), drop in zip(line, drops)]
	svg.curve(strata, tone(colors[1], -0.2), 1.3, 0.7)
	for i in range(1, len(line) - 1):
		if drops[i] < 6:
			continue
		x, y = line[i]
		x += rng.uniform(-3, 3)
		if rng.random() < 0.75:
			r = rng.uniform(3.2, 5.6)
			cy = y + drops[i] * rng.uniform(0.45, 0.72)
			color = tone(rng.choice(("#C9BBAA", "#AD9F96", "#D6C4A8")), -0.2 if colors == EARTH_SHADE else 0.0)
			svg.ellipse(x, cy, r, r * 0.75, color, tone(color, -0.45), 1.0)
			svg.ellipse(x - r * 0.3, cy - r * 0.3, r * 0.4, r * 0.22, tone(color, 0.45))
		else:
			svg.curve([(x, y + 2), (x + rng.uniform(-3, 3), y + drops[i] * 0.45), (x + rng.uniform(-4, 4), y + drops[i] * 0.8)], "#4E3226", 1.2, 0.8)
	svg.line(bottom, "#3F2A2A", 1.8, 0.75)
	svg.curve([(x, y + 2.2 + (0 if i % 2 else 1.4)) for i, (x, y) in enumerate(bottom)], FOAM, 1.8, 0.8)


def near_water(svg, line, rng):
	svg.poly(line + shifted(line, -11)[::-1], WATER_SHALLOW, opacity=0.4)
	svg.poly(line + shifted(line, -6)[::-1], WATER_SHALLOW, opacity=0.55)
	svg.curve([(x, y - 6.5 - (1.3 if i % 2 else 0)) for i, (x, y) in enumerate(line)], FOAM, 1.8, 0.85)
	svg.line(shifted(line, -2.5), "#5A4634", 3.4, 0.8)


def fringe(svg, line, direction, rng, tufts=True):
	outer = []
	for i, (x, y) in enumerate(line):
		reach = 0.0 if i in (0, len(line) - 1) else (rng.uniform(3.0, 5.0) if i % 2 else rng.uniform(0.5, 2.0))
		outer.append((x, y + direction * reach))
	if direction > 0:
		svg.poly(line + shifted(outer, 3.0)[::-1], SHADE, opacity=0.28)
	svg.poly(shifted(line, -direction * 1.5) + outer[::-1], GRASS_BASE)
	svg.line(outer, GRASS_DEEP, 1.6)
	if tufts:
		for i in range(2, len(line) - 1, 3):
			x, y = line[i]
			blades(svg, x + rng.uniform(-3, 3), y + (0 if direction > 0 else -2), "#DADDD2", rng, 7, 3)


def corner_curve(index, reach, count=8):
	corner = CORNERS[index]
	first, second = CORNER_NEIGHBOURS[index]
	a = mix_point(corner, CORNERS[first], reach)
	b = mix_point(corner, CORNERS[second], reach)
	return [
		(
			(1 - t) ** 2 * a[0] + 2 * t * (1 - t) * corner[0] + t * t * b[0],
			(1 - t) ** 2 * a[1] + 2 * t * (1 - t) * corner[1] + t * t * b[1],
		)
		for t in (i / count for i in range(count + 1))
	]


def corner_drops(index, height, count):
	if index == 0:
		return [height] * (count + 1)
	if index == 1:
		return [height * (1 - i / count) for i in range(count + 1)]
	if index == 3:
		return [height * (i / count) for i in range(count + 1)]
	return [0.0] * (count + 1)


def corner_earth(svg, index, reach, height, rng):
	curve = corner_curve(index, reach)
	if index == 0:
		earth_wall(svg, curve, corner_drops(index, height, 8), EARTH_LIT, rng)
	elif index == 1:
		earth_wall(svg, curve, corner_drops(index, height, 8), EARTH_LIT, rng)
	elif index == 3:
		earth_wall(svg, curve, corner_drops(index, height, 8), EARTH_SHADE, rng)
	else:
		near_water(svg, curve, rng)


def corner_grass(svg, index, reach, rng):
	curve = corner_curve(index, reach)
	corner = CORNERS[index]
	overshoot = (corner[0] * 1.02, corner[1] * 1.04)
	svg.poly([overshoot] + curve, GRASS_BASE)
	fringe(svg, curve, -1 if index == 2 else 1, rng, False)


def earth_piece(svg, piece, rng):
	if piece < 4:
		start, end = (CORNERS[i] for i in EDGES[piece])
		if piece == 3:
			start, end = end, start
		line = along(start, end, 9)
		if piece in FAR_EDGES:
			earth_wall(svg, line, [WALL_HEIGHT] * 10, EARTH_LIT if piece == 0 else EARTH_SHADE, rng)
		else:
			near_water(svg, line, rng)
	elif piece < 8:
		corner_earth(svg, piece - 4, 0.46, WALL_HEIGHT, rng)
	elif piece - 8 in (1, 3):
		corner_earth(svg, piece - 8, 0.14, WALL_HEIGHT, rng)


def grass_piece(svg, piece, rng):
	if piece < 4:
		start, end = (CORNERS[i] for i in EDGES[piece])
		fringe(svg, along(start, end, 10), 1 if piece in FAR_EDGES else -1, rng)
	elif piece < 8:
		corner_grass(svg, piece - 4, 0.46, rng)
	else:
		corner_grass(svg, piece - 8, 0.14, rng)


def river_atlas():
	width, height = ATLAS_CELL
	svg = Svg(0, 0, width * ATLAS_COLUMNS, height * 4, 1.5)
	for row_offset, draw, name in ((0, earth_piece, "earth"), (2, grass_piece, "grass")):
		for piece in range(12):
			column, row = piece % ATLAS_COLUMNS, piece // ATLAS_COLUMNS + row_offset
			svg.clip(poly_d([(column * width, row * height), ((column + 1) * width, row * height), ((column + 1) * width, (row + 1) * height), (column * width, (row + 1) * height)]))
			svg.group(f"translate({column * width + ATLAS_CENTRE[0]} {row * height + ATLAS_CENTRE[1]})")
			draw(svg, piece, seeded(f"river{name}{piece}"))
			svg.end()
			svg.end()
	svg.save("world/river.svg")


ROCK_TILE = 256


def rock_face():
	svg = Svg(0, 0, ROCK_TILE, ROCK_TILE, 1)
	rng = seeded("rock_face")
	svg.poly([(0, 0), (ROCK_TILE, 0), (ROCK_TILE, ROCK_TILE), (0, ROCK_TILE)], "#D6D0CF")

	def wrapped(draw, x, y):
		for dx in (-ROCK_TILE, 0, ROCK_TILE):
			for dy in (-ROCK_TILE, 0, ROCK_TILE):
				draw(x + dx, y + dy)
	for row in range(8):
		x = rng.uniform(0, 40)
		limit = x + ROCK_TILE - 12
		while x < limit:
			w, h = rng.uniform(30, 58), rng.uniform(17, 27)
			y = row * 32 + rng.uniform(-6, 6)
			shape = [(0, h * 0.3), (w * 0.2, 0), (w * 0.75, h * 0.06), (w, h * 0.45), (w * 0.82, h), (w * 0.22, h * 0.9)]
			color = rng.choice(("#FFFFFF", "#F6F1EA", "#E2DCDA", "#D8D0D2"))

			def stone(px, py, shape=shape, color=color):
				points = [(px + a, py + b) for a, b in shape]
				svg.poly([(a + 2, b + 3.5) for a, b in points], "#7E7084", opacity=0.85)
				svg.poly(points, color)
				svg.line([points[0], points[1], points[2]], "#FFFFFF", 2.2)
				svg.line([points[3], points[4], points[5]], "#A99CA6", 1.8, 0.8)
			wrapped(stone, x, y)
			x += w + rng.uniform(3, 12)
	for _ in range(16):
		x, y = rng.uniform(0, ROCK_TILE), rng.uniform(0, ROCK_TILE)
		steps = [(0, 0)]
		for _ in range(3):
			steps.append((steps[-1][0] + rng.uniform(-9, 9), steps[-1][1] + rng.uniform(6, 13)))
		wrapped(lambda px, py, steps=steps: svg.line([(px + a, py + b) for a, b in steps], "#8E8090", 1.6, 0.8), x, y)
	for _ in range(220):
		x, y = rng.uniform(0, ROCK_TILE), rng.uniform(0, ROCK_TILE)
		r, color = rng.uniform(0.8, 2.1), rng.choice(("#AFA4AC", "#FFFFFF", "#C4BAB8"))
		wrapped(lambda px, py, r=r, color=color: svg.ellipse(px, py, r, r * 0.75, color), x, y)
	svg.save("world/rock_face.svg")


def boulder(svg, x, y, radius):
	svg.ellipse(x + radius * 0.3, y + 1, radius * 1.25, radius * 0.42, SHADE, opacity=0.3)
	top = [(x - radius, y - radius * 0.25), (x - radius * 0.65, y - radius * 0.95), (x + radius * 0.15, y - radius * 1.18), (x + radius * 0.85, y - radius * 0.7), (x + radius, y - radius * 0.1), (x + radius * 0.4, y + radius * 0.2), (x - radius * 0.55, y + radius * 0.18)]
	svg.poly(top, "#A99C9C", "#4E4050", 1.6)
	svg.poly([top[0], top[1], top[2], (x - radius * 0.05, y - radius * 0.55)], "#D5C9BC")
	svg.poly([top[2], top[3], top[4], (x + radius * 0.25, y - radius * 0.45), (x - radius * 0.05, y - radius * 0.55)], "#B9ACA6")
	svg.poly([(x + radius * 0.25, y - radius * 0.45), top[4], top[5]], "#7C6E80")
	svg.line([top[1], top[2]], "#F2EADF", 1.4)


def mountain_props():
	svg = Svg(0, 0, 320, 48, 2)
	rng = seeded("mountain_props")
	for index, pieces in enumerate((((30, 40, 17),), ((24, 38, 12), (44, 42, 8)), ((20, 42, 7), (34, 37, 10), (48, 43, 6)))):
		for x, y, r in pieces:
			boulder(svg, x + index * 64, y, r)
	for index in range(2):
		cx = 224 + index * 64
		for dx, dy in ((-16, -2), (0, 3), (15, -1)):
			grass_tuft(svg, cx + dx, 36 + dy, rng, 13)
	svg.save("world/mountain_props.svg")


def crags():
	svg = Svg(0, 0, 384, 224, 1.5)
	for row, cap in enumerate(("grass", "snow")):
		for index, (width, height, capped) in enumerate(((58, 70, True), (74, 56, False), (48, 86, False), (82, 64, True))):
			rng = seeded(f"crag{index}")
			x, y = index * 96 + 48, row * 112 + 94
			svg.ellipse(x + 8, y + 1, width * 0.56, width * 0.16, SHADE, opacity=0.25)
			crag(svg, x, y, width, height, rng, cap if capped or cap == "snow" else None)
			crag(svg, x - width * 0.32, y + 3, width * 0.4, height * 0.34, rng, cap if cap == "snow" else None)
			crag(svg, x + width * 0.34, y + 4, width * 0.36, height * 0.28, rng)
	svg.save("world/mountain_crags.svg")


def build_terrain():
	crags()
	rock_face()
	mountain_props()
	ground_tile("ground", 2, 1, 1)
	ground_tile("ground_tufts", 4, 2, 0)
	ground_tile("ground_clover", 1, 2, 5)
	patches()
	decor()
	dirt_path()
	water()
	ripples()
	river_atlas()
