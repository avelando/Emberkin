import math

from svg import poly_d
from iso import at, SHADOW
from materials import (
	tone, wall_sw, wall_se, quad, stroke, boards, plaster, beam, box3, stonework, shingles, lerp,
	snow_blob, shadow_dot, SNOW_WHITE, SNOW_SHADE, SNOW_LINE,
)
from homestead import Gabled, ASHLAR, TIMBER, FRAME, INK, IRON

WOODS = "#B57B4E"
PINE = "#C89A66"
ASH_SIDE = tuple(tone(color, -0.24) for color in ASHLAR)
IRON_LIGHT = "#C9CFD6"
ROOFS = {
	"cocoa": (("#8E5A46", "#7E4D3D", "#9C6650", "#744536", "#A56F55"), "#6B3F33", "#F0DCB8", "#6E4032"),
	"moss": (("#6E9A55", "#618A4B", "#7BA75E", "#567D44", "#86AF66"), "#48693A", "#E9D9B0", "#557A42"),
	"ochre": (("#D99A3E", "#C98B33", "#E5A84B", "#BA7D2E", "#EBB257"), "#96612A", "#FFEBC2", "#B57426"),
	"plum": (("#8E6BA8", "#7E5C99", "#9C79B5", "#71528C", "#A886BE"), "#5C3F74", "#F6E4F4", "#71508C"),
	"slate": (("#66728F", "#5A6582", "#73809C", "#505A76", "#7D89A4"), "#3F4862", "#E4E0D8", "#4C5772"),
	"sage": (("#8FB59A", "#7FA78B", "#9DC2A7", "#71977D", "#A9CBB1"), "#567862", "#FFF3D8", "#648A70"),
	"sand": (("#D3B183", "#C4A172", "#DEBE91", "#B59264", "#E5C89C"), "#8F7048", "#FFF1D6", "#A8845A"),
	"crimson": (("#C8505A", "#B8454F", "#D65E66", "#A83C47", "#DF6E72"), "#86303B", "#FFF0CF", "#A83844"),
	"terracotta": (("#D9654F", "#CE5945", "#E47459", "#C45043", "#E88663", "#D25F4A"), "#96513C", "#F6E4C4", "#B9483F"),
}


def faces(u0, u1, v0, v1):
	return wall_sw(v0, u1), wall_se(u0, v0), u1 - u0, v1 - v0


def raised(surface, base):
	return lambda t, h, out=0.0: surface(t, h + base, out)


def stone_base(svg, rng, u0, u1, v0, v1, h0, h1, rows, grow=0.04):
	front = wall_sw(v0 - grow, u1)
	side = wall_se(u0 - grow, v0)
	width, depth = u1 - u0, v1 - v0
	stonework(svg, front, -grow, width + grow, h0, h1, rows, 0.2, ASHLAR, "#75636C", rng)
	stonework(svg, side, -grow, depth + grow, h0, h1, rows, 0.2, ASH_SIDE, "#75636C", rng)
	svg.iso_poly([(u1 + grow, v0 - grow, h1), (u0 - grow, v0 - grow, h1), (u0, v0, h1), (u1, v0, h1)], "#E3D9CC", INK, 1.4)
	svg.iso_poly([(u0 - grow, v0 - grow, h1), (u0 - grow, v1 + grow, h1), (u0, v1, h1), (u0, v0, h1)], "#AFA2A0", INK, 1.4)


def log_wall(svg, surface, length, height, color, rng, shade=0.0):
	rows = max(1, round(height / 15))
	step = height / rows
	for row in range(rows):
		low = row * step
		own = tone(color, rng.uniform(-0.08, 0.08) + shade)
		quad(svg, surface, 0, length, low, low + step, own, tone(own, -0.55), 1.8)
		stroke(svg, surface, ((0.03, low + step * 0.72), (length - 0.03, low + step * 0.72)), tone(own, 0.32), 2.4)
		stroke(svg, surface, ((0.03, low + step * 0.24), (length - 0.03, low + step * 0.24)), tone(own, -0.28), 2.6)
		for t in (0.0, length):
			x, y = surface(t, low + step / 2, 0.02)
			svg.ellipse(x, y, 5.5, step * 0.52, "#E3B584", tone(color, -0.55), 1.6)
			svg.ellipse(x, y, 2.4, step * 0.22, "none", tone(color, -0.2), 1.1)


