import math

from svg import Svg, smooth_d, poly_d, ellipse_d
from materials import tone, seeded, lerp, flower, pebble, blades, snow_blob, SHADE

GRASS_BASE = "#F4F4F2"
MIP_BACKING = 0.02
GRASS_DARK = "#CCD1C2"
GRASS_DEEP = "#B6BDAB"
GRASS_LIGHT = "#FFFFFF"
WATER_BASE = "#57A0C2"
WATER_DEEP = "#4A8CB4"
FOAM = "#F4FBFF"
SEA_BASE = "#3C86B4"
SAND_BASE = "#EFD9A4"
SEAMLESS = 256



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
	svg.poly([(-66, -34), (66, -34), (66, 34), (-66, 34)], GRASS_BASE, opacity=MIP_BACKING)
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


def wrapped(draw, x, y, width=SEAMLESS, height=SEAMLESS):
	for dx in (-width, 0, width):
		for dy in (-height, 0, height):
			draw(x + dx, y + dy)


def sheet(fill, width=SEAMLESS, height=SEAMLESS):
	svg = Svg(0, 0, width, height, 1)
	if fill:
		svg.poly([(0, 0), (width, 0), (width, height), (0, height)], fill)
	return svg


def dirt_path(winter=False):
	svg = sheet("#DDBB8C")
	rng = seeded("path")
	for _ in range(28):
		x, y, rx = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.uniform(10, 22)
		color = rng.choice(("#D2AC7C", "#E8CA9C", "#CBA374"))
		wrapped(lambda px, py: svg.ellipse(px, py, rx, rx * 0.45, color, opacity=0.6), x, y)
	for _ in range(240):
		x, y = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS)
		rx, ry, color = rng.uniform(0.9, 2), rng.uniform(0.7, 1.2), rng.choice(("#B98E62", "#F1DAB4", "#A87F58"))
		wrapped(lambda px, py: svg.ellipse(px, py, rx, ry, color, opacity=0.85), x, y)
	for _ in range(26):
		x, y, r = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.uniform(3, 6)
		color = rng.choice(("#E9D9BE", "#D6C3A6"))

		def stone(px, py):
			svg.ellipse(px + 1.2, py + 1.6, r, r * 0.55, "#8E6844", opacity=0.45)
			svg.ellipse(px, py, r, r * 0.6, color, "#A9855F", 1.0)
			svg.ellipse(px - r * 0.25, py - r * 0.2, r * 0.45, r * 0.2, "#FFF4DE")
		wrapped(stone, x, y)
	if winter:
		for _ in range(70):
			x, y, rx = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.uniform(7, 20)
			opacity = rng.uniform(0.45, 0.85)
			wrapped(lambda px, py: svg.ellipse(px, py, rx, rx * 0.42, "#F4F8FF", opacity=opacity), x, y)
	svg.save(f"world/path{'_winter' if winter else ''}.svg")


def water():
	svg = sheet(WATER_BASE)
	rng = seeded("water")
	for _ in range(22):
		x, y, rx = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.uniform(22, 44)
		color = rng.choice((WATER_DEEP, WATER_DEEP, "#69B0CC"))
		wrapped(lambda px, py: svg.glow(px, py, rx, rx * 0.45, color, 0.7), x, y)
	for _ in range(18):
		x, y = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS)
		wrapped(lambda px, py: svg.curve([(px - 9, py), (px, py + 2.6), (px + 9, py)], "#7DBED6", 2.0, 0.8), x, y)
	svg.save("world/water.svg")


def river_wall():
	height = 32
	svg = Svg(0, 0, SEAMLESS, height, 1)
	rng = seeded("river_wall")
	svg.poly([(0, 0), (SEAMLESS, 0), (SEAMLESS, 27), (0, 27)], svg.gradient([(0, "#D29C66"), (1, "#7D5036")]))
	x = 0.0
	ragged = [(0, 27)]
	while x < SEAMLESS - 14:
		x += rng.uniform(8, 14)
		ragged.append((x, rng.uniform(25, 31)))
	svg.poly([(0, 26)] + ragged + [(SEAMLESS, 27), (SEAMLESS, 26)], "#7D5036")
	svg.curve([(i * 32, 15 + (3 if i % 2 else -2)) for i in range(9)], "#6E452F", 1.3, 0.7)
	for _ in range(34):
		x, y, r = rng.uniform(6, SEAMLESS - 6), rng.uniform(9, 22), rng.uniform(2.6, 5.4)
		color = rng.choice(("#C9BBAA", "#AD9F96", "#D6C4A8"))
		svg.ellipse(x, y, r, r * 0.75, color, tone(color, -0.45), 1.0)
		svg.ellipse(x - r * 0.3, y - r * 0.3, r * 0.4, r * 0.22, tone(color, 0.45))
	for _ in range(14):
		x = rng.uniform(6, SEAMLESS - 6)
		svg.curve([(x, 1), (x + rng.uniform(-3, 3), 9), (x + rng.uniform(-4, 4), 18)], "#4E3226", 1.2, 0.8)
	svg.line([(px, py) for px, py in ragged] + [(SEAMLESS, 27)], "#3F2A2A", 1.6, 0.6)
	svg.save("world/river_wall.svg")


