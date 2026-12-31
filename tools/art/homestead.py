import math

from svg import poly_d, smooth_d
from iso import Building, at, WOOD, STONE, SHADOW
from materials import (
	tone, blend, seeded, wall_sw, wall_se, floor, quad, stroke, gradient_quad, speckles, blotch,
	fade_band, stonework, boards, plaster, beam, box3, shingles, thatch, ground_patch, cast_shadow,
	contact_shadow, tuft, flower, pebble, leaves, shadow_dot, lerp, snow_blob, SNOW_WHITE, SNOW_SHADE, SNOW_LINE,
)

TERRACOTTA = ("#D9654F", "#CE5945", "#E47459", "#C45043", "#E88663", "#D25F4A")
TEAL = ("#4F93A0", "#438390", "#5CA2AA", "#3C7887", "#6AACB0")
STRAW = ("#E9B84E", "#F4CA62", "#DDA843")
ASHLAR = ("#C9BFB8", "#B7ADAB", "#D8CCBD", "#A79FA6", "#C2B3A6")
TIMBER = "#8A5238"
OAK = "#B5754A"
FRAME = "#F6E4C4"
INK = "#4A2A2C"
IRON = "#5E5562"
EARTH = "#C7A072"
SOOT_SOFT = "#3A2233"
COTTAGE_PLAN = (0.36, 1.64, 0.46, 1.64)
JETTY_DECK = 13
JETTY_PLANS = {"front": (-0.72, 0.14, 0.82, 1.34), "back": (1.86, 2.72, 0.62, 1.14)}
JETTY_VIEWS = {"front": (32, -84, 120, 100), "back": (-148, -172, 120, 100)}
COTTAGE_ROOF = (108, 54, 0.14, "u", 6.0, 11.0)
CHIMNEY = (1.24, 0.82, 0.24, 170)
MEADOW = "#94B962"


class Gabled:
	def __init__(self, svg, u0, u1, v0, v1, wall, rise, over, axis="u", sag=6.0, eave=12.0):
		self.svg = svg
		self.axis = axis
		self.sag = sag
		self.eave = eave
		self.wall = wall
		self.rise = rise
		if axis == "u":
			self.p0, self.p1, self.q0, self.q1 = u0, u1, v0, v1
		else:
			self.p0, self.p1, self.q0, self.q1 = v0, v1, u0, u1
		self.over = over
		self.middle = (self.q0 + self.q1) / 2
		self.low = wall - rise * over / ((self.q1 - self.q0) / 2)
		self.top = wall + rise

	def iso(self, p, q, h):
		return at(p, q, h) if self.axis == "u" else at(q, p, h)

	def along(self, s):
		start, end = self.p1 + self.over, self.p0 - self.over
		if self.axis == "v":
			start, end = end, start
		return lerp(start, end, s)

	def slope(self, far=False):
		eave_q = self.q1 + self.over if far else self.q0 - self.over

		def surface(s, d, out=0.0):
			x, y = self.iso(self.along(s), lerp(eave_q, self.middle, d), lerp(self.low, self.top, d))
			return (x, y + self.sag * 4 * d * (1 - d) - out)
		return surface

	@property
	def near_end(self):
		return 1.0 if self.axis == "u" else 0.0

	def rake_line(self, far, count=10):
		surface = self.slope(far)
		return [surface(self.near_end, i / count) for i in range(count + 1)]

	def rake(self, thickness):
		for far, color in ((True, "#8E4A38"), (False, "#A35A40")):
			line = self.rake_line(far)
			band = line + [(x, y + thickness) for x, y in reversed(line)]
			self.svg.poly(band, color, tone(color, -0.55), 2.2)
			self.svg.line([(x, y + thickness - 3) for x, y in line], tone(color, -0.35), 2.0)
			self.svg.line([(x, y + 3) for x, y in line], tone(color, 0.3), 1.8, 0.9)

	def barge(self, color):
		for far in (True, False):
			line = self.rake_line(far)
			self.svg.line(line, tone(color, -0.55), 10.5)
			self.svg.line(line, tone(color, -0.08), 7.0)
			self.svg.line([(x, y - 2) for x, y in line], tone(color, 0.55), 2.0)
			for i in (2, 5, 8):
				x, y = line[i]
				self.svg.circle(x, y, 1.8, tone(color, -0.6))

	def eave_band(self, color, rng, straw=False):
		surface = self.slope()
		line = [surface(i / 16, 0.0) for i in range(17)]
		band = line + [(x, y + self.eave) for x, y in reversed(line)]
		self.svg.poly(band, color, tone(color, -0.55), 2.2)
		self.svg.line([(x, y + self.eave - 3.5) for x, y in line], tone(color, -0.4), 2.6)
		if straw:
			for _ in range(90):
				x, y = surface(rng.random(), 0.0)
				self.svg.line([(x, y + 1), (x + rng.uniform(-2, 2), y + self.eave + rng.uniform(0, 5))], tone(color, rng.choice((-0.3, 0.4))), 1.6)
			return
		for i in range(12):
			x, y = surface((i + 0.5) / 12, 0.0)
			self.svg.ellipse(x, y + self.eave - 5, 4.2, 3.6, tone(color, -0.18), tone(color, -0.55), 1.3)
			self.svg.ellipse(x - 1, y + self.eave - 6, 1.8, 1.3, tone(color, 0.3))

	def body(self, palette, rng, rows=6, columns=10, straw=False, shade=0.0):
		surface = self.slope()
		outline = [surface(i / 8, 0.0) for i in range(9)] + [surface(1.0, i / 8) for i in range(1, 9)]
		outline += [surface(1 - i / 8, 1.0) for i in range(1, 9)] + [surface(0.0, 1 - i / 8) for i in range(1, 8)]
		base = blend(palette[0], INK, 0.3)
		self.svg.poly(outline, base, tone(base, -0.5), 2.6)
		colors = [tone(color, shade) for color in palette]
		if straw:
			thatch(self.svg, surface, rows, colors, rng)
		else:
			shingles(self.svg, surface, rows, columns, colors, rng)
		shine = [surface(0.0, 1.0), surface(0.55, 1.0), surface(0.12, 0.2), surface(0.0, 0.22)]
		self.svg.poly(shine, "#FFF2C8", opacity=0.13)

	def ridge(self, color, caps=9):
		surface = self.slope()
		for i in range(caps):
			a, b = surface(i / caps, 1.0), surface((i + 1.12) / caps, 1.0)
			own = tone(color, (i % 3 - 1) * 0.07)
			self.svg.line([(a[0], a[1] - 2), (b[0], b[1] - 2)], tone(own, -0.55), 12.5)
			self.svg.line([(a[0], a[1] - 2), (b[0], b[1] - 2)], own, 9.0)
			self.svg.line([(a[0] + 2, a[1] - 5), (lerp(a[0], b[0], 0.7), lerp(a[1], b[1], 0.7) - 5)], tone(own, 0.4), 2.2)

	def snow(self, depth, waves):
		surface = self.slope()
		edge = [surface(1 - i / (waves * 2), depth + (0.11 if i % 2 else -0.05)) for i in range(waves * 2 + 1)]
		ridge = [surface(i / 8, 1.0) for i in range(9)]
		right = [surface(1.0, lerp(1.0, depth, k / 4)) for k in (1, 2, 3)]
		left = [surface(0.0, lerp(1.0, depth, k / 4)) for k in (3, 2, 1)]
		cap = [(x, y - 7) for x, y in ridge] + right + edge + left
		self.svg.poly([(x, y + 4) for x, y in cap], SHADOW, opacity=0.22)
		self.svg.blob(cap, SNOW_WHITE, SNOW_LINE, 2.4, tension=0.6)
		self.svg.curve([(x, y + 3) for x, y in ridge[1:-1]], SNOW_SHADE, 4)
		self.svg.curve([(x, y - 6) for x, y in edge[2:-2]], SNOW_SHADE, 3, 0.8)
		for s, d in ((0.18, 0.2), (0.52, 0.12), (0.8, 0.24)):
			x, y = surface(s, d)
			snow_blob(self.svg, x, y, 10, 4.5)
		for far in (True, False):
			line = self.rake_line(far)[int(depth * 10):]
			self.svg.line([(x, y - 4) for x, y in line], SNOW_LINE, 8)
			self.svg.line([(x, y - 4) for x, y in line], SNOW_WHITE, 5)

	def height_at(self, q):
		d = (q - (self.q0 - self.over)) / (self.middle - (self.q0 - self.over))
		return lerp(self.low, self.top, d) - self.sag * 4 * d * (1 - d)


def arch_points(surface, t0, t1, h0, h1, rise, out=0.0):
	middle, half = (t0 + t1) / 2, (t1 - t0) / 2
	points = [surface(t0, h0, out)]
	for i in range(13):
		angle = math.pi * (1 - i / 12)
		points.append(surface(middle + half * math.cos(angle), h1 - rise + rise * math.sin(angle), out))
	points.append(surface(t1, h0, out))
	return points