def walls(svg, rng, u0, u1, v0, v1, height, level, style, color):
	front, side, width, depth = faces(u0, u1, v0, v1)
	for surface, length, shade in ((side, depth, -0.2), (front, width, 0.0)):
		own = tone(color, shade)
		if style == "logs":
			log_wall(svg, surface, length, height, color, rng, shade)
		elif style == "plaster":
			plaster(svg, surface, 0, length, 0, height, tone(own, 0.2), tone(own, -0.06), rng, ((length * 0.75, height * 0.7),))
		else:
			quad(svg, surface, 0, length, 0, height, tone(own, -0.1), INK, 2.0)
			boards(svg, surface, 0, length, 0, height, 0.13, own, rng)
	if style != "logs":
		frame = color if style == "boards" else TIMBER
		for surface, length, shade in ((front, width, -0.12), (side, depth, -0.3)):
			for t in (0.03, length - 0.03):
				beam(svg, surface, (t, 2), (t, height), 7.5, tone(frame, shade), rng)
			beam(svg, surface, (0.0, height - 4), (length, height - 4), 7.0, tone(frame, shade), rng)
	if level == 2:
		stone_base(svg, rng, u0, u1, v0, v1, 0, 22, 2)
	elif level >= 3:
		stone_base(svg, rng, u0, u1, v0, v1, 0, 40, 3, 0.05)
		for surface, length in ((front, width), (side, depth)):
			for t in (0.04, length - 0.04):
				for h in (50, height - 14):
					stroke(svg, surface, ((t - 0.045, h), (t + 0.045, h)), IRON, 5.0, out=0.04)
					x, y = surface(t, h, 0.05)
					svg.circle(x, y, 1.4, IRON_LIGHT)


def eave_shadow(svg, roof, surface, length, wall):
	svg.clip(poly_d([surface(0, 0), surface(length, 0), surface(length, wall), surface(0, wall)]))
	for lower, opacity in ((34, 0.13), (23, 0.16), (14, 0.2)):
		slope = roof.slope()
		line = [slope(i / 8, 0.0) for i in range(9)]
		svg.poly(line + [(x, y + lower) for x, y in reversed(line)], SHADOW, opacity=opacity)
	svg.end()


def rake_shadow(svg, roof, outline):
	svg.clip(poly_d(outline))
	for lower, opacity in ((34, 0.11), (25, 0.14), (17, 0.18)):
		for far in (True, False):
			line = roof.rake_line(far)
			svg.poly(line + [(x, y + lower) for x, y in reversed(line)], SHADOW, opacity=opacity)
	svg.end()