def shore_fringe():
	height = 24
	svg = Svg(0, 0, SEAMLESS, height, 1.5)
	rng = seeded("fringe")
	edge = [(0, 12.0)]
	x = 0.0
	while x < SEAMLESS - 12:
		x += rng.uniform(4, 9)
		edge.append((x, rng.uniform(9.0, 16.0)))
	edge.append((SEAMLESS, 12.0))
	svg.poly([(x, y + 3) for x, y in edge] + [(SEAMLESS, 8), (0, 8)], SHADE, opacity=0.25)
	svg.poly([(0, 5), (SEAMLESS, 5)] + edge[::-1], GRASS_BASE)
	svg.line(edge, GRASS_DEEP, 1.6)
	for i in range(1, len(edge) - 1, 3):
		x, y = edge[i]
		blades(svg, x, min(y, 13), "#DADDD2", rng, 9, 3)
	svg.save("world/shore_fringe.svg")


def rock_soft():
	svg = sheet("#F1EEEC")
	rng = seeded("rock_soft")
	for _ in range(30):
		x, y, rx = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.uniform(16, 38)
		color = rng.choice(("#D9D2D6", "#D9D2D6", "#FFFFFF"))
		wrapped(lambda px, py: svg.glow(px, py, rx, rx * 0.5, color, 0.4), x, y)
	for _ in range(26):
		x, y = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS)
		length, lean = rng.uniform(7, 17), rng.uniform(-4, 4)

		def crack(px, py):
			svg.line([(px, py), (px + lean * 0.5, py + length * 0.5), (px + lean, py + length)], "#BDB2BC", 1.3, 0.8)
			svg.line([(px + 2, py), (px + lean * 0.5 + 2, py + length * 0.5), (px + lean + 2, py + length)], "#FFFFFF", 1.0, 0.8)
		wrapped(crack, x, y)
	for _ in range(260):
		x, y = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS)
		r, color = rng.uniform(0.7, 1.5), rng.choice(("#C6BCC4", "#FFFFFF", "#D6CDCB"))
		wrapped(lambda px, py: svg.ellipse(px, py, r, r * 0.75, color), x, y)
	svg.save("world/rock_face.svg")


def boulder(svg, x, y, radius, winter):
	svg.ellipse(x + radius * 0.3, y + 1, radius * 1.25, radius * 0.42, SHADE, opacity=0.28)
	top = [(x - radius, y - radius * 0.25), (x - radius * 0.65, y - radius * 0.95), (x + radius * 0.15, y - radius * 1.18), (x + radius * 0.85, y - radius * 0.7), (x + radius, y - radius * 0.1), (x + radius * 0.4, y + radius * 0.2), (x - radius * 0.55, y + radius * 0.18)]
	svg.poly(top, "#AC9C9E", "#55465E", 1.4)
	svg.poly([top[0], top[1], top[2], (x - radius * 0.05, y - radius * 0.55)], "#D3C2B2")
	svg.poly([(x + radius * 0.25, y - radius * 0.45), top[3], top[4], top[5]], "#7E6F89")
	if winter:
		snow_blob(svg, x, y - radius * 0.85, radius * 0.75, radius * 0.38)


def scree(winter=False):
	svg = Svg(0, 0, 384, 48, 1.5)
	rng = seeded("scree")
	for x, y, r in ((48, 38, 13), (32, 42, 6), (62, 42, 4)):
		boulder(svg, x, y, r, winter)
	for index in (1, 2):
		for _ in range(11):
			x = index * 96 + 48 + rng.uniform(-34, 34)
			y = 34 + rng.uniform(-6, 8)
			boulder(svg, x, y, rng.uniform(2.2, 5.0), winter and rng.random() < 0.5)
	cx = 336
	for dx, dy in ((-16, -2), (0, 3), (15, -1)):
		grass_tuft(svg, cx + dx, 36 + dy, rng, 13)
	svg.save(f"world/mountain_scree{'_winter' if winter else ''}.svg")