def window(svg, surface, t0, t1, h0, h1, rng, shutters=None, flowers=False, rise=9, lit=1.0):
	svg.poly(arch_points(surface, t0 - 0.055, t1 + 0.055, h0 - 3, h1 + 6, rise + 4), tone(FRAME, -0.05 - (1 - lit) * 0.3), INK, 2.0)
	svg.poly(arch_points(surface, t0, t1, h0, h1, rise), "#6B3D30", INK, 1.6)
	glass = svg.gradient([(0, "#FFF4C8"), (0.55, "#FFCB66"), (1, "#F08A3C")])
	svg.poly(arch_points(surface, t0 + 0.022, t1, h0, h1 - 2, rise - 1), glass)
	middle = (t0 + t1) / 2
	stroke(svg, surface, ((middle, h0), (middle, h1)), FRAME, 2.6)
	stroke(svg, surface, ((t0 + 0.02, (h0 + h1) / 2 - 1), (t1, (h0 + h1) / 2 - 1)), FRAME, 2.6)
	quad(svg, surface, t0, t0 + 0.028, h0, h1 - rise * 0.6, "#4A2A22", opacity=0.6)
	svg.poly([surface(t0 + 0.05, h1 - rise), surface(t0 + 0.13, h1 - rise + 4), surface(t0 + 0.05, h0 + (h1 - h0) * 0.5)], "#FFFFFF", opacity=0.55)
	if shutters:
		for a, b in ((t0 - 0.2, t0 - 0.065), (t1 + 0.065, t1 + 0.2)):
			quad(svg, surface, a + 0.012, b + 0.012, h0 - 5, h1 - 6, SHADOW, opacity=0.3)
			quad(svg, surface, a, b, h0 - 1, h1 - 2, shutters, tone(shutters, -0.55), 1.8, out=0.035)
			for k in range(1, 5):
				h = lerp(h0, h1 - 3, k / 5)
				stroke(svg, surface, ((a + 0.02, h), (b - 0.02, h)), tone(shutters, -0.35), 1.8, out=0.035)
				stroke(svg, surface, ((a + 0.02, h + 2), (b - 0.02, h + 2)), tone(shutters, 0.35), 1.2, out=0.035)
	depth = 0.07
	quad(svg, surface, t0 - 0.06, t1 + 0.09, h0 - 17, h0 - 6, SHADOW, opacity=0.22)
	top = [surface(t0 - 0.08, h0 - 2, 0), surface(t1 + 0.08, h0 - 2, 0), surface(t1 + 0.08, h0 - 2, depth), surface(t0 - 0.08, h0 - 2, depth)]
	svg.poly(top, tone(FRAME, 0.1), INK, 1.6)
	quad(svg, surface, t0 - 0.08, t1 + 0.08, h0 - 7, h0 - 2, tone(FRAME, -0.18), INK, 1.6, out=depth)
	if flowers:
		quad(svg, surface, t0 - 0.06, t1 + 0.06, h0 - 18, h0 - 7, "#A8653F", INK, 1.6, out=depth)
		stroke(svg, surface, ((t0 - 0.05, h0 - 13), (t1 + 0.05, h0 - 13)), "#7A4430", 1.4, out=depth)
		for i in range(8):
			t = lerp(t0 - 0.04, t1 + 0.04, i / 7)
			x, y = surface(t, h0 - 6, depth)
			svg.ellipse(x, y + rng.uniform(-1, 3), 4.4, 3.2, rng.choice(("#5FA05A", "#7DBA62")), "#3F7A55", 0.9)
			if i % 2 == 0:
				flower(svg, x, y - 3, rng.choice(("#F4A0B0", "#FFF0D0", "#F28A6A")), 3.3)
	x, y = surface(middle, (h0 + h1) / 2, 0.02)
	reach = abs(surface(t1, h0)[0] - surface(t0, h0)[0])
	svg.glow(x, y, reach * 1.3, (h1 - h0) * 0.95, "#FFC35C", 0.26 * lit)


def plank_door(svg, surface, t0, t1, height, color, rng, rise=13):
	svg.poly(arch_points(surface, t0 - 0.07, t1 + 0.07, 0, height + 7, rise + 4), FRAME, INK, 2.2)
	for i in range(7):
		angle = math.pi * (1 - (i + 0.5) / 7)
		middle, half = (t0 + t1) / 2, (t1 - t0) / 2 + 0.035
		x, y = surface(middle + half * math.cos(angle), height - rise + 3 + (rise + 1) * math.sin(angle))
		svg.circle(x, y, 1.3, tone(FRAME, -0.45))
	svg.poly(arch_points(surface, t0, t1, 0, height, rise), "#4A2A22", INK, 1.8)
	inner = arch_points(surface, t0 + 0.03, t1, 0, height - 4, rise - 2)
	svg.poly(inner, color, tone(color, -0.55), 1.6)
	width = t1 - t0 - 0.03
	for i in range(1, 4):
		t = t0 + 0.03 + width * i / 4
		stroke(svg, surface, ((t, 2), (t, height - rise * 0.75)), tone(color, -0.42), 1.8)
		stroke(svg, surface, ((t + 0.012, 3), (t + 0.012, height - rise * 0.8)), tone(color, 0.28), 1.1)
	for i in range(4):
		a = t0 + 0.04 + width * (i + 0.5) / 4
		svg.curve([surface(a, 8), surface(a + 0.015, height * 0.4), surface(a - 0.006, height * 0.66)], tone(color, -0.22), 1.0, 0.8)
	for h in (14, height - rise - 6):
		stroke(svg, surface, ((t0 + 0.04, h), (t1 - 0.12, h)), IRON, 4.2)
		for t in (t0 + 0.07, t0 + 0.19, t1 - 0.15):
			x, y = surface(t, h)
			svg.circle(x, y, 1.3, "#CFC6BD")
	x, y = surface(t1 - 0.085, height * 0.43, 0.025)
	svg.circle(x, y, 3.6, "#FFD15C", "#7A4A20", 1.4)
	svg.circle(x - 1, y - 1, 1.2, "#FFF6D0")


def step_stone(svg, u, v, size_u, size_v, height, color, rng):
	box3(svg, u, u + size_u, v, v + size_v, 0, height, color, tone(color, -0.45), 1.5)
	for _ in range(5):
		x, y = at(u + rng.uniform(0.04, size_u - 0.04), v + rng.uniform(0.04, size_v - 0.04), height)
		svg.ellipse(x, y, 2.0, 1.1, tone(color, rng.choice((-0.2, 0.45))))


def flowerpot(svg, x, y, bloom, rng):
	shadow_dot(svg, x, y, 11)
	svg.path(f"M{x - 9} {y - 14} L{x + 9} {y - 14} L{x + 6} {y} Q{x} {y + 4} {x - 6} {y} Z", "#C9614A", "#7C332C", 1.8)
	svg.path(f"M{x - 11} {y - 18} h22 v6 h-22 Z", "#DE7A5C", "#7C332C", 1.8)
	svg.line([(x - 6, y - 10), (x - 4, y - 2)], "#F0A080", 2.2)
	leaves(svg, x, y - 17, 8, "#6FAE5A", rng, bloom)


def barrel(svg, u, v, radius, height, rng, top="#C98B5B"):
	x, y = at(u, v)
	shadow_dot(svg, x, y, radius * 1.15)
	body = (
		f"M{x - radius * 0.86} {y - height} Q{x - radius * 1.18} {y - height / 2} {x - radius * 0.86} {y} "
		f"Q{x} {y + radius * 0.55} {x + radius * 0.86} {y} Q{x + radius * 1.18} {y - height / 2} {x + radius * 0.86} {y - height} Z"
	)
	svg.path(body, svg.gradient([(0, "#D89A66"), (0.45, "#B5754A"), (1, "#77452F")], 0, 0, 1, 0), INK, 2.0)
	for k in (-0.55, -0.15, 0.3, 0.68):
		svg.curve([(x + radius * k, y - height + 3), (x + radius * k * 1.22, y - height / 2), (x + radius * k, y + 2)], "#6E3F2C", 1.2, 0.8)
	for h in (height * 0.2, height * 0.78):
		svg.path(f"M{x - radius * 1.0} {y - h} Q{x} {y - h + radius * 0.65} {x + radius * 1.0} {y - h}", "none", IRON, 3.6)
		svg.path(f"M{x - radius * 0.8} {y - h} Q{x - radius * 0.3} {y - h + radius * 0.25} {x} {y - h + radius * 0.3}", "none", "#B9AFA8", 1.2)
	svg.ellipse(x, y - height, radius * 0.86, radius * 0.4, top, INK, 2.0)
	svg.ellipse(x, y - height, radius * 0.56, radius * 0.25, "none", tone(top, -0.3), 1.2)


def sack(svg, x, y, color, rng):
	shadow_dot(svg, x, y, 15)
	body = f"M{x - 14} {y} Q{x - 19} {y - 17} {x - 7} {y - 23} L{x - 9} {y - 30} Q{x} {y - 27} {x + 9} {y - 30} L{x + 7} {y - 23} Q{x + 19} {y - 17} {x + 14} {y} Q{x} {y + 6} {x - 14} {y} Z"
	svg.path(body, svg.gradient([(0, tone(color, 0.3)), (1, tone(color, -0.3))], 0, 0, 1, 1), tone(color, -0.6), 2.0)
	for dy in (-6, -12, -17):
		svg.curve([(x - 13, y + dy), (x, y + dy + 4), (x + 13, y + dy)], tone(color, -0.22), 0.9, 0.7)
	svg.line([(x - 8, y - 23), (x + 8, y - 23)], "#B14A45", 3.2)