def block(
	svg, rng, plan, wall, rise, roof_name, level, axis="u", style="boards", color=WOODS,
	openings=None, rows=6, columns=10, over=0.16, base=0, snow=0.5, straw=None,
):
	u0, u1, v0, v1 = plan
	palette, eave, barge, ridge = ROOFS[roof_name]
	top = base + wall
	roof = Gabled(svg, u0, u1, v0, v1, top, rise, over, axis, 6.0, 11.0)
	front, side, width, depth = faces(u0, u1, v0, v1)
	walls(svg, rng, u0, u1, v0, v1, top, level, style, color)
	gable_color = tone(color, -0.06)
	if axis == "u":
		surface, length, shade = side, depth, -0.2
		apex = at(u0, (v0 + v1) / 2, top + rise)
	else:
		surface, length, shade = front, width, 0.0
		apex = at((u0 + u1) / 2, v0, top + rise)
	peak = [surface(0, top), apex, surface(length, top)]
	svg.poly(peak, tone(gable_color, shade - 0.05), INK, 2.0)
	svg.clip(poly_d(peak))
	boards(svg, surface, 0, length, top, top + rise, 0.13, tone(gable_color, shade), rng, nails=False)
	svg.end()
	beam(svg, surface, (0.0, top), (length, top), 7.0, tone(TIMBER, shade), rng)
	eave_surface, eave_length = (front, width) if axis == "u" else (side, depth)
	eave_shadow(svg, roof, eave_surface, eave_length, top)
	rake_shadow(svg, roof, [surface(0, base), surface(0, top), apex, surface(length, top), surface(length, base)])
	cx, cy = surface(length / 2, top + rise * 0.36, 0.02)
	svg.ellipse(cx, cy, 11, 12, FRAME, INK, 2.0)
	svg.ellipse(cx, cy, 7, 8, "#FFCB66", INK, 1.5)
	svg.line([(cx - 7, cy), (cx + 7, cy)], FRAME, 2.2)
	svg.line([(cx, cy - 8), (cx, cy + 8)], FRAME, 2.2)
	if openings:
		openings(front, side, width, depth)
	roof.rake(12)
	roof.eave_band(eave, rng, straw=bool(straw))
	roof.body(straw or palette, rng, rows, columns, straw=bool(straw))
	roof.barge(barge)
	roof.ridge(ridge)
	if svg.winter:
		roof.snow(snow, 6)
	return roof


def hip_roof(svg, rng, plan, wall, rise, roof_name, over=0.18, rows=5, columns=8, snow=0.45):
	u0, u1, v0, v1 = plan
	palette, eave, barge, ridge = ROOFS[roof_name]
	a, b = (u1 + over, v0 - over), (u0 - over, v0 - over)
	c, d = (u0 - over, v1 + over), (u1 + over, v1 + over)
	um, vm = (u0 + u1) / 2, (v0 + v1) / 2
	apex = (um, vm, wall + rise)

	def face(start, end):
		def surface(s, depth, out=0.0):
			u = lerp(lerp(start[0], end[0], s), um, depth)
			v = lerp(lerp(start[1], end[1], s), vm, depth)
			x, y = at(u, v, lerp(wall - 6, wall + rise, depth))
			return (x, y + 4 * 4 * depth * (1 - depth) - out)
		return surface
	for start, end in ((a, d), (d, c)):
		far = face(start, end)
		svg.poly([far(0, 0), far(1, 0), at(*apex)], tone(palette[0], -0.3), INK, 2.2)
	for start, end, shade in ((b, c, -0.16), (a, b, 0.04)):
		surface = face(start, end)
		outline = [surface(i / 8, 0.0) for i in range(9)] + [at(*apex)]
		svg.poly(outline, tone(palette[0], shade - 0.3), INK, 2.4)
		shingles(svg, surface, rows, columns, [tone(color, shade) for color in palette], rng)
		line = [surface(i / 8, 0.0) for i in range(9)]
		svg.poly(line + [(x, y + 10) for x, y in reversed(line)], tone(eave, shade), tone(eave, -0.5), 2.0)
		svg.line([(x, y + 7) for x, y in line], tone(eave, -0.35), 2.0)
	if svg.winter:
		for start, end in ((b, c), (a, b)):
			surface = face(start, end)
			edge = [surface(i / 10, 1 - snow - (0.1 if i % 2 else 0.0)) for i in range(11)]
			svg.blob(edge + [at(um, vm, wall + rise + 5)], SNOW_WHITE, SNOW_LINE, 2.2, tension=0.5)
	for corner in (a, b, c):
		points = [face(corner, corner)(0, i / 6) for i in range(7)]
		svg.line(points, tone(ridge, -0.55), 9.5)
		svg.line(points, ridge, 6.0)
		svg.line([(x - 1, y - 1.5) for x, y in points], tone(ridge, 0.4), 1.8)
	x, y = at(*apex)
	svg.circle(x, y - 3, 7, barge, INK, 2.0)
	return x, y - 9