def ledges():
	svg = Svg(0, 0, 192, 64, 1.5)
	for row, (top, edge, drip) in enumerate((("#93BF6A", "#55804C", "#7FAA5C"), ("#F4F8FF", "#8FA3C4", "#C9DAF0"))):
		for index in range(2):
			rng = seeded(f"ledge{index}")
			x, y = index * 96 + 48, row * 32 + 14
			half = 34 - index * 9
			shape = [(x - half, y), (x - half * 0.55, y - 5), (x + half * 0.1, y - 7), (x + half * 0.7, y - 4), (x + half, y + 1), (x + half * 0.55, y + 5), (x + half * 0.3, y + 3), (x + half * 0.05, y + 9), (x - half * 0.3, y + 4), (x - half * 0.55, y + 7), (x - half * 0.75, y + 3)]
			svg.blob([(px + 2, py + 5) for px, py in shape], "#4E3F58", opacity=0.3, tension=0.6)
			svg.blob(shape, top, edge, 1.4, tension=0.6)
			svg.curve([(x - half * 0.6, y - 2), (x, y - 4), (x + half * 0.55, y - 1)], drip, 2.6)
			if row == 0:
				blades(svg, x - half * 0.3, y, "#86B45E", rng, 9, 3)
				blades(svg, x + half * 0.35, y + 1, "#74A254", rng, 7, 3)
	svg.save("world/mountain_ledges.svg")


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


def sea():
	svg = sheet(SEA_BASE)
	rng = seeded("sea")
	for _ in range(20):
		x, y, rx = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.uniform(26, 52)
		color = rng.choice(("#2F729F", "#2F729F", "#4C9BC4"))
		wrapped(lambda px, py: svg.glow(px, py, rx, rx * 0.4, color, 0.75), x, y)
	for _ in range(16):
		x, y, half = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.uniform(10, 20)
		wrapped(lambda px, py: svg.curve([(px - half, py + 2), (px - half * 0.4, py - 2), (px + half * 0.3, py + 1), (px + half, py - 2)], "#7FC0DA", 2.4, 0.75), x, y)
	svg.save("world/sea.svg")


def beach():
	svg = sheet(SAND_BASE)
	rng = seeded("beach")
	for _ in range(24):
		x, y, rx = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.uniform(18, 40)
		color = rng.choice(("#E4C98E", "#F8E8BC"))
		wrapped(lambda px, py: svg.glow(px, py, rx, rx * 0.45, color, 0.7), x, y)
	for _ in range(260):
		x, y, color = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.choice(("#C9A870", "#FFF4D6", "#D6B880"))
		radius = rng.uniform(0.7, 1.5)
		wrapped(lambda px, py: svg.ellipse(px, py, radius * 1.3, radius, color), x, y)
	for _ in range(9):
		x, y = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS)
		color = rng.choice(("#F4B6A8", "#FFF1E0", "#D9C2D8"))

		def shell(px, py):
			svg.ellipse(px + 1, py + 2, 4.5, 2.4, "#9C7E52", opacity=0.35)
			svg.path(f"M{px - 4.5} {py + 1} Q{px} {py - 6} {px + 4.5} {py + 1} Q{px} {py + 3.5} {px - 4.5} {py + 1} Z", color, "#A9855F", 1.0)
			svg.line([(px, py - 2), (px, py + 2)], "#A9855F", 0.8)
		wrapped(shell, x, y)
	svg.save("world/beach.svg")


def surf():
	svg = Svg(0, 0, SEAMLESS, 32, 1)
	step = SEAMLESS / 8

	def scallop(base, reach):
		d = f"M0 {base}"
		for i in range(8):
			d += f" Q{(i + 0.5) * step} {base + (reach if i % 2 else reach * 0.45)} {(i + 1) * step} {base}"
		return d

	svg.path(scallop(12, -5) + f" L{SEAMLESS} 2 L0 2 Z", "#C9A870", opacity=0.55)
	svg.path(scallop(12, 9) + f" L{SEAMLESS} 7 L0 7 Z", FOAM, opacity=0.92)
	svg.path(scallop(22, 8), "none", FOAM, 2.6, 0.7)
	svg.path(scallop(28, 4), "none", "#9ED6E6", 2.0, 0.55)
	svg.save("world/surf.svg")


def build_terrain():
	rock_soft()
	sea()
	beach()
	surf()
	ledges()
	water()
	river_wall()
	shore_fringe()
	ripples()
	for winter in (False, True):
		scree(winter)
		dirt_path(winter)
	ground_tile("ground", 2, 1, 1)
	ground_tile("ground_tufts", 4, 2, 0)
	ground_tile("ground_clover", 1, 2, 5)
	patches()
	decor()