def chimney(svg, roof, u, v, size, top, rng):
	h_low = roof.height_at(v)
	h_high = roof.height_at(v + size)
	front = [(u + size, v, h_low - 4), (u, v, h_low - 4), (u, v, top), (u + size, v, top)]
	side = [(u, v, h_low - 4), (u, v + size, h_high - 4), (u, v + size, top), (u, v, top)]
	svg.iso_poly([(u - 0.02, v - 0.07, roof.height_at(v - 0.07)), (u - 0.2, v + 0.02, roof.height_at(v + 0.02)), (u - 0.2, v + size, h_high), (u, v + size, h_high), (u, v, h_low)], SHADOW, opacity=0.25)
	svg.iso_poly(front, "#B9AFA8", INK, 2.0)
	svg.iso_poly(side, "#8D8490", INK, 2.0)
	for surface, colors in ((wall_sw(v, u + size), ASHLAR), (wall_se(u, v), ("#8D8490", "#7E7482", "#9A8F95"))):
		row, h = 0, h_low + 1
		while h < top - 3:
			start = 0.0 if row % 2 else -0.06
			while start < size - 0.02:
				a, b = max(start, 0) + 0.012, min(start + 0.13, size) - 0.012
				if b - a > 0.03:
					color = rng.choice(colors)
					quad(svg, surface, a, b, h, min(h + 8, top - 2), color, tone(color, -0.45), 1.1)
					stroke(svg, surface, ((a + 0.01, min(h + 6.5, top - 3)), (b - 0.02, min(h + 6.5, top - 3))), tone(color, 0.5), 1.2)
				start += 0.13
			h += 9.5
			row += 1
	box3(svg, u - 0.04, u + size + 0.04, v - 0.04, v + size + 0.04, top, top + 9, "#C9BFB8")
	box3(svg, u + 0.05, u + size - 0.05, v + 0.05, v + size - 0.05, top + 9, top + 18, "#C9614A")
	x, y = at(u + size / 2, v + size / 2, top + 18)
	svg.ellipse(x, y, 8, 4, INK)


def ground_decor(svg, rng, tufts=(), flowers=(), pebbles=()):
	for u, v, radius in pebbles:
		x, y = at(u, v)
		pebble(svg, x, y, radius, "#C2B8B0", rng)
		if svg.winter:
			snow_blob(svg, x, y - radius * 0.7, radius * 0.8, radius * 0.35)
	for entry in tufts:
		tuft(svg, entry[0], entry[1], rng, *entry[2:])
	for u, v, color in flowers:
		flower(svg, *at(u, v), color, 3.6)


def drifts(svg, spots):
	if not svg.winter:
		return
	for u, v, h, size in spots:
		x, y = at(u, v, h)
		snow_blob(svg, x, y, size, size * 0.42)


def save_building(svg, name, level=1, season=""):
	suffix = "_winter" if svg.winter else season
	svg.save(f"buildings/{name}/level_{level}{suffix}.svg")


def cottage_roof(svg):
	return Gabled(svg, *COTTAGE_PLAN, *COTTAGE_ROOF)


def cottage(winter=False):
	svg = Building(2, 320)
	svg.winter = winter
	rng = seeded("cottage")
	u0, u1, v0, v1 = COTTAGE_PLAN
	wall, rise = COTTAGE_ROOF[:2]
	ground_patch(svg, (1.0, 1.0), 0.95, MEADOW, rng)
	ground_decor(
		svg, rng,
		((1.88, 0.8), (0.55, 0.12), (0.18, 0.5), (1.55, 0.1), (0.1, 0.9)),
		((0.3, 0.24, "#FFF0D0"), (0.42, 0.14, "#F4A0B0"), (1.82, 0.55, "#FFE3A3")),
		((1.82, 1.2, 6), (1.75, 1.75, 4), (0.2, 1.75, 5)),
	)
	cast_shadow(svg, u0, u1, v0, v1, 0.62)
	contact_shadow(svg, u0, u1, v0, v1)
	for u, v, a, b in ((1.04, 0.03, 0.34, 0.16), (1.12, 0.22, 0.3, 0.14)):
		step_stone(svg, u, v, a, b, 3, "#CBBBA8", rng)
	roof = cottage_roof(svg)
	front = wall_sw(v0, u1)
	side = wall_se(u0, v0)
	width, depth = u1 - u0, v1 - v0
	plaster(svg, side, 0, depth, 0, wall, "#D2AC82", "#BE9270", rng, ((0.95, 62),))
	plaster(svg, front, 0, width, 0, wall, "#FFF4DA", "#EFD6AC", rng, ((0.14, 68), (1.15, 26)))
	peak = [side(0, wall), side(depth, wall), at(u0, (v0 + v1) / 2, wall + rise)]
	svg.poly(peak, "#A9704C", INK, 2.0)
	svg.clip(poly_d(peak))
	boards(svg, side, 0, depth, wall, wall + rise, 0.13, "#AD7450", rng, nails=False)
	svg.end()
	for surface, length, color in ((front, width, TIMBER), (side, depth, tone(TIMBER, -0.22))):
		for t in (0.035, length - 0.035):
			beam(svg, surface, (t, 14), (t, wall), 8.0, color, rng)
		beam(svg, surface, (0.0, wall - 4), (length, wall - 4), 7.5, color, rng)
	beam(svg, side, (0.07, 68), (0.34, wall - 7), 5.0, tone(TIMBER, -0.22), rng, nails=False)
	beam(svg, side, (depth - 0.07, 68), (depth - 0.34, wall - 7), 5.0, tone(TIMBER, -0.22), rng, nails=False)
	beam(svg, side, (0.0, wall + 1), (depth, wall + 1), 7.0, tone(TIMBER, -0.18), rng)
	for surface, a0, a1, palette in (
		(wall_sw(v0 - 0.045, u1), -0.04, width + 0.045, ASHLAR),
		(wall_se(u0 - 0.045, v0), -0.045, depth + 0.04, tuple(tone(c, -0.24) for c in ASHLAR)),
	):
		stonework(svg, surface, a0, a1, 0, 18, 2, 0.19, palette, "#75636C", rng)
	svg.iso_poly([(u1 + 0.04, v0 - 0.045, 18), (u0 - 0.045, v0 - 0.045, 18), (u0, v0, 18), (u1, v0, 18)], "#E3D9CC", INK, 1.4)
	svg.iso_poly([(u0 - 0.045, v0 - 0.045, 18), (u0 - 0.045, v1 + 0.04, 18), (u0, v1, 18), (u0, v0, 18)], "#AFA2A0", INK, 1.4)
	svg.clip(poly_d([front(0, 0), front(width, 0), front(width, wall), front(0, wall)]))
	for lower, opacity in ((34, 0.14), (24, 0.16), (15, 0.2)):
		surface = roof.slope()
		line = [surface(i / 8, 0.0) for i in range(9)]
		svg.poly(line + [(x, y + lower) for x, y in reversed(line)], SHADOW, opacity=opacity)
	svg.end()
	svg.clip(poly_d([side(0, 0), side(depth, 0), side(depth, wall), peak[2], side(0, wall)]))
	for lower, opacity in ((38, 0.13), (28, 0.16), (19, 0.2)):
		for far in (True, False):
			line = roof.rake_line(far)
			svg.poly(line + [(x, y + lower) for x, y in reversed(line)], SHADOW, opacity=opacity * 0.8)
	svg.end()
	attic_t, attic_h = depth / 2, wall + 23
	x, y = side(attic_t, attic_h, 0.02)
	svg.ellipse(x, y, 13, 14, FRAME, INK, 2.0)
	svg.ellipse(x, y, 8.5, 9.5, "#FFCB66", INK, 1.6)
	svg.line([(x - 8, y), (x + 8, y)], FRAME, 2.4)
	svg.line([(x, y - 9), (x, y + 9)], FRAME, 2.4)
	svg.ellipse(x - 3.5, y - 4, 2.4, 2.0, "#FFF6D8")
	plank_door(svg, front, 0.15, 0.62, 70, OAK, rng)
	window(svg, front, 0.89, 1.12, 34, 64, rng, shutters="#6B9C78", flowers=True)
	window(svg, side, 0.46, 0.74, 34, 66, rng, shutters="#557F63", rise=10, lit=0.75)
	roof.rake(12)
	roof.eave_band("#96513C", rng)
	roof.body(TERRACOTTA, rng, 6, 10)
	roof.barge(FRAME)
	roof.ridge("#B9483F")
	if winter:
		roof.snow(0.5, 6)
	chimney(svg, roof, *CHIMNEY, rng)
	if winter:
		x, y = at(CHIMNEY[0] + 0.12, CHIMNEY[1] + 0.12, CHIMNEY[3] + 19)
		snow_blob(svg, x, y, 14, 7)
	step_stone(svg, 1.04, 0.3, 0.46, 0.14, 8, "#C9BFB8", rng)
	barrel(svg, 0.2, 1.16, 13, 29, rng, "#6FA8C9")
	for u, v, k in ((0.14, 1.45, 0), (0.16, 1.66, 1)):
		x, y = at(u, v)
		leaves(svg, x, y, 11 - k * 2, "#6FAE5A", rng, "#FFF0D0" if k else "#F4A0B0")
	flowerpot(svg, *at(0.82, 0.16), "#F28A6A", rng)
	x, y = at(1.72, 0.3)
	leaves(svg, x, y, 12, "#5FA05A", rng, "#FFE3A3")
	drifts(svg, ((1.9, 0.5, 0, 17), (0.08, 1.2, 0, 14), (0.7, 0.08, 0, 16), (1.27, 0.37, 8, 9)))
	save_building(svg, "house")


def soil_bed(svg, u0, u1, v0, v1, rng, rows=3):
	svg.iso_poly([(u0 - 0.05, v0 - 0.05, 0), (u1 + 0.05, v0 - 0.05, 0), (u1 + 0.05, v1 + 0.05, 0), (u0 - 0.05, v1 + 0.05, 0)], SOOT_SOFT, opacity=0.2)
	box3(svg, u0, u1, v0, v1, 0, 9, "#8E5D3E", "#4E2F25", 2.0)
	for surface, length in ((wall_sw(v0, u1), u1 - u0), (wall_se(u0, v0), v1 - v0)):
		for i in range(int(length / 0.28) + 1):
			a = min(i * 0.28, length)
			stroke(svg, surface, ((a, 0), (a, 10)), "#5E3626", 3.0)
		stroke(svg, surface, ((0, 8), (length, 8)), "#C98B5B", 3.4)
		stroke(svg, surface, ((0, 3), (length, 3)), "#A56A43", 2.6)
	speckles(svg, floor(9), u0 + 0.04, u1 - 0.04, v0 + 0.04, v1 - 0.04, 60, ("#6E4430", "#B5825A", "#5A3626"), rng, (0.9, 2.2), 0.9)
	step = (v1 - v0) / rows
	for row in range(rows):
		v = v0 + step * (row + 0.5)
		svg.iso_line([(u1 - 0.06, v - step * 0.28, 9), (u0 + 0.06, v - step * 0.28, 9)], "#5F3A29", 5.0, 0.9)
		svg.iso_line([(u1 - 0.07, v + 0.02, 10), (u0 + 0.07, v + 0.02, 10)], "#B07C55", 6.0, 0.8)