def dormer(svg, rng, u, v, height, roof_name):
	palette, eave, barge, ridge = ROOFS[roof_name]
	half, depth = 0.24, 0.36
	front = wall_sw(v, u + half)
	quad(svg, wall_se(u - half, v), 0, depth, height, height + 26, "#C9A27A", INK, 1.8)
	svg.poly([front(0, height), front(0, height + 28), at(u, v, height + 52), front(half * 2, height + 28), front(half * 2, height)], "#F3DEB8", INK, 2.0)
	x, y = front(half, height + 18, 0.02)
	svg.ellipse(x, y, 9, 11, FRAME, INK, 1.8)
	svg.ellipse(x, y, 5.5, 7.5, "#FFCB66", INK, 1.4)
	svg.line([(x, y - 7), (x, y + 7)], FRAME, 2.0)
	for side, shade in ((-1, -0.2), (1, 0.02)):
		eave_u = u + side * (half + 0.08)
		points = [
			(eave_u, v - 0.09, height + 25), (u, v - 0.09, height + 58),
			(u, v + depth, height + 58), (eave_u, v + depth, height + 25),
		]
		svg.iso_poly(points, tone(palette[0], shade), tone(palette[0], -0.55), 2.2)
		for k in (1, 2, 3):
			t = k / 4
			svg.iso_line([(lerp(eave_u, u, t), v - 0.08, lerp(height + 25, height + 58, t)), (lerp(eave_u, u, t), v + depth, lerp(height + 25, height + 58, t))], tone(palette[0], shade - 0.3), 1.8)
		svg.iso_line([(eave_u, v - 0.09, height + 25), (u, v - 0.09, height + 58)], barge, 6.0)
	if svg.winter:
		snow_blob(svg, *at(u, v + 0.1, height + 60), 18, 7)


def lantern(svg, x, y):
	svg.glow(x, y, 22, 22, "#FFC35C", 0.55)
	svg.path(f"M{x - 6} {y - 7} L{x + 6} {y - 7} L{x + 7} {y + 9} L{x - 7} {y + 9} Z", "#FFD98A", INK, 1.8)
	svg.path(f"M{x - 8} {y - 7} Q{x} {y - 16} {x + 8} {y - 7} Z", IRON, INK, 1.6)
	svg.line([(x, y - 6), (x, y + 8)], INK, 1.2)


def lamp_post(svg, u, v, height=66, iron=True):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 8, 4)
	color = IRON if iron else TIMBER
	svg.line([(x, y), (x, y - height)], INK, 7.5)
	svg.line([(x, y), (x, y - height)], color, 4.5)
	svg.line([(x, y - height), (x + 13, y - height - 3)], INK, 5.0)
	lantern(svg, x + 13, y - height + 12)
	if svg.winter:
		snow_blob(svg, x, y - height - 1, 7, 3.5)


def flag(svg, x, y, color, length=26, pole=30):
	svg.line([(x, y), (x, y - pole)], INK, 4.6)
	svg.line([(x, y), (x, y - pole)], IRON, 2.4)
	svg.path(f"M{x} {y - pole} Q{x + length * 0.5} {y - pole - 4} {x + length} {y - pole + 5} Q{x + length * 0.5} {y - pole + 8} {x} {y - pole + 15} Z", color, tone(color, -0.55), 1.8)
	svg.circle(x, y - pole - 2, 3, "#FFD15C", INK, 1.2)


def weathervane(svg, x, y):
	svg.line([(x, y), (x, y - 30)], INK, 4.4)
	svg.line([(x, y - 14), (x, y - 30)], IRON, 2.2)
	svg.line([(x - 15, y - 25), (x + 15, y - 25)], INK, 3.4)
	svg.path(f"M{x + 12} {y - 31} L{x + 23} {y - 25} L{x + 12} {y - 19} Z", IRON, INK, 1.4)
	svg.path(f"M{x - 10} {y - 25} L{x - 22} {y - 32} L{x - 18} {y - 25} L{x - 22} {y - 18} Z", IRON, INK, 1.4)
	svg.circle(x, y - 32, 3.4, "#FFD15C", INK, 1.2)


