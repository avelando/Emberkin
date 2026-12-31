import math

from svg import smooth_d
from iso import Building, at
from materials import tone, seeded, ground_patch, shadow_dot, snow_blob, leaves

KINDS = ("branches", "loose_stone", "ore_vein")
STATES = ("full", "partial", "empty")
RIM = "#FFE7A8"
BARK = "#A9704C"
STICK_END = "#EBC08C"
INK = "#4A2A2C"
ROCK = "#C9BCB4"
ORE_ROCK = "#776C80"
ORE = "#F08A3C"
ORE_LIGHT = "#FFD08A"


def clearing(svg, rng, ready):
	ground_patch(svg, (0.5, 0.5), 0.44, "#C3A070", rng, "#D3B483", 18)
	if not ready:
		return
	x, y = at(0.5, 0.5)
	svg.ellipse(x, y, 50, 25, "none", RIM, 3.2, 0.9)
	svg.glow(x, y, 56, 30, RIM, 0.35)


def glint(svg, x, y, size):
	k = size * 0.24
	d = f"M{x} {y - size} Q{x + k} {y - k} {x + size} {y} Q{x + k} {y + k} {x} {y + size} Q{x - k} {y + k} {x - size} {y} Q{x - k} {y - k} {x} {y - size} Z"
	svg.path(d, "#FFFBE6", "#B5752A", 1.6)


def stick(svg, x0, y0, x1, y1, width):
	svg.line([(x0, y0), (x1, y1)], INK, width + 4)
	svg.line([(x0, y0), (x1, y1)], BARK, width)
	svg.line([(x0, y0 - width * 0.25), (x1, y1 - width * 0.25)], "#D39C6E", width * 0.3)
	mx, my = (x0 + x1) / 2, (y0 + y1) / 2
	svg.line([(mx, my), (mx + (y1 - y0) * 0.22 + 6, my - 11)], INK, width * 0.55 + 3)
	svg.line([(mx, my), (mx + (y1 - y0) * 0.22 + 6, my - 11)], BARK, width * 0.55)
	svg.circle(x0, y0, width * 0.55, STICK_END, INK, 1.6)


def branches(svg, rng, state):
	cx, cy = at(0.5, 0.5)
	if state == "full":
		shadow_dot(svg, cx - 6, cy + 4, 34, 15)
		for x0, y0, x1, y1, w in (
			(-36, -4, 26, -24, 9), (-28, -20, 34, 0, 9), (-34, 10, 30, -6, 10),
			(-12, -30, 14, 10, 8), (-30, -12, 24, 14, 9), (4, -34, -20, 6, 8),
		):
			stick(svg, cx + x0, cy + y0, cx + x1, cy + y1, w)
		for dx, dy in ((22, -26), (-18, -28), (30, 4)):
			leaves(svg, cx + dx, cy + dy, 9, "#6FAE5A", rng)
	elif state == "partial":
		shadow_dot(svg, cx - 4, cy + 4, 26, 11)
		for x0, y0, x1, y1, w in ((-30, 4, 24, -12, 9), (-18, -16, 26, 8, 8)):
			stick(svg, cx + x0, cy + y0, cx + x1, cy + y1, w)
		leaves(svg, cx + 16, cy - 14, 7, "#6FAE5A", rng)
	else:
		for x0, y0, x1, y1 in ((-24, 6, -8, 2), (12, -8, 26, -2), (0, 12, 10, 15)):
			svg.line([(cx + x0, cy + y0), (cx + x1, cy + y1)], tone(BARK, -0.25), 3.0)


def stone(svg, x, y, radius, rng, color):
	shadow_dot(svg, x, y + radius * 0.2, radius)
	points = []
	for i in range(8):
		angle = math.tau * i / 8
		reach = radius * rng.uniform(0.88, 1.12)
		points.append((x + math.cos(angle) * reach, y - radius * 0.55 + math.sin(angle) * reach * 0.72))
	svg.path(smooth_d(points, True, 0.6), color, INK, 2.4)
	svg.ellipse(x - radius * 0.28, y - radius * 0.86, radius * 0.45, radius * 0.24, tone(color, 0.5))
	svg.path(f"M{x - radius * 0.6} {y - radius * 0.2} Q{x} {y + radius * 0.12} {x + radius * 0.7} {y - radius * 0.34}", "none", tone(color, -0.3), 2.6)