def stubble(svg, x, y, rng):
	svg.ellipse(x + 2, y + 1, 9, 3.5, SOOT_SOFT, opacity=0.25)
	for i in range(4):
		lean = (i - 1.5) * 3 + rng.uniform(-1, 1)
		svg.line([(x + (i - 1.5) * 3, y), (x + (i - 1.5) * 3 + lean * 0.3, y - rng.uniform(5, 11))], "#C9A35C", 2.2)
	snow_blob(svg, x, y + 1, 11, 4.5)


def wheat_clump(svg, x, y, rng):
	svg.ellipse(x + 3, y + 1, 11, 4, SOOT_SOFT, opacity=0.3)
	for i in range(7):
		lean = (i - 3) * 3.1 + rng.uniform(-1.5, 1.5)
		tall = rng.uniform(22, 31) - abs(i - 3) * 1.6
		tip = (x + lean, y - tall)
		svg.path(f"M{x + (i - 3) * 1.4:.2f} {y:.2f} Q{x + lean * 0.4:.2f} {y - tall * 0.6:.2f} {tip[0]:.2f} {tip[1]:.2f}", "none", "#B98534", 2.6)
		head = "#E3A93E" if i % 2 else rng.choice(("#FFD35E", "#FFE08A"))
		svg.path(f"M{tip[0] - 3.4:.2f} {tip[1] + 2:.2f} Q{tip[0] - 3.4 + lean * 0.1:.2f} {tip[1] - 9:.2f} {tip[0] + lean * 0.14:.2f} {tip[1] - 11:.2f} Q{tip[0] + 4 + lean * 0.1:.2f} {tip[1] - 6:.2f} {tip[0] + 3.4:.2f} {tip[1] + 2:.2f} Q{tip[0]:.2f} {tip[1] + 6:.2f} {tip[0] - 3.4:.2f} {tip[1] + 2:.2f} Z", head, "#9A6A28", 1.2)
		svg.line([(tip[0] - 1, tip[1] + 1), (tip[0] - 1 + lean * 0.08, tip[1] - 6)], "#FFF0BC", 1.4)


def cabbage(svg, x, y, rng):
	svg.ellipse(x + 3, y + 1, 15, 6, SOOT_SOFT, opacity=0.3)
	for dx, dy, rx, ry in ((-8, -4, 9, 6), (8, -4, 9, 6), (0, -2, 11, 6), (-4, -10, 9, 7), (5, -10, 9, 7)):
		svg.ellipse(x + dx, y + dy, rx, ry, "#5FA05A", "#2C563D", 1.4)
		svg.curve([(x + dx - 4, y + dy), (x + dx, y + dy - 2), (x + dx + 4, y + dy + 1)], "#A8D48A", 1.0, 0.9)
	svg.circle(x, y - 11, 8, "#9CCB72", "#3F7A55", 1.4)
	svg.curve([(x - 5, y - 11), (x - 1, y - 16), (x + 5, y - 13)], "#D2ECA8", 1.6)
	svg.curve([(x - 3, y - 7), (x + 2, y - 10), (x + 6, y - 9)], "#5FA05A", 1.2)


def flax_clump(svg, x, y, rng):
	svg.ellipse(x + 3, y + 1, 10, 4, SOOT_SOFT, opacity=0.3)
	for i in range(5):
		lean = (i - 2) * 4 + rng.uniform(-1.5, 1.5)
		tall = rng.uniform(16, 25)
		svg.path(f"M{x} {y} Q{x + lean * 0.3:.2f} {y - tall * 0.6:.2f} {x + lean:.2f} {y - tall:.2f}", "none", "#4F8A4E", 2.2)
		flower(svg, x + lean, y - tall, "#7FBCE0", 4.0)


def plant_rows(svg, u0, u1, v0, v1, rows, per_row, plant, rng):
	places = []
	for row in range(rows):
		v = v0 + (v1 - v0) * (row + 0.5) / rows
		for k in range(per_row):
			u = u0 + (u1 - u0) * (k + 0.5) / per_row
			places.append((u + rng.uniform(-0.025, 0.025), v + rng.uniform(-0.025, 0.025)))
	for u, v in sorted(places, key=lambda p: -(p[0] + p[1])):
		plant(svg, *at(u, v, 10), rng)


def fence_run(svg, start, end, rng, height=27):
	length = math.dist(start, end)
	count = max(1, round(length / 0.42))
	for h, thickness in ((height * 0.42, 5.0), (height * 0.76, 5.0)):
		a, b = at(start[0], start[1], h), at(end[0], end[1], h)
		svg.line([a, b], INK, thickness + 2.6)
		svg.line([a, b], "#C4865A", thickness)
		svg.line([(a[0], a[1] - 1.4), (b[0], b[1] - 1.4)], "#E6B184", 1.4)
	for i in range(count + 1):
		u = lerp(start[0], end[0], i / count)
		v = lerp(start[1], end[1], i / count)
		x, y = at(u, v)
		shadow_dot(svg, x, y, 6, 3)
		top = height + rng.uniform(-2, 3)
		box3(svg, u - 0.036, u + 0.036, v - 0.036, v + 0.036, 0, top, "#B9784C", INK, 1.6)
		if svg.winter:
			snow_blob(svg, x, y - top - 1, 6, 3.5)
		svg.line([at(u + 0.012, v - 0.036, 3), at(u + 0.012, v - 0.036, top - 5)], "#8A5238", 1.0)
		cx, cy = at(u, v, top)
		svg.circle(cx, cy - 1, 1.5, "#6E3F2C")


def scarecrow(svg, x, y, rng):
	shadow_dot(svg, x, y, 16, 7)
	svg.line([(x, y), (x, y - 70)], INK, 9)
	svg.line([(x, y), (x, y - 70)], "#B5754A", 5)
	svg.line([(x - 30, y - 50), (x + 30, y - 57)], INK, 8)
	svg.line([(x - 30, y - 50), (x + 30, y - 57)], "#B5754A", 4)
	for hx, hy, sign in ((x - 29, y - 50, -1), (x + 29, y - 57, 1)):
		for dy in (-5, 0, 5, 9):
			svg.line([(hx, hy), (hx + sign * rng.uniform(8, 12), hy + dy)], "#E0AA45", 2.0)
	coat = f"M{x - 13} {y - 62} L{x - 27} {y - 57} L{x - 25} {y - 45} L{x - 13} {y - 48} L{x - 16} {y - 24} L{x - 8} {y - 28} L{x - 2} {y - 22} L{x + 6} {y - 28} L{x + 15} {y - 24} L{x + 13} {y - 50} L{x + 26} {y - 51} L{x + 25} {y - 64} L{x + 12} {y - 65} Z"
	svg.path(coat, "#6FA8C9", "#2A3F5E", 2.0)
	svg.path(f"M{x + 2} {y - 64} L{x + 12} {y - 65} L{x + 13} {y - 50} L{x + 15} {y - 24} L{x + 6} {y - 28} Z", "#4B7BA3", opacity=0.85)
	svg.path(f"M{x - 9} {y - 44} h11 v10 h-11 Z", "#D9654F", "#6E2730", 1.4)
	svg.circle(x, y - 74, 13, "#FFE0A8", "#8A602C", 2.0)
	for dx in (-4.5, 4.5):
		svg.circle(x + dx, y - 74, 1.9, INK)
	svg.curve([(x - 5, y - 68), (x, y - 66), (x + 5, y - 68)], INK, 1.6)
	svg.ellipse(x, y - 83, 23, 7.5, "#E8B45A", "#8A602C", 2.0)
	svg.path(f"M{x - 12} {y - 85} Q{x - 11} {y - 101} {x} {y - 101} Q{x + 11} {y - 101} {x + 12} {y - 85} Q{x} {y - 81} {x - 12} {y - 85} Z", "#FFD983", "#8A602C", 2.0)
	svg.line([(x - 11, y - 88), (x + 11, y - 88)], "#D9654F", 4)