def crate(svg, u, v, size=0.3, height=22, base=0, color="#B5754A"):
	box3(svg, u, u + size, v, v + size, base, base + height, color, INK, 1.8)
	front = wall_sw(v, u + size)
	side = wall_se(u, v)
	for surface in (front, side):
		stroke(svg, surface, ((0.03, base + 3), (size - 0.03, base + height - 3)), tone(color, -0.42), 2.6)
		stroke(svg, surface, ((0.0, base + height - 3), (size, base + height - 3)), tone(color, 0.28), 1.6)
	if svg.winter:
		snow_blob(svg, *at(u + size / 2, v + size / 2, base + height + 1), size * 42, size * 17)


def plank_stack(svg, rng, u0, u1, v0, layers, width=0.11, count=4, base=0):
	for layer in range(layers):
		h = base + layer * 8
		for i in range(count):
			v = v0 + i * (width + 0.012)
			color = tone("#D9AA70", rng.uniform(-0.14, 0.1))
			box3(svg, u0 + rng.uniform(-0.03, 0.03), u1 + rng.uniform(-0.03, 0.03), v, v + width, h, h + 7, color, "#6E4430", 1.4)
	if svg.winter:
		snow_blob(svg, *at((u0 + u1) / 2, v0 + count * width / 2, base + layers * 8 + 1), (u1 - u0) * 30, 8)


def stone_stack(svg, rng, u, v, columns, layers, size=0.2):
	for layer in range(layers):
		for i in range(columns - layer // 2):
			for k in range(2 - layer % 2):
				start_u = u + k * (size + 0.02) + (layer % 2) * size / 2
				start_v = v + i * (size + 0.02) + (layer // 2) * size / 2
				color = tone("#C9BCB0", rng.uniform(-0.14, 0.1))
				box3(svg, start_u, start_u + size, start_v, start_v + size, layer * 13, layer * 13 + 13, color, INK, 1.6)
	if svg.winter:
		snow_blob(svg, *at(u + size, v + columns * size / 2, layers * 13 + 2), 17, 8)


def ingot_stack(svg, u, v, layers, width=3):
	for layer in range(layers):
		for i in range(width - layer):
			start = v + i * 0.15 + layer * 0.075
			box3(svg, u, u + 0.3, start, start + 0.12, layer * 9, layer * 9 + 8, "#8E93A6", INK, 1.5)
			svg.iso_line([(u + 0.26, start + 0.02, layer * 9 + 8), (u + 0.04, start + 0.02, layer * 9 + 8)], "#E8ECF4", 2.0)
	if svg.winter:
		snow_blob(svg, *at(u + 0.15, v + width * 0.07, layers * 9 + 1), 12, 5)


def log_pile(svg, u, v, rows, per_row, length=0.5, radius=9, along="u"):
	for row in range(rows):
		for i in range(per_row - row):
			offset = i * 0.2 + row * 0.1
			height = radius + row * radius * 1.65
			if along == "u":
				start, end = (u + length, v + offset, height), (u, v + offset, height)
			else:
				start, end = (u + offset, v + length, height), (u + offset, v, height)
			svg.log(start, end, radius)
	if svg.winter:
		if along == "u":
			snow_blob(svg, *at(u + length / 2, v + per_row * 0.09, rows * radius * 1.8), 18, 7)
		else:
			snow_blob(svg, *at(u + per_row * 0.09, v + length / 2, rows * radius * 1.8), 18, 7)


def post(svg, u, v, height, color="#A56A43", thickness=0.05):
	box3(svg, u - thickness, u + thickness, v - thickness, v + thickness, 0, height, color, INK, 1.7)
