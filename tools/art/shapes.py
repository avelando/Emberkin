import math

from materials import tone, wall_sw, wall_se, quad, beam, box3, shingles, snow_blob
from homestead import INK, TIMBER
from iso import at, SHADOW
from kit import ROOFS

FRONT_ANGLE = 315.0
THATCH = ("#E9B84E", "#F4CA62", "#DDA843", "#C9932F")


def around(cu, cv, radius, degrees, h=0.0):
	angle = math.radians(degrees)
	return at(cu + radius * math.cos(angle), cv + radius * math.sin(angle), h)


def arc(cu, cv, radius, h, start, end, steps=24):
	return [around(cu, cv, radius, start + (end - start) * i / steps, h) for i in range(steps + 1)]


def curved_wall(cu, cv, radius):
	def surface(t, h, out=0.0):
		return around(cu, cv, radius + out, FRONT_ANGLE - math.degrees(t / radius), h)
	return surface


def drum(svg, cu, cv, radius, base, height, color, rng, planks=18):
	for i in range(planks):
		start, end = FRONT_ANGLE - 180 * i / planks, FRONT_ANGLE - 180 * (i + 1) / planks
		shade = 0.08 - 0.34 * i / planks
		own = tone(color, shade + rng.uniform(-0.05, 0.05))
		svg.poly([around(cu, cv, radius, start, base), around(cu, cv, radius, end, base), around(cu, cv, radius, end, base + height), around(cu, cv, radius, start, base + height)], own, tone(color, -0.45), 1.2)
	outline = arc(cu, cv, radius, base, FRONT_ANGLE, FRONT_ANGLE - 180) + arc(cu, cv, radius, base + height, FRONT_ANGLE - 180, FRONT_ANGLE)
	svg.poly(outline, "none", INK, 2.6)
	svg.line(arc(cu, cv, radius + 0.02, base + height - 4, FRONT_ANGLE, FRONT_ANGLE - 180), TIMBER, 7.0)


def cone_roof(svg, rng, cu, cv, radius, eave, rise, palette, winter):
	apex = at(cu, cv, eave + rise)
	rim = arc(cu, cv, radius, eave, FRONT_ANGLE, FRONT_ANGLE - 180, 28)
	svg.poly([apex] + rim, tone(palette[0], -0.08), INK, 2.8)
	for tier in (0.0, 0.3, 0.58):
		span = 1.0 - tier
		count = max(8, round(26 * span))
		edge = arc(cu, cv, radius * span, eave + rise * tier, FRONT_ANGLE, FRONT_ANGLE - 180, count)
		for i in range(count):
			a, b = edge[i], edge[i + 1]
			color = tone(rng.choice(palette), 0.04 - 0.2 * i / count)
			top = (apex[0] + (a[0] - apex[0]) * 0.45, apex[1] + (a[1] - apex[1]) * 0.45)
			next_top = (apex[0] + (b[0] - apex[0]) * 0.45, apex[1] + (b[1] - apex[1]) * 0.45)
			svg.path(f"M{top[0]} {top[1]} L{a[0]} {a[1]} Q{(a[0] + b[0]) / 2} {(a[1] + b[1]) / 2 + 9} {b[0]} {b[1]} L{next_top[0]} {next_top[1]} Z", color, tone(color, -0.4), 1.2)
	svg.poly([apex] + arc(cu, cv, radius, eave, FRONT_ANGLE - 100, FRONT_ANGLE - 180), SHADOW, opacity=0.14)
	if winter:
		cap = arc(cu, cv, radius * 0.55, eave + rise * 0.45, FRONT_ANGLE, FRONT_ANGLE - 180, 12)
		svg.blob([apex] + [(x, y + (10 if i % 2 else -2)) for i, (x, y) in enumerate(cap)], "#F4F8FF", "#A9B8D8", 2.2, tension=0.5)
	return apex


def gambrel(svg, rng, plan, wall, rise, roof_name, axis="u", color="#F0DDBE", decorate=None, rows=3, columns=12, winter=False):
	palette, eave, barge, ridge = ROOFS[roof_name]
	u0, u1, v0, v1 = plan
	p0, p1, q0, q1 = (u0, u1, v0, v1) if axis == "u" else (v0, v1, u0, u1)
	middle, over = (q0 + q1) / 2, 0.14
	knee = (q1 - q0) * 0.17

	def point(p, q, h):
		return at(p, q, h) if axis == "u" else at(q, p, h)

	profile = [(q0 - over, wall - 8), (q0 + knee, wall + rise * 0.68), (middle, wall + rise), (q1 - knee, wall + rise * 0.68), (q1 + over, wall - 8)]

	def slope(low, high, shade, count):
		def surface(s, d, out=0.0, low=low, high=high):
			p = p0 - over + (p1 - p0 + 2 * over) * ((1 - s) if axis == "u" else s)
			x, y = point(p, low[0] + (high[0] - low[0]) * d, low[1] + (high[1] - low[1]) * d)
			return (x, y - out)
		svg.poly([surface(0, 0), surface(0, 1), surface(1, 1), surface(1, 0)], tone(palette[0], shade - 0.3), INK, 2.4)
		shingles(svg, surface, count, columns, [tone(c, shade) for c in palette], rng)

	slope(profile[4], profile[3], -0.22, rows)
	slope(profile[3], profile[2], -0.16, rows - 1)
	gable = [point(p0, q0, wall)] + [point(p0, q, h) for q, h in [(q0 + knee, wall + rise * 0.68 - 5), (middle, wall + rise - 6), (q1 - knee, wall + rise * 0.68 - 5)]] + [point(p0, q1, wall)]
	svg.poly(gable, color, INK, 2.4)
	face = wall_se(p0, q0) if axis == "u" else wall_sw(p0, q1)
	beam(svg, face, (0.0, wall), (q1 - q0, wall), 8.0, TIMBER, rng)
	if decorate:
		decorate(face, q1 - q0)
	slope(profile[0], profile[1], 0.0, rows)
	slope(profile[1], profile[2], 0.08, rows - 1)
	for p in (p0 - over, p1 + over):
		line = [point(p, q, h) for q, h in profile]
		svg.line(line, tone(barge, -0.55), 11.0)
		svg.line(line, barge, 7.0)
	top = [point(p0 - over, middle, wall + rise), point(p1 + over, middle, wall + rise)]
	svg.line(top, tone(ridge, -0.55), 12.0)
	svg.line(top, ridge, 8.0)
	eave_line = [point(p0 - over, q0 - over, wall - 8), point(p1 + over, q0 - over, wall - 8)]
	svg.line(eave_line, tone(eave, -0.5), 11.0)
	svg.line(eave_line, eave, 7.0)
	if winter:
		for k in (0.2, 0.55, 0.85):
			snow_blob(svg, *point(p0 + (p1 - p0) * k, q0 + knee + (middle - q0 - knee) * 0.5, wall + rise * 0.86), 30, 9)


def octagon(cu, cv, radius, h):
	return [around(cu, cv, radius, 22.5 + 45 * i, h) for i in range(8)]


def octagon_spot(cu, cv, radius, index):
	angle = math.radians(22.5 + 45 * index)
	return cu + radius * math.cos(angle), cv + radius * math.sin(angle)


def pole(svg, u, v, base, top, color="#FFF0CF", width=7):
	line = [at(u, v, base), at(u, v, top)]
	svg.line(line, INK, width + 3.5)
	svg.line(line, color, width)
	svg.line([(x - 1.5, y) for x, y in line], tone(color, 0.45), width * 0.25)