def barn(svg, rng):
	u0, u1, v0, v1, wall, rise = 1.64, 2.76, 1.62, 2.7, 90, 54
	cast_shadow(svg, u0, u1, v0, v1, 0.55)
	contact_shadow(svg, u0, u1, v0, v1)
	roof = Gabled(svg, u0, u1, v0, v1, wall, rise, 0.16, "v", 5.0, 11.0)
	front = wall_sw(v0, u1)
	side = wall_se(u0, v0)
	width, depth = u1 - u0, v1 - v0
	quad(svg, side, 0, depth, 0, wall, "#8E3F35", INK, 2.0)
	boards(svg, side, 0, depth, 10, wall, 0.13, "#98443A", rng)
	peak = [front(0, wall), at((u0 + u1) / 2, v0, wall + rise), front(width, wall)]
	gable = [front(0, 0), front(0, wall), peak[1], front(width, wall), front(width, 0)]
	svg.poly(gable, "#BF5B47", INK, 2.0)
	svg.clip(poly_d(gable))
	boards(svg, front, 0, width, 10, wall + rise, 0.13, "#C4604A", rng)
	svg.end()
	for surface, a0, a1, palette in (
		(wall_sw(v0 - 0.03, u1), -0.03, width + 0.03, ASHLAR),
		(wall_se(u0 - 0.03, v0), -0.03, depth + 0.02, tuple(tone(c, -0.24) for c in ASHLAR)),
	):
		stonework(svg, surface, a0, a1, 0, 13, 1, 0.2, palette, "#75636C", rng)
	for t in (0.02, width - 0.02):
		beam(svg, front, (t, 12), (t, wall), 7.0, FRAME, rng)
	beam(svg, side, (0.02, 12), (0.02, wall), 7.0, tone(FRAME, -0.25), rng)
	beam(svg, front, (0.0, wall), (width, wall), 6.0, FRAME, rng)
	svg.clip(poly_d(gable))
	for lower, opacity in ((27, 0.13), (19, 0.17)):
		for far in (True, False):
			line = roof.rake_line(far)
			svg.poly(line + [(x, y + lower) for x, y in reversed(line)], SHADOW, opacity=opacity)
	svg.end()
	door0, door1 = 0.24, 0.84
	quad(svg, front, door0 - 0.05, door1 + 0.05, 0, 66, FRAME, INK, 2.0)
	quad(svg, front, door0, door1, 0, 61, "#4A2A22", INK, 1.6)
	for a, b in ((door0, (door0 + door1) / 2 - 0.008), ((door0 + door1) / 2 + 0.008, door1)):
		boards(svg, front, a, b, 1, 59, 0.095, "#A9704C", rng, out=0.025, nails=False)
		quad(svg, front, a, b, 1, 59, "none", FRAME, 3.4, out=0.025)
		stroke(svg, front, ((a, 2), (b, 57)), FRAME, 3.6, out=0.025)
		stroke(svg, front, ((a, 57), (b, 2)), FRAME, 3.6, out=0.025)
	hx, hy = front(width / 2, 94)
	svg.path(f"M{hx - 14} {hy + 12} L{hx - 14} {hy - 6} Q{hx} {hy - 20} {hx + 14} {hy - 6} L{hx + 14} {hy + 12} Z", "#4A2A22", FRAME, 3.6)
	for _ in range(34):
		sx = hx + rng.uniform(-12, 12)
		svg.line([(sx, hy + 12), (sx + rng.uniform(-6, 6), hy + rng.uniform(-4, 8))], rng.choice(("#FFD983", "#E8B45A", "#C08B3E")), 1.8)
	window(svg, side, 0.42, 0.68, 34, 58, rng, rise=8, lit=0.7)
	roof.rake(12)
	roof.eave_band("#C08B3E", rng, straw=True)
	roof.body(STRAW, rng, 5, 8, straw=True)
	roof.barge("#B5754A")
	roof.ridge("#C9953F", 7)
	if svg.winter:
		roof.snow(0.55, 5)


def farm(winter=False):
	svg = Building(3, 340)
	svg.winter = winter
	wheat = stubble if winter else wheat_clump
	leafy = stubble if winter else cabbage
	blue = stubble if winter else flax_clump
	rng = seeded("farm")
	ground_patch(svg, (1.5, 1.5), 1.45, MEADOW, rng, EARTH, 28)
	ground_decor(
		svg, rng,
		((2.88, 1.66), (0.12, 1.0), (1.55, 0.1), (0.9, 0.1), (2.55, 0.12)),
		((0.12, 0.75, "#FFF0D0"), (1.3, 0.08, "#F4A0B0"), (2.9, 1.9, "#FFE3A3")),
	)
	fence_run(svg, (2.9, 0.12), (2.9, 1.55), rng)
	fence_run(svg, (2.9, 2.88), (1.5, 2.88), rng)
	fence_run(svg, (1.45, 2.88), (0.12, 2.88), rng)
	barn(svg, rng)
	soil_bed(svg, 1.68, 2.68, 0.3, 1.44, rng, 3)
	plant_rows(svg, 1.68, 2.68, 0.3, 1.44, 3, 3, wheat, rng)
	soil_bed(svg, 0.3, 1.44, 1.68, 2.68, rng, 3)
	plant_rows(svg, 0.3, 1.44, 1.68, 2.68, 3, 3, wheat, rng)
	scarecrow(svg, *at(0.92, 2.14), rng)
	soil_bed(svg, 0.3, 1.42, 0.3, 1.42, rng, 3)
	plant_rows(svg, 0.34, 1.38, 0.34, 0.66, 1, 3, blue, rng)
	plant_rows(svg, 0.34, 1.38, 0.74, 1.38, 2, 3, leafy, rng)
	sack(svg, *at(1.72, 0.14), "#E9D5B5", rng)
	sack(svg, *at(2.04, 0.12), "#D8B98C", rng)
	barrel(svg, 0.14, 1.66, 13, 28, rng, "#6FA8C9")
	for u, v in ((0.14, 2.2), (0.12, 2.6)):
		fence_run(svg, (u, v - 0.14), (u, v + 0.14), rng, 22)
	x, y = at(0.16, 0.34)
	for dx, dy, r in ((-9, 2, 11), (10, -6, 9)):
		shadow_dot(svg, x + dx, y + dy, r)
		svg.ellipse(x + dx, y + dy - r * 0.75, r, r * 0.85, "#F2913D", "#8E3F20", 1.8)
		svg.ellipse(x + dx, y + dy - r * 0.75, r * 0.45, r * 0.85, "none", "#C96A30", 1.6)
		svg.ellipse(x + dx - r * 0.45, y + dy - r * 1.1, r * 0.2, r * 0.3, "#FFC07A")
		svg.line([(x + dx, y + dy - r * 1.5), (x + dx + 3, y + dy - r * 2)], "#3F7A55", 3.4)
	drifts(svg, ((1.78, 0.2, 26, 9), (2.1, 0.18, 26, 9), (0.16, 0.34, 17, 11), (0.14, 1.66, 28, 11), (2.9, 1.9, 0, 15), (1.5, 0.06, 0, 16)))
	save_building(svg, "farm")


def fish(svg, x, y, length, angle, body, belly, line=INK):
	a = math.radians(angle)
	ca, sa = math.cos(a), math.sin(a)

	def p(px, py):
		return f"{x + (px * ca - py * sa) * length:.2f} {y + (px * sa + py * ca) * length:.2f}"
	svg.path(f"M{p(-0.3, 0)} Q{p(-0.45, -0.1)} {p(-0.55, -0.27)} Q{p(-0.48, 0)} {p(-0.55, 0.27)} Q{p(-0.45, 0.1)} {p(-0.3, 0)} Z", body, line, 1.6)
	svg.path(f"M{p(-0.33, 0)} C{p(-0.12, -0.34)} {p(0.32, -0.32)} {p(0.5, 0)} C{p(0.32, 0.32)} {p(-0.12, 0.34)} {p(-0.33, 0)} Z", body, line, 1.8)
	svg.path(f"M{p(-0.3, 0.03)} C{p(-0.08, 0.3)} {p(0.3, 0.28)} {p(0.48, 0.02)} C{p(0.2, 0.1)} {p(-0.08, 0.08)} {p(-0.3, 0.03)} Z", belly)
	svg.path(f"M{p(0.22, -0.2)} Q{p(0.1, 0)} {p(0.22, 0.2)}", "none", line, 1.2, 0.7)
	for px, py in ((-0.14, -0.08), (-0.02, -0.13), (0.02, 0.03), (-0.12, 0.07)):
		svg.path(f"M{p(px, py - 0.04)} Q{p(px - 0.06, py)} {p(px, py + 0.04)}", "none", tone(body, 0.4), 1.1, 0.9)
	ex, ey = p(0.33, -0.06).split()
	svg.circle(float(ex), float(ey), length * 0.055, "#FFFFFF", line, 0.9)
	svg.circle(float(ex) + 0.3, float(ey), length * 0.028, INK)


def piling(svg, u, v, h0, h1, radius, rng):
	x, y = at(u, v, h0)
	height = h1 - h0
	svg.path(f"M{x - radius} {y - height} L{x - radius} {y} A{radius} {radius / 2} 0 0 0 {x + radius} {y} L{x + radius} {y - height} Z", svg.gradient([(0, "#B5815A"), (1, "#63402E")], 0, 0, 1, 0), INK, 1.8)
	svg.line([(x - radius * 0.3, y - height + 4), (x - radius * 0.3, y - 2)], "#6E4430", 1.1)
	svg.ellipse(x, y - height, radius, radius / 2, "#D9A877", INK, 1.6)
	svg.ellipse(x, y - height, radius * 0.5, radius * 0.25, "none", "#8A5238", 1.0)
	for k in (0, 3.4):
		svg.path(f"M{x - radius} {y - height + 9 + k} Q{x} {y - height + 9 + k + radius * 0.7} {x + radius} {y - height + 9 + k}", "none", "#E9D5B5", 2.6)