def loose_stone(svg, rng, state):
	cx, cy = at(0.5, 0.5)
	heaps = {
		"full": ((-4, -20, 17), (-24, -2, 17), (20, -4, 18), (-2, 6, 19), (-3, -36, 11)),
		"partial": ((-16, -2, 15), (14, 4, 16)),
		"empty": ((-24, 4, 5), (18, -6, 4), (6, 12, 6), (-6, -10, 3.5)),
	}
	if state == "empty":
		svg.ellipse(cx, cy, 26, 12, "#8E6A48", opacity=0.45)
	for dx, dy, radius in heaps[state]:
		stone(svg, cx + dx, cy + dy, radius, rng, tone(ROCK, rng.uniform(-0.1, 0.1)))


def shard(svg, points, color):
	svg.poly(points, color, INK, 2.4)


def nugget(svg, x, y, size):
	svg.poly([(x - size, y), (x - size * 0.3, y - size), (x + size * 0.8, y - size * 0.6), (x + size, y + size * 0.2), (x, y + size * 0.7)], ORE, "#7A3418", 1.8)
	svg.poly([(x - size, y), (x - size * 0.3, y - size), (x + size * 0.2, y - size * 0.25)], ORE_LIGHT)


def ore_vein(svg, rng, state):
	cx, cy = at(0.5, 0.5)
	shadow_dot(svg, cx - 4, cy + 4, 36, 15)
	tall = 1.0 if state == "full" else 0.8 if state == "partial" else 0.55

	def p(x, y):
		return (cx + x, cy + y * tall if y < 0 else cy + y)
	shard(svg, [p(-36, 4), p(-30, -26), p(-12, -40), p(2, -16), p(-4, 12)], ORE_ROCK)
	shard(svg, [p(-10, 10), p(-6, -34), p(12, -56), p(28, -28), p(30, 6), p(8, 16)], tone(ORE_ROCK, 0.1))
	shard(svg, [p(20, 8), p(26, -14), p(40, -8), p(38, 8)], tone(ORE_ROCK, -0.1))
	svg.poly([p(12, -56), p(28, -28), p(30, 6), p(14, -18)], tone(ORE_ROCK, -0.3))
	svg.poly([p(-30, -26), p(-12, -40), p(-18, -20)], tone(ORE_ROCK, 0.3))
	spots = {
		"full": ((-22, -18, 10), (8, -30, 12), (14, -4, 9), (-6, -2, 7), (32, -4, 6)),
		"partial": ((-20, -16, 8), (10, -18, 9)),
		"empty": (),
	}
	for x, y, size in spots[state]:
		nugget(svg, *p(x, y), size)
	if state == "empty":
		for crack in (((-26, -30), (-19, -18), (-22, -6), (-14, 4)), ((14, -40), (10, -28), (17, -16), (12, -2))):
			svg.line([p(*point) for point in crack], "#463A58", 3.6)
	for dx, dy, radius in ((-32, 14, 6), (20, 18, 5)):
		stone(svg, cx + dx, cy + dy, radius, rng, ORE_ROCK)


BUILDERS = {"branches": branches, "loose_stone": loose_stone, "ore_vein": ore_vein}
GLINTS = {
	"full": ((-30, -40, 9), (32, -30, 11), (4, -54, 7)),
	"partial": ((28, -28, 9),),
	"empty": (),
}


def spot(kind, state, winter):
	svg = Building(1, 112)
	svg.winter = winter
	rng = seeded(f"{kind}_{state}")
	clearing(svg, rng, state != "empty")
	BUILDERS[kind](svg, rng, state)
	cx, cy = at(0.5, 0.5)
	if winter:
		for dx, dy, size in ((-22, -22, 9), (16, -12, 8), (-40, 8, 10), (36, 12, 8)):
			if state != "empty" or abs(dx) > 30:
				snow_blob(svg, cx + dx, cy + dy, size, size * 0.42)
	for dx, dy, size in GLINTS[state]:
		glint(svg, cx + dx, cy + dy, size)
	svg.save(f"world/spot_{kind}_{state}{'_winter' if winter else ''}.svg")


def build_spots():
	for kind in KINDS:
		for state in STATES:
			for winter in (False, True):
				spot(kind, state, winter)
