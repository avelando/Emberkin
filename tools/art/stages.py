from svg import INK
from materials import seeded, box3, stonework, wall_sw, snow_blob
from kit import plank_stack, stone_stack, post, ASHLAR
from homestead import fence_run
from iso import Building, at

SCALE = 1.5
WALL = 116
SNOW_GROUND = ("#F4F8FF", "#DCE8F6")
WOOD_LIGHT = "#C9925F"
WOOD_DARK = "#A56A43"


def canvas(winter):
	svg = Building(1, 196, SCALE)
	svg.view = (-68, -180, 136, 196)
	svg.weight = (0.9, 1.4)
	svg.winter = winter
	return svg


def save(svg, name):
	svg.save(f"world/stage/{name}{'_winter' if svg.winter else ''}.svg", crop=True)


def cell(svg, fill, h=0, line=None):
	grow = 0.02
	svg.poly([at(-grow, -grow, h), at(1 + grow, -grow, h), at(1 + grow, 1 + grow, h), at(-grow, 1 + grow, h)], fill, line, 1.4)


def snow_patches(svg, rng, h, count):
	if not svg.winter:
		return
	for _ in range(count):
		x, y = at(rng.uniform(0.2, 0.8), rng.uniform(0.2, 0.8), h)
		rx = rng.uniform(9, 20)
		svg.ellipse(x, y, rx, rx * 0.42, SNOW_GROUND[0], opacity=0.9)
		svg.ellipse(x + rx * 0.2, y + rx * 0.1, rx * 0.55, rx * 0.2, SNOW_GROUND[1], opacity=0.8)


def lot_cell(winter):
	svg = canvas(winter)
	rng = seeded("lot_cell")
	cell(svg, "#C9AA76")
	for _ in range(26):
		x, y = at(rng.uniform(0.05, 0.95), rng.uniform(0.05, 0.95))
		svg.ellipse(x, y, rng.uniform(1.2, 3.2), rng.uniform(0.8, 1.8), rng.choice(("#B89562", "#DCC08E", "#AE8C5C")))
	snow_patches(svg, rng, 0, 3)
	save(svg, "lot_cell")


def lot_string(winter):
	svg = canvas(winter)
	line = [at(-0.02, 0, 18), at(1.02, 0, 18)]
	svg.line(line, INK, 3.4)
	svg.line(line, "#FFF0CF", 1.6)
	save(svg, "lot_string")


def stake(winter):
	svg = canvas(winter)
	rng = seeded("stake")
	post(svg, 0, 0, 26, WOOD_LIGHT, 0.035)
	x, y = at(0, 0, 26)
	svg.path(f"M{x} {y - 2} L{x + 14} {y - 8} L{x} {y - 14} Z", "#D9654F", "#6E2730", 1.6)
	if winter:
		snow_blob(svg, x, y - 1, 6, 3)
	save(svg, "stake")


def foundation_cell(winter):
	svg = canvas(winter)
	rng = seeded("foundation_cell")
	cell(svg, "#9A8468", 15)
	for i in range(3):
		v = 0.1 + i * 0.33
		box3(svg, -0.01, 1.01, v, v + 0.1, 15, 21, WOOD_LIGHT, INK, 1.4)
	snow_patches(svg, rng, 21, 2)
	save(svg, "foundation_cell")


def foundation_edge(winter):
	svg = canvas(winter)
	rng = seeded("foundation_edge")
	stonework(svg, wall_sw(0, 1), 0, 1, 0, 15, 1, 0.25, ASHLAR, "#75636C", rng)
	coping = [at(-0.01, 0, 15), at(1.01, 0, 15), at(1.01, 0.14, 15), at(-0.01, 0.14, 15)]
	svg.poly(coping, "#C9C0BC", INK, 1.6)
	if winter:
		svg.line([at(0.0, 0.05, 17), at(1.0, 0.05, 17)], SNOW_GROUND[0], 5.0)
	save(svg, "foundation_edge")


def floor_cell(winter):
	svg = canvas(winter)
	rng = seeded("floor_cell")
	for i in range(3):
		a, b = i / 3, (i + 1) / 3
		svg.poly([at(-0.01, a, 0), at(1.01, a, 0), at(1.01, b, 0), at(-0.01, b, 0)], rng.choice(("#B99066", "#AE865E", "#C29A70")), "#7E5A40", 1.4)
	snow_patches(svg, rng, 0, 1)
	save(svg, "floor_cell")


def frame_post(winter):
	svg = canvas(winter)
	post(svg, 0, 0, WALL, WOOD_LIGHT, 0.055)
	if winter:
		snow_blob(svg, *at(0, 0, WALL + 4), 9, 5)
	save(svg, "frame_post")


def timber(svg, a, b, width, color):
	svg.line([a, b], INK, width + 3.2)
	svg.line([a, b], color, width)


def frame_beam(winter):
	svg = canvas(winter)
	timber(svg, at(-0.02, 0, 0), at(1.02, 0, 0), 9, "#B5754A")
	if winter:
		svg.line([at(0.04, 0, 7), at(0.96, 0, 7)], SNOW_GROUND[0], 5.0)
	save(svg, "frame_beam")


def frame_brace(winter):
	svg = canvas(winter)
	timber(svg, at(0, 0, 14), at(1, 0, 98), 3.4, WOOD_DARK)
	save(svg, "frame_brace")


def scaffold_bay(winter):
	svg = canvas(winter)
	for h in (62, 122):
		timber(svg, at(-0.02, 0, h), at(1.02, 0, h), 8, "#D9AA70")
		if winter:
			svg.line([at(0.05, 0, h + 6), at(0.95, 0, h + 6)], SNOW_GROUND[0], 4.0)
	timber(svg, at(0, 0, 6), at(1, 0, 60), 2.6, WOOD_DARK)
	save(svg, "scaffold_bay")


def scaffold_post(winter):
	svg = canvas(winter)
	post(svg, 0, 0, 128, WOOD_LIGHT, 0.03)
	if winter:
		snow_blob(svg, *at(0, 0, 131), 7, 4)
	save(svg, "scaffold_post")


def ladder(winter):
	svg = canvas(winter)
	for k in range(2):
		timber(svg, at(k * 0.16, 0, 0), at(k * 0.16, 0.34, 128), 3.0, WOOD_LIGHT)
	for i in range(1, 6):
		timber(svg, at(0, 0.34 * i / 6, 128 * i / 6), at(0.16, 0.34 * i / 6, 128 * i / 6), 2.0, WOOD_DARK)
	save(svg, "ladder")


def fence(winter):
	svg = canvas(winter)
	fence_run(svg, (0.0, 0.0), (1.0, 0.0), seeded("fence"), 27)
	save(svg, "fence")


def logs(winter):
	svg = canvas(winter)
	plank_stack(svg, seeded("logs"), 0.0, 0.8, 0.0, 2, 0.08, 3)
	save(svg, "logs")


def stones(winter):
	svg = canvas(winter)
	stone_stack(svg, seeded("stones"), 0.3, 0.3, 3, 2)
	save(svg, "stones")


def build_stages():
	for winter in (False, True):
		for part in (lot_cell, lot_string, stake, foundation_cell, foundation_edge, floor_cell, frame_post, frame_beam, frame_brace, scaffold_bay, scaffold_post, ladder, logs, stones, fence):
			part(winter)