def deck(svg, u0, u1, v0, v1, height, rng):
	for surface, length, shade in ((wall_sw(v0, u1), u1 - u0, 0.0), (wall_se(u0, v0), v1 - v0, -0.28)):
		quad(svg, surface, 0, length, 0, height, tone("#8A5A40", shade), INK, 2.0)
		for i in range(int(length / 0.2) + 1):
			a = min(0.06 + i * 0.2, length - 0.04)
			quad(svg, surface, a - 0.025, a + 0.025, 0, height - 5, tone("#5E3B2C", shade), out=0.0)
		quad(svg, surface, 0, length, height - 6, height, tone("#B98258", shade), INK, 1.6)
	count = 11
	step = (v1 - v0) / count
	for i in range(count):
		a, b = v0 + i * step, v0 + (i + 1) * step
		color = tone("#C9996B", rng.uniform(-0.13, 0.12))
		svg.iso_poly([(u0, a, height), (u1, a, height), (u1, b, height), (u0, b, height)], color, "#7A4E36", 1.6)
		svg.iso_line([(u0 + 0.05, a + step * 0.2, height), (u1 - 0.05, a + step * 0.2, height)], tone(color, 0.35), 1.3, 0.85)
		for _ in range(2):
			s = rng.uniform(u0 + 0.1, u1 - 0.5)
			svg.iso_line([(s, a + step * rng.uniform(0.4, 0.8), height), (s + rng.uniform(0.2, 0.45), a + step * rng.uniform(0.4, 0.8), height)], tone(color, -0.25), 1.0, 0.75)
		for u in (u0 + 0.05, u1 - 0.05):
			x, y = at(u, a + step * 0.5, height)
			svg.circle(x, y, 1.4, "#5E3626")


def net(svg, surface, t0, t1, h_top, h_bottom, rng, out=0.05):
	columns = 6
	rows = 4

	def point(i, j):
		s, d = i / columns, j / rows
		sag = math.sin(math.pi * s) * 9 * (0.4 + d)
		return surface(lerp(t0, t1, s), lerp(h_top, h_bottom, d) - sag, out)
	outline = [point(i, 0) for i in range(columns + 1)] + [point(columns, j) for j in range(1, rows + 1)]
	outline += [point(columns - i, rows) for i in range(1, columns + 1)] + [point(0, rows - j) for j in range(1, rows)]
	svg.poly(outline, "#7E9A8E", opacity=0.22)
	for i in range(-rows, columns + 1):
		for direction in (1, -1):
			path = []
			for j in range(rows + 1):
				k = i + j if direction > 0 else i + rows - j
				if 0 <= k <= columns:
					path.append(point(k, j))
			if len(path) > 1:
				svg.line(path, "#5E4A3A", 2.4, 0.55)
				svg.line(path, "#E6DCC0", 1.1, 0.95)
	svg.curve([point(i, 0) for i in range(columns + 1)], "#8A6A48", 3.0)
	for i in range(0, columns + 1, 2):
		x, y = point(i, 0)
		svg.circle(x, y + 1, 4.0, "#F2913D" if i % 4 else "#FFF0D0", INK, 1.3)
		svg.circle(x - 1.2, y - 0.2, 1.1, "#FFFFFF", opacity=0.8)


def rowboat(svg, u, v0, v1, rng):
	a, b = at(u, v0, 6), at(u, v1, 6)
	shadow_dot(svg, (a[0] + b[0]) / 2 - 8, (a[1] + b[1]) / 2 + 8, 32, 10)
	dx, dy = b[0] - a[0], b[1] - a[1]

	def p(s, lift):
		return f"{a[0] + dx * s:.2f} {a[1] + dy * s - lift:.2f}"
	hull = f"M{p(0, 14)} Q{p(0.16, -16)} {p(0.5, -17)} Q{p(0.86, -16)} {p(1.04, 16)} Q{p(0.5, 0)} {p(0, 14)} Z"
	svg.path(hull, svg.gradient([(0, "#D9745A"), (1, "#8E3F35")]), INK, 2.2)
	svg.path(f"M{p(0.08, 2)} Q{p(0.5, -10)} {p(0.95, 4)}", "none", "#F6E4C4", 3.0)
	svg.path(f"M{p(0.16, -7)} Q{p(0.5, -14)} {p(0.86, -6)}", "none", "#7C332C", 1.4)
	mouth = f"M{p(0, 14)} Q{p(0.5, 28)} {p(1.04, 16)} Q{p(0.5, -2)} {p(0, 14)} Z"
	svg.path(mouth, "#6E4430", INK, 2.0)
	svg.path(f"M{p(0.1, 12)} Q{p(0.5, 3)} {p(0.93, 13)}", "none", "#C98B5B", 3.0)
	for s in (0.32, 0.64):
		svg.path(f"M{p(s - 0.02, 8)} L{p(s + 0.04, 20)}", "none", INK, 7.0)
		svg.path(f"M{p(s - 0.02, 8)} L{p(s + 0.04, 20)}", "none", "#D9A877", 4.4)


def fish_barrel(svg, u, v, rng):
	barrel(svg, u, v, 15, 27, rng, "#6FA8C9")
	x, y = at(u, v, 27)
	for dx, angle, color in ((-7, -112, "#8FB8CC"), (5, -72, "#F29A5A"), (-1, -92, "#B5CBD6")):
		fish(svg, x + dx, y - 9, 24, angle, color, "#EAF4F6")
	svg.path(f"M{x - 13} {y} Q{x} {y + 8} {x + 13} {y}", "none", INK, 2.0)


def drying_rack(svg, u0, u1, v, base, rng):
	for u in (u1, u0):
		x, y = at(u, v, base)
		shadow_dot(svg, x, y, 7, 3.5)
		box3(svg, u - 0.035, u + 0.035, v - 0.035, v + 0.035, base, base + 62, "#A56A43", INK, 1.6)
	a, b = at(u1 + 0.07, v, base + 58), at(u0 - 0.07, v, base + 58)
	svg.line([a, b], INK, 7.4)
	svg.line([a, b], "#C4865A", 4.6)
	for i, (color, size) in enumerate((("#8FB8CC", 28), ("#F29A5A", 25), ("#9FC3A8", 29))):
		t = (i + 0.5) / 3
		x, y = lerp(a[0], b[0], t), lerp(a[1], b[1], t)
		svg.line([(x, y), (x, y + 8)], "#E9D5B5", 1.8)
		fish(svg, x, y + 8 + size * 0.5, size, -90, color, "#EAF4F6")


def fishing_house(winter=False):
	svg = Building(2, 320)
	svg.winter = winter
	rng = seeded("fishing_house")
	ground_patch(svg, (1.0, 1.0), 0.97, "#C9B48A", rng, "#B99E74")
	ground_decor(
		svg, rng,
		((1.93, 1.3, "#7DA85A", 20), (1.4, 1.95, "#7DA85A", 20), (1.92, 0.34, "#7DA85A", 20)),
		pebbles=((1.95, 0.55, 6), (0.55, 1.97, 6)),
	)
	u0, u1, v0, v1 = 0.58, 1.64, 0.76, 1.76
	base, wall, rise = 13, 94, 54
	cast_shadow(svg, 0.14, 1.88, 0.14, 1.88, 0.2, 0.05)
	contact_shadow(svg, 0.14, 1.88, 0.14, 1.88)
	piling(svg, 1.88, 1.88, 0, 40, 7, rng)
	piling(svg, 1.88, 0.95, 0, 30, 7, rng)
	piling(svg, 0.95, 1.9, 0, 30, 7, rng)
	deck(svg, 0.14, 1.86, 0.14, 1.86, base, rng)
	cast_shadow_on = [(u1, v0, base), (u0, v0, base), (u0 - 0.42, v0 + 0.12, base), (u0 - 0.42, v1 + 0.1, base), (u0, v1, base)]
	svg.iso_poly(cast_shadow_on, SHADOW, opacity=0.24)
	roof = Gabled(svg, u0, u1, v0, v1, base + wall, rise, 0.17, "v", 7.0, 12.0)
	front = wall_sw(v0, u1)
	side = wall_se(u0, v0)
	width, depth = u1 - u0, v1 - v0
	top = base + wall
	quad(svg, side, 0, depth, base, top, "#5F7F8C", INK, 2.0)
	boards(svg, side, 0, depth, base, top, 0.125, "#668896", rng)
	gable = [front(0, base), front(0, top), at((u0 + u1) / 2, v0, top + rise), front(width, top), front(width, base)]
	svg.poly(gable, "#9DC0C4", INK, 2.0)
	svg.clip(poly_d(gable))
	boards(svg, front, 0, width, base, top + rise, 0.125, "#A3C6C8", rng)
	svg.end()
	for t in (0.025, width - 0.025):
		beam(svg, front, (t, base), (t, top), 7.0, FRAME, rng)
	beam(svg, side, (depth - 0.02, base), (depth - 0.02, top), 7.0, tone(FRAME, -0.25), rng)
	beam(svg, front, (0.0, top - 3), (width, top - 3), 6.0, FRAME, rng)
	svg.clip(poly_d(gable))
	for lower, opacity in ((31, 0.11), (21, 0.15)):
		for far in (True, False):
			line = roof.rake_line(far)
			svg.poly(line + [(x, y + lower) for x, y in reversed(line)], SHADOW, opacity=opacity)
	svg.end()
	door_front = lambda t, h, out=0.0: front(t, h + base, out)
	door_side = lambda t, h, out=0.0: side(t, h + base, out)
	plank_door(svg, door_front, 0.12, 0.5, 58, "#D9654F", rng, 11)
	window(svg, door_front, 0.7, 0.9, 24, 49, rng, rise=8)
	window(svg, door_side, 0.12, 0.34, 28, 52, rng, rise=8, lit=0.7)
	roof.rake(12)
	roof.eave_band("#386672", rng)
	roof.body(TEAL, rng, 6, 10, shade=-0.05)
	roof.barge("#FFE9C4")
	roof.ridge("#35697A")
	if winter:
		roof.snow(0.5, 6)
	sx, sy = front(width / 2, top + 10, 0.11)
	svg.line([(sx - 18, sy - 26), (sx - 14, sy - 12)], INK, 2.0)
	svg.line([(sx + 18, sy - 26), (sx + 14, sy - 12)], INK, 2.0)
	svg.ellipse(sx + 3, sy + 5, 29, 18, SHADOW, opacity=0.28)
	svg.ellipse(sx, sy, 29, 19, "#B5754A", INK, 2.6)
	svg.ellipse(sx, sy, 24, 14.5, "#FFF0CF", "#8A5238", 1.8)
	fish(svg, sx + 2, sy, 37, -8, "#F2913D", "#FFD983")
	net(svg, side, 0.36, depth + 0.02, 66 + base, 10 + base, rng, 0.05)
	lx, ly = front(0.6, base + 56, 0.06)
	svg.glow(lx, ly, 20, 20, "#FFC35C", 0.5)
	svg.path(f"M{lx - 5} {ly - 7} L{lx + 5} {ly - 7} L{lx + 6} {ly + 7} L{lx - 6} {ly + 7} Z", "#FFD98A", INK, 1.8)
	svg.path(f"M{lx - 7} {ly - 7} Q{lx} {ly - 14} {lx + 7} {ly - 7} Z", IRON, INK, 1.6)
	piling(svg, 1.88, 0.14, 0, 34, 7.5, rng)
	drying_rack(svg, 1.18, 1.84, 0.3, base, rng)
	fish_barrel(svg, 0.34, 0.34, rng)
	piling(svg, 0.12, 1.88, 0, 34, 7.5, rng)
	rowboat(svg, 0.05, 0.78, 1.66, rng)
	piling(svg, 0.14, 0.14, 0, 30, 7.5, rng)
	x, y = at(0.62, 0.22, base)
	svg.ellipse(x, y - 2, 13, 6.5, "none", INK, 6.4)
	svg.ellipse(x, y - 2, 13, 6.5, "none", "#E9D5B5", 3.8)
	svg.ellipse(x, y - 4.5, 9, 4.5, "none", INK, 5.6)
	svg.ellipse(x, y - 4.5, 9, 4.5, "none", "#D8C39A", 3.2)
	drifts(svg, ((0.14, 0.14, 43, 8), (0.12, 1.88, 47, 8), (1.88, 0.14, 47, 8), (1.88, 1.88, 53, 8), (0.3, 1.1, base, 13), (1.5, 0.18, base, 16), (0.75, 0.5, base, 9), (0.02, 1.45, 24, 14), (1.45, 0.3, base + 62, 10)))
	save_building(svg, "fishing_house")


