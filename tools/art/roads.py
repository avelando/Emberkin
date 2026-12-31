from materials import seeded, tone
from svg import Svg
from terrain import SEAMLESS, sheet, wrapped

KERB_LENGTH = 170
KERB_WIDTH = 15
KERB_SCALE = 2
MORTAR = "#93837A"
COBBLES = ("#CDBDA8", "#C0B1A2", "#D8C9B1", "#B8AAA4", "#C9B59E")
ASPHALT = "#8B808E"
ASPHALT_PATCHES = ("#837886", "#948996", "#8F8290")
ASPHALT_GRAIN = ("#6E6475", "#A99DA8", "#BFB2B4", "#776C7E")
KERB_CREAM = ("#EBDFC6", "#E2D2B6", "#F1E7D2")
KERB_STONE = ("#D3C4AC", "#C3B4A4", "#DCCDB4")
SNOW = "#F4F8FF"
COBBLE_ROW = 16


def snow_patches(svg, rng, count, radius):
	for _ in range(count):
		x, y, rx = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.uniform(*radius)
		opacity = rng.uniform(0.45, 0.85)
		wrapped(lambda px, py: svg.ellipse(px, py, rx, rx * 0.42, SNOW, opacity=opacity), x, y)


def stone_road(winter=False):
	svg = sheet(MORTAR)
	rng = seeded("road_stone")
	for row in range(SEAMLESS // COBBLE_ROW):
		widths = []
		while sum(widths) < SEAMLESS - 34:
			widths.append(rng.randint(19, 30))
		widths.append(SEAMLESS - sum(widths))
		x = rng.uniform(0, 24)
		y = row * COBBLE_ROW + COBBLE_ROW / 2
		for width in widths:
			color = rng.choice(COBBLES)
			half, lift = width / 2 - 1.4, rng.uniform(-0.8, 0.8)

			def cobble(px, py, half=half, color=color):
				svg.ellipse(px + 0.8, py + 1.6, half, 6.4, "#6B5C58", opacity=0.55)
				svg.ellipse(px, py, half, 6.3, color)
				svg.ellipse(px - half * 0.18, py - 2.1, half * 0.6, 2.4, tone(color, 0.3), opacity=0.8)

			wrapped(cobble, (x + width / 2) % SEAMLESS, y + lift)
			x += width
	if winter:
		snow_patches(svg, rng, 80, (6, 18))
	svg.save(f"world/road_stone{'_winter' if winter else ''}.svg")


def asphalt_road(winter=False):
	svg = sheet(ASPHALT)
	rng = seeded("road_asphalt")
	for _ in range(30):
		x, y, rx = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS), rng.uniform(14, 34)
		color = rng.choice(ASPHALT_PATCHES)
		wrapped(lambda px, py: svg.glow(px, py, rx, rx * 0.45, color, 0.9), x, y)
	for _ in range(420):
		x, y = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS)
		rx, color = rng.uniform(0.8, 1.9), rng.choice(ASPHALT_GRAIN)
		wrapped(lambda px, py: svg.ellipse(px, py, rx, rx * 0.6, color, opacity=0.8), x, y)
	for _ in range(7):
		x, y = rng.uniform(0, SEAMLESS), rng.uniform(0, SEAMLESS)
		bend, reach = rng.uniform(-4, 4), rng.uniform(9, 16)
		wrapped(lambda px, py: svg.curve([(px - reach, py), (px, py + bend), (px + reach, py + bend * 0.4)], "#6B6173", 1.3, 0.7), x, y)
	if winter:
		snow_patches(svg, rng, 60, (7, 20))
	svg.save(f"world/road_asphalt{'_winter' if winter else ''}.svg")


def kerb(name, colors, gap, block, winter):
	svg = Svg(0, 0, KERB_LENGTH, KERB_WIDTH, KERB_SCALE)
	rng = seeded(f"kerb_{name}")
	svg.poly([(0, 8), (KERB_LENGTH, 8), (KERB_LENGTH, 14.5), (0, 14.5)], "#4C4054", opacity=0.22)
	count = KERB_LENGTH // block
	step = KERB_LENGTH / count
	for index in range(count):
		color = rng.choice(colors)
		left = index * step + gap / 2
		right = left + step - gap
		lift = rng.uniform(-0.4, 0.4)
		top, low = 3.4 + lift, 10.6 + lift
		body = f"M{left:.2f} {top + 2} Q{left:.2f} {top} {left + 2:.2f} {top} L{right - 2:.2f} {top} Q{right:.2f} {top} {right:.2f} {top + 2} L{right:.2f} {low - 2} Q{right:.2f} {low} {right - 2:.2f} {low} L{left + 2:.2f} {low} Q{left:.2f} {low} {left:.2f} {low - 2} Z"
		svg.path(body, color, "#7C6A66", 1.0)
		svg.line([(left + 2, top + 1.5), (right - 2, top + 1.5)], tone(color, 0.45), 1.4)
		svg.line([(left + 2, low - 1.3), (right - 2, low - 1.3)], tone(color, -0.22), 1.4)
	if winter:
		for index in range(count):
			x = index * step + rng.uniform(4, step - 4)
			svg.ellipse(x, 3.8, rng.uniform(3, step * 0.45), rng.uniform(1.8, 3), SNOW)
	svg.save(f"world/road_kerb_{name}{'_winter' if winter else ''}.svg")


def build_roads():
	for winter in (False, True):
		stone_road(winter)
		asphalt_road(winter)
		kerb("stone", KERB_STONE, 1.6, 17, winter)
		kerb("asphalt", KERB_CREAM, 2.4, 24, winter)