ROCK_SHADOW = "#7E6F89"
ROCK_MID = "#AC9C9E"
ROCK_LIGHT = "#D3C2B2"
ROCK_CREST = "#EBDDC9"


def facade(svg, face_v, rng):
	front = [(2.62, 0), (2.56, 62), (2.34, 100), (2.02, 116), (1.66, 126), (1.3, 112), (0.96, 104), (0.72, 72), (0.62, 0)]
	depth = 0.42
	face = [(u, face_v, h) for u, h in front]
	back = [(u, face_v + depth, h * 0.86 + 8 if h else 0) for u, h in front]
	for i in range(1, len(front) - 2):
		color = ROCK_CREST if front[i][0] > 1.6 else ROCK_LIGHT
		svg.iso_poly([face[i], face[i + 1], back[i + 1], back[i]], color)
	svg.iso_poly([face[7], face[8], back[8], back[7]], ROCK_SHADOW)
	svg.iso_poly(face, ROCK_MID)
	svg.iso_poly([face[0], face[1], face[2], (2.06, face_v, 66), (2.2, face_v, 0)], ROCK_LIGHT)
	svg.iso_poly([face[2], face[3], (2.06, face_v, 66)], tone(ROCK_LIGHT, -0.06))
	svg.iso_poly([face[6], face[7], face[8], (0.98, face_v, 0), (1.04, face_v, 70)], ROCK_SHADOW)
	svg.line([at(*p) for p in face[1:8]], ROCK_CREST, 3.0)
	for u, h, length in ((2.42, 46, 0.2), (2.3, 76, 0.16), (1.72, 108, 0.22), (1.14, 92, 0.14), (0.86, 40, 0.14)):
		svg.iso_line([(u, face_v, h), (u - length * 0.5, face_v, h - 7), (u - length, face_v, h - 5)], tone(ROCK_SHADOW, -0.15), 2.0, 0.8)
	outline = [at(*p) for p in [face[0], face[1], back[1], back[2], back[3], back[4], back[5], back[6], back[7], face[7], face[8]]]
	svg.line(outline, "#55465E", 2.4)
	for u, h, width in ((2.2, 104, 17), (1.0, 100, 15)):
		x, y = at(u, face_v + 0.12, h)
		if svg.winter:
			snow_blob(svg, x, y, width + 3, 8)
		else:
			svg.blob([(x - width, y), (x - width * 0.4, y - 7), (x + width * 0.6, y - 5), (x + width, y + 2), (x, y + 5)], "#8CB568", "#547E4C", 1.4)
	if svg.winter:
		crest = [at(*p) for p in [back[2], back[3], back[4], back[5], back[6]]]
		svg.line(crest, SNOW_LINE, 11)
		svg.line(crest, SNOW_WHITE, 8)


def timber(svg, a, b, thickness, color, rng):
	svg.line([(a[0] + 3, a[1] + 3), (b[0] + 3, b[1] + 3)], SHADOW, thickness, 0.4)
	svg.line([a, b], INK, thickness + 4)
	svg.line([a, b], color, thickness)
	nx, ny = -(b[1] - a[1]), b[0] - a[0]
	length = math.hypot(nx, ny) or 1.0
	nx, ny = nx / length, ny / length
	if ny > 0 or (ny == 0 and nx > 0):
		nx, ny = -nx, -ny
	svg.line([(a[0] + nx * thickness * 0.3, a[1] + ny * thickness * 0.3), (b[0] + nx * thickness * 0.3, b[1] + ny * thickness * 0.3)], tone(color, 0.35), thickness * 0.25)
	for offset in (-0.18, 0.12):
		points = []
		for i in range(5):
			t = i / 4
			wobble = thickness * (offset + rng.uniform(-0.06, 0.06))
			points.append((lerp(a[0], b[0], t) + nx * wobble, lerp(a[1], b[1], t) + ny * wobble))
		svg.curve(points, tone(color, -0.32), 1.2, 0.85)
	for t in (0.09, 0.91):
		x, y = lerp(a[0], b[0], t), lerp(a[1], b[1], t)
		svg.circle(x, y, 2.4, IRON, INK, 1.0)
		svg.circle(x - 0.7, y - 0.8, 0.8, "#E0D8D0")


def portal(svg, face_v, rng):
	front = wall_sw(face_v - 0.13, 2.02)
	width, height = 0.86, 80
	opening = [front(0.02, 0), front(0.02, height - 14), front(0.18, height), front(width - 0.18, height), front(width - 0.02, height - 14), front(width - 0.02, 0)]
	svg.poly(opening, svg.gradient([(0, "#1E1226"), (0.65, "#38223A"), (1, "#6A4440")]), INK, 3.0)
	for depth, shade in ((0.16, "#7A4A33"), (0.32, "#553428")):
		svg.line([front(0.12 + depth * 0.4, 0, -depth), front(0.12 + depth * 0.4, height - 16 - depth * 30, -depth), front(width - 0.12 - depth * 0.4, height - 16 - depth * 30, -depth), front(width - 0.12 - depth * 0.4, 0, -depth)], shade, 6.0 - depth * 6)
	svg.glow(*front(width / 2, 30, -0.2), 26, 26, "#FFB35C", 0.6)
	for t in (0.0, width):
		timber(svg, front(t, 0, 0.03), front(t, height - 2, 0.03), 12, "#B5754A", rng)
	timber(svg, front(-0.09, height, 0.05), front(width + 0.09, height, 0.05), 14, "#C4865A", rng)
	timber(svg, front(0.02, height - 27, 0.04), front(0.2, height - 6, 0.04), 7, "#A56A43", rng)
	timber(svg, front(width - 0.02, height - 27, 0.04), front(width - 0.2, height - 6, 0.04), 7, "#A56A43", rng)
	sx, sy = front(width / 2, height + 21, 0.08)
	svg.path(f"M{sx - 21} {sy - 14} h42 v27 h-42 Z", "#D9A877", INK, 2.4)
	for dy in (-5, 4):
		svg.line([(sx - 20, sy + dy), (sx + 20, sy + dy)], "#A8764E", 1.2)
	svg.line([(sx - 11, sy + 8), (sx + 8, sy - 8)], INK, 5.6)
	svg.line([(sx - 11, sy + 8), (sx + 8, sy - 8)], "#8A5238", 3.0)
	svg.path(f"M{sx - 2} {sy - 11} Q{sx + 12} {sy - 12} {sx + 14} {sy + 3} Q{sx + 8} {sy - 5} {sx - 2} {sy - 11} Z", "#C9CFD6", INK, 1.8)
	lx, ly = front(-0.02, 56, 0.14)
	svg.glow(lx, ly, 24, 24, "#FFC35C", 0.6)
	svg.path(f"M{lx - 6} {ly - 8} L{lx + 6} {ly - 8} L{lx + 7} {ly + 9} L{lx - 7} {ly + 9} Z", "#FFD98A", INK, 2.0)
	svg.path(f"M{lx - 8} {ly - 8} Q{lx} {ly - 17} {lx + 8} {ly - 8} Z", IRON, INK, 1.8)
	svg.line([(lx, ly - 7), (lx, ly + 8)], INK, 1.2)


def rails(svg, u, v0, v1, rng):
	count = int((v1 - v0) / 0.17)
	for i in range(count + 1):
		v = lerp(v0, v1, i / count)
		box3(svg, u - 0.22, u + 0.22, v - 0.035, v + 0.035, 0, 4, "#8E5D3E", "#4E2F25", 1.2)
	for offset in (-0.13, 0.13):
		a, b = at(u + offset, v0, 6), at(u + offset, v1, 6)
		svg.line([a, b], INK, 5.6)
		svg.line([a, b], "#A9A4B0", 3.0)
		svg.line([(a[0], a[1] - 1), (b[0], b[1] - 1)], "#E8E4EC", 1.0)


def rock_lump(svg, x, y, radius, rng, color="#B7A9A4"):
	shape = [(x - radius, y), (x - radius * 0.62, y - radius * 0.85), (x + radius * 0.2, y - radius), (x + radius, y - radius * 0.35), (x + radius * 0.6, y + radius * 0.25), (x - radius * 0.45, y + radius * 0.25)]
	own = tone(color, rng.uniform(-0.1, 0.1))
	svg.poly(shape, own, INK, 1.6)
	svg.poly([shape[0], shape[1], shape[2], (x, y - radius * 0.4)], tone(own, 0.3))
	svg.poly([(x, y - radius * 0.4), shape[3], shape[4]], tone(own, -0.26))
	svg.line([shape[1], shape[2]], "#FFF2E0", 1.2, 0.9)


def mine_cart(svg, u, v, rng):
	x, y = at(u, v)
	shadow_dot(svg, x, y, 30, 12)
	u0, u1, v0, v1 = u - 0.2, u + 0.2, v - 0.25, v + 0.25
	for wv in (v0 + 0.09, v1 - 0.09):
		wx, wy = at(u - 0.19, wv, 12)
		svg.circle(wx, wy, 8.5, "#5E5562", INK, 2.0)
		svg.circle(wx, wy, 3, "#CFC6BD", INK, 1.0)
	low, high = 14, 40
	grow = 0.05
	side = [at(u0, v0, low), at(u0, v1, low), at(u0 - grow, v1 + grow, high), at(u0 - grow, v0 - grow, high)]
	end = [at(u1, v0, low), at(u0, v0, low), at(u0 - grow, v0 - grow, high), at(u1 + grow, v0 - grow, high)]
	svg.iso_poly([(u1 + grow, v0 - grow, high), (u0 - grow, v0 - grow, high), (u0 - grow, v1 + grow, high), (u1 + grow, v1 + grow, high)], "#4A2A22", INK, 2.0)
	for du, dv, r in ((0.08, 0.12, 12), (-0.07, 0.08, 13), (0.08, -0.08, 12), (-0.04, -0.12, 14), (0.0, 0.0, 16)):
		cx, cy = at(u + du, v + dv, high + 2)
		rock_lump(svg, cx, cy, r, rng)
	svg.poly(side, "#8E5D3E", INK, 2.0)
	svg.poly(end, "#B5754A", INK, 2.0)
	for h in (low + 9, low + 17):
		svg.iso_line([(u0 - 0.012, v0, h), (u0 - 0.012, v1, h)], "#5E3626", 1.6)
		svg.iso_line([(u1, v0 - 0.012, h), (u0, v0 - 0.012, h)], "#7A4A33", 1.6)
	for points in ((at(u0 - grow, v0 - grow, high), at(u0 - grow, v1 + grow, high)), (at(u1 + grow, v0 - grow, high), at(u0 - grow, v0 - grow, high))):
		svg.line(list(points), INK, 6.6)
		svg.line(list(points), "#9A94A2", 3.6)
	for a, b in ((at(u0, v0 + 0.06, low), at(u0 - grow, v0 + 0.02, high)), (at(u0, v1 - 0.06, low), at(u0 - grow, v1 - 0.02, high))):
		svg.line([a, b], INK, 6.0)
		svg.line([a, b], "#9A94A2", 3.4)


def rubble_pile(svg, u, v, rng, scale=1.0):
	x, y = at(u, v)
	shadow_dot(svg, x, y + 4, 38 * scale, 15 * scale)
	for dx, dy, r in ((-6, -20, 13), (9, -18, 12), (-20, -6, 13), (2, -7, 15), (22, -5, 12), (-11, 5, 12), (12, 6, 13), (29, 8, 7), (-29, 6, 6), (1, -30, 10)):
		rock_lump(svg, x + dx * scale, y + dy * scale, r * scale, rng)


def cut_blocks(svg, u, v, rng):
	for du, dv, h in ((0.0, 0.0, 0), (0.0, 0.3, 0), (0.28, 0.14, 0), (0.04, 0.14, 17), (0.04, 0.0, 34)):
		color = tone("#D3C6B6", rng.uniform(-0.1, 0.06))
		box3(svg, u + du, u + du + 0.25, v + dv, v + dv + 0.27, h, h + 17, color, INK, 1.7)
		x, y = at(u + du + 0.12, v + dv, h + 8)
		svg.line([(x - 6, y - 2), (x + 3, y + 1)], tone(color, -0.3), 1.2)


def mine(winter=False):
	svg = Building(3, 340)
	svg.winter = winter
	rng = seeded("mine")
	ground_patch(svg, (1.5, 1.5), 1.45, "#BBA98F", rng, "#A8978A", 28)
	face_v = 1.62
	ground_decor(
		svg, rng,
		((2.86, 1.2), (0.14, 1.95), (2.0, 0.1), (0.14, 0.9)),
		pebbles=((2.84, 0.3, 7), (0.14, 1.5, 6), (1.0, 0.16, 5), (2.3, 0.18, 6)),
	)
	contact_shadow(svg, 0.62, 2.62, face_v, face_v + 0.42)
	facade(svg, face_v, rng)
	for u, v, r in ((2.66, 1.56, 11), (0.6, 1.54, 9)):
		rock_lump(svg, *at(u, v), r, rng)
	portal(svg, face_v, rng)
	rails(svg, 1.59, 0.14, face_v - 0.16, rng)
	cut_blocks(svg, 2.2, 0.5, rng)
	mine_cart(svg, 1.59, 0.72, rng)
	rubble_pile(svg, 0.62, 1.04, rng)
	barrel(svg, 2.5, 1.36, 13, 28, rng)
	x, y = at(0.38, 0.45)
	box3(svg, 0.24, 0.54, 0.3, 0.6, 0, 22, "#B5754A", INK, 1.8)
	svg.iso_line([(0.5, 0.3, 4), (0.28, 0.3, 18)], "#6E3F2C", 2.4)
	svg.iso_line([(0.24, 0.34, 4), (0.24, 0.56, 18)], "#5E3626", 2.4)
	timber(svg, (x + 30, y + 8), (x + 46, y - 30), 6, "#A56A43", rng)
	svg.path(f"M{x + 32} {y - 34} Q{x + 50} {y - 40} {x + 60} {y - 20} Q{x + 46} {y - 30} {x + 32} {y - 34} Z", "#C9CFD6", INK, 2.0)
	drifts(svg, ((2.34, 0.66, 51, 10), (2.5, 1.36, 28, 10), (0.4, 0.45, 22, 14), (0.62, 1.04, 30, 17), (1.59, 0.72, 46, 13), (2.3, 0.1, 0, 18), (0.1, 1.7, 0, 15)))
	save_building(svg, "mine")


def build_homestead():
	for winter in (False, True):
		mine(winter)
		cottage(winter)
		farm(winter)
		fishing_house(winter)
		for side in ("front", "back"):
			jetty(side, winter)


def jetty(side, winter=False):
	rng = seeded(f"jetty_{side}")
	u0, u1, v0, v1 = JETTY_PLANS[side]
	outer = u0 if side == "front" else u1
	svg = Building(2, 100)
	svg.view = JETTY_VIEWS[side]
	svg.winter = winter

	def post(u, v, top):
		x, y = at(u, v)
		svg.ellipse(x, y + 2, 11, 4.5, "#F4FBFF", opacity=0.75)
		svg.ellipse(x, y + 1, 7, 3, "#3F7FA6")
		piling(svg, u, v, 0, top, 5.5, rng)
	posts = [(outer, v0), (outer, v1)]
	if side == "back":
		for u, v in posts:
			post(u, v, 24)
	count = 6
	step = (u1 - u0) / count
	for i in range(count):
		a, b = u0 + i * step, u0 + (i + 1) * step
		far = (i + 0.5) / count
		reach = 1 - far if side == "front" else far
		height = JETTY_DECK - 6 * reach
		color = tone("#C9996B", rng.uniform(-0.13, 0.1))
		svg.iso_poly([(b - 0.008, v0, height - 5), (a + 0.008, v0, height - 5), (a + 0.008, v0, height), (b - 0.008, v0, height)], tone(color, -0.2), "#4E2F25", 1.2)
		svg.iso_poly([(a + 0.008, v0, height - 5), (a + 0.008, v1, height - 5), (a + 0.008, v1, height), (a + 0.008, v0, height)], tone(color, -0.38), "#4E2F25", 1.2)
		svg.iso_poly([(a + 0.008, v0, height), (b - 0.008, v0, height), (b - 0.008, v1, height), (a + 0.008, v1, height)], color, "#6E4430", 1.4)
		svg.iso_line([(a + step * 0.3, v0 + 0.05, height), (a + step * 0.3, v1 - 0.05, height)], tone(color, 0.35), 1.2, 0.85)
		for v in (v0 + 0.06, v1 - 0.06):
			x, y = at(a + step * 0.55, v, height)
			svg.circle(x, y, 1.3, "#5E3626")
		if winter and i % 2 == 0:
			x, y = at(a + step * 0.5, lerp(v0, v1, rng.uniform(0.25, 0.75)), height)
			snow_blob(svg, x, y, 11, 4.5)
	if side == "front":
		for u, v in posts:
			post(u, v, 22)
	svg.save(f"world/jetty_{side}{'_winter' if winter else ''}.svg")
