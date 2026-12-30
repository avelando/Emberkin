import math
import random

from svg import poly_d, smooth_d, ellipse_d
from iso import at

SOOT = "#3A2233"
GLINT = "#FFF8E8"
SHADE = "#3D2A55"


def rgb(color):
	return tuple(int(color[i:i + 2], 16) for i in (1, 3, 5))


def blend(a, b, amount):
	first, second = rgb(a), rgb(b)
	return "#" + "".join(f"{round(x + (y - x) * amount):02X}" for x, y in zip(first, second))


def tone(color, amount):
	return blend(color, GLINT if amount > 0 else SOOT, min(abs(amount), 1.0))


def seeded(name):
	return random.Random(name)


def wall_sw(v, u_right_origin):
	def surface(t, h, out=0.0):
		return at(u_right_origin - t, v - out, h)
	return surface


def wall_se(u, v_left_origin):
	def surface(t, h, out=0.0):
		return at(u - out, v_left_origin + t, h)
	return surface


def floor(h=0.0):
	def surface(u, v, out=0.0):
		return at(u, v, h + out)
	return surface


def lerp(a, b, t):
	return a + (b - a) * t


def project(surface, coords, out=0.0):
	return [surface(a, b, out) for a, b in coords]


def quad(svg, surface, a0, a1, b0, b1, fill, line=None, width=1.6, opacity=1.0, out=0.0):
	svg.poly(project(surface, ((a0, b0), (a1, b0), (a1, b1), (a0, b1)), out), fill, line, width, opacity)


def stroke(svg, surface, coords, color, width, opacity=1.0, out=0.0):
	svg.line(project(surface, coords, out), color, width, opacity)


def gradient_quad(svg, surface, a0, a1, b0, b1, top, bottom, out=0.0):
	quad(svg, surface, a0, a1, b0, b1, svg.gradient([(0, top), (1, bottom)]), out=out)


def speckles(svg, surface, a0, a1, b0, b1, count, colors, rng, size=(0.8, 1.9), opacity=0.55):
	for _ in range(count):
		x, y = surface(rng.uniform(a0, a1), rng.uniform(b0, b1))
		radius = rng.uniform(*size)
		svg.ellipse(x, y, radius * 1.3, radius, rng.choice(colors), opacity=opacity)


def blotch(svg, surface, a, b, ra, rb, fill, rng, opacity=0.3, points=9):
	shape = []
	for i in range(points):
		angle = math.tau * i / points
		reach = rng.uniform(0.65, 1.15)
		shape.append(surface(a + math.cos(angle) * ra * reach, b + math.sin(angle) * rb * reach))
	svg.path(smooth_d(shape), fill, opacity=opacity)


def fade_band(svg, surface, a0, a1, b_from, b_to, color, opacity, steps=4):
	for step in range(steps):
		edge = lerp(b_from, b_to, 1.0 - step / steps)
		quad(svg, surface, a0, a1, b_from, edge, color, opacity=opacity / steps * 1.5)


def stonework(svg, surface, a0, a1, b0, b1, rows, stone_width, palette, mortar, rng, out=0.0, rim=1.4):
	quad(svg, surface, a0, a1, b0, b1, mortar, tone(mortar, -0.35), 2.0, out=out)
	row_height = (b1 - b0) / rows
	for row in range(rows):
		low = b0 + row * row_height
		start = a0
		first = stone_width * (0.5 if row % 2 else 1.0)
		while start < a1 - 0.02:
			width = first if start == a0 else stone_width * rng.uniform(0.75, 1.3)
			end = min(start + width, a1)
			if a1 - end < stone_width * 0.35:
				end = a1
			inset_a = min(0.014, (end - start) * 0.12)
			inset_b = row_height * 0.09
			lo, hi = start + inset_a, end - inset_a
			span = hi - lo
			jitter = lambda: rng.uniform(-0.08, 0.08) * row_height
			shape = [
				(lo, low + inset_b + row_height * 0.22 + jitter()),
				(lo + span * 0.18, low + inset_b),
				(lo + span * 0.8, low + inset_b + jitter() * 0.5),
				(hi, low + inset_b + row_height * 0.28 + jitter()),
				(hi - span * 0.02, low + row_height - inset_b - row_height * 0.18 + jitter()),
				(lo + span * 0.72, low + row_height - inset_b),
				(lo + span * 0.2, low + row_height - inset_b + jitter() * 0.5),
				(lo, low + row_height * 0.68 + jitter()),
			]
			color = rng.choice(palette)
			outline = smooth_d(project(surface, shape, out), True, 0.55)
			svg.path(outline, color, tone(color, -0.42), rim)
			stroke(svg, surface, ((lo + span * 0.14, low + row_height * 0.68), (lo + span * 0.25, low + row_height - inset_b - 2), (lo + span * 0.68, low + row_height - inset_b - 2)), tone(color, 0.55), 1.7, 0.85, out)
			stroke(svg, surface, ((lo + span * 0.25, low + inset_b + 2), (lo + span * 0.8, low + inset_b + 2)), tone(color, -0.3), 1.8, 0.6, out)
			start = end


def boards(svg, surface, a0, a1, b0, b1, board, color, rng, out=0.0, nails=True):
	count = max(1, round((a1 - a0) / board))
	step = (a1 - a0) / count
	for i in range(count):
		left, right = a0 + i * step, a0 + (i + 1) * step
		own = tone(color, rng.uniform(-0.13, 0.12))
		quad(svg, surface, left, right, b0, b1, own, out=out)
		stroke(svg, surface, ((left, b0), (left, b1)), tone(color, -0.5), 1.9, 0.9, out)
		stroke(svg, surface, ((left + step * 0.14, b0), (left + step * 0.14, b1)), tone(own, 0.3), 1.4, 0.8, out)
		for _ in range(2):
			a = left + step * rng.uniform(0.3, 0.8)
			low = lerp(b0, b1, rng.uniform(0.02, 0.5))
			high = low + (b1 - b0) * rng.uniform(0.2, 0.45)
			bend = step * rng.uniform(-0.14, 0.14)
			svg.curve(project(surface, ((a, low), (a + bend, (low + high) / 2), (a, high)), out), tone(own, -0.28), 1.1, 0.75)
		if rng.random() < 0.35:
			x, y = surface(left + step * 0.55, lerp(b0, b1, rng.uniform(0.25, 0.75)), out)
			svg.ellipse(x, y, 2.3, 3.3, tone(own, -0.3))
			svg.ellipse(x, y, 4.2, 6.0, "none", tone(own, -0.2), 1.0, 0.7)
		if nails:
			for b in (b0 + 4, b1 - 4):
				x, y = surface(left + step * 0.5, b, out)
				svg.circle(x, y, 1.6, tone(color, -0.6))
				svg.circle(x - 0.5, y - 0.6, 0.6, GLINT, opacity=0.8)


def plaster(svg, surface, a0, a1, b0, b1, top, bottom, rng, patches=(), edge=SOOT):
	quad(svg, surface, a0, a1, b0, b1, svg.gradient([(0, top), (1, bottom)]), edge, 2.0)
	for _ in range(9):
		color = tone(top, 0.45) if rng.random() < 0.5 else tone(bottom, -0.14)
		blotch(svg, surface, rng.uniform(a0 + 0.12, a1 - 0.12), rng.uniform(b0 + 12, b1 - 12), rng.uniform(0.07, 0.15), rng.uniform(5, 11), color, rng, 0.45)
	speckles(svg, surface, a0 + 0.04, a1 - 0.04, b0 + 4, b1 - 4, 46, (tone(bottom, -0.25), tone(top, 0.6)), rng, (0.6, 1.3), 0.7)
	for _ in range(2):
		a = rng.uniform(a0 + 0.15, a1 - 0.15)
		b = rng.uniform(b0 + 20, b1 - 24)
		path = [(a, b)]
		for _ in range(3):
			a += rng.uniform(-0.03, 0.04)
			b -= rng.uniform(3, 7)
			path.append((a, b))
		stroke(svg, surface, path, tone(bottom, -0.3), 1.1, 0.7)
	for a, b in patches:
		blotch(svg, surface, a, b, 0.11, 10, tone(bottom, -0.16), rng, 0.95)
		for row, shift in enumerate((-0.035, 0.02, -0.02)):
			low = b - 8 + row * 5.6
			for k in range(2):
				start = a - 0.075 + shift + k * 0.078
				quad(svg, surface, start, start + 0.068, low, low + 4.6, rng.choice(("#C9745A", "#B8604C", "#D58A68")), "#7C3E38", 0.9)


def beam(svg, surface, start, end, thickness, color, rng, out=0.02, nails=True):
	(a0, b0), (a1, b1) = start, end
	p, q = surface(a0, b0, out), surface(a1, b1, out)
	svg.line([(p[0] + 1.5, p[1] + 3), (q[0] + 1.5, q[1] + 3)], SHADE, thickness, 0.28)
	svg.line([p, q], tone(color, -0.55), thickness + 3.2)
	svg.line([p, q], color, thickness)
	nx, ny = -(q[1] - p[1]), q[0] - p[0]
	length = math.hypot(nx, ny) or 1.0
	nx, ny = nx / length, ny / length
	if ny > 0 or (ny == 0 and nx > 0):
		nx, ny = -nx, -ny
	shift = thickness * 0.28
	svg.line([(p[0] + nx * shift, p[1] + ny * shift), (q[0] + nx * shift, q[1] + ny * shift)], tone(color, 0.35), thickness * 0.24, 0.9)
	points = []
	for i in range(5):
		t = i / 4
		wobble = rng.uniform(-0.14, 0.14) * thickness
		points.append((lerp(p[0], q[0], t) + nx * wobble, lerp(p[1], q[1], t) + ny * wobble))
	svg.curve(points, tone(color, -0.3), 1.1, 0.8)
	if nails:
		for t in (0.07, 0.93):
			x, y = lerp(p[0], q[0], t), lerp(p[1], q[1], t)
			svg.circle(x, y, 1.9, tone(color, -0.65))
			svg.circle(x - 0.6, y - 0.7, 0.7, GLINT, opacity=0.8)


def box3(svg, u0, u1, v0, v1, h0, h1, color, edge=None, width=1.8):
	edge = edge or tone(color, -0.55)
	svg.iso_poly([(u1, v0, h0), (u0, v0, h0), (u0, v0, h1), (u1, v0, h1)], tone(color, 0.06), edge, width)
	svg.iso_poly([(u0, v0, h0), (u0, v1, h0), (u0, v1, h1), (u0, v0, h1)], tone(color, -0.24), edge, width)
	svg.iso_poly([(u0, v0, h1), (u1, v0, h1), (u1, v1, h1), (u0, v1, h1)], tone(color, 0.3), edge, width)


def shingles(svg, surface, rows, columns, palette, rng, rounded=True, rim=1.3):
	for row in range(rows):
		low = row / rows
		high = min((row + 1.25) / rows, 1.0)
		step = 1.0 / columns
		offset = step * 0.5 if row % 2 else 0.0
		for column in range(-1, columns + 1):
			s0 = max(column * step + offset, 0.0)
			s1 = min((column + 1) * step + offset, 1.0)
			if s1 - s0 < step * 0.12:
				continue
			sag = rng.uniform(-0.09, 0.09) / rows
			drop = (0.34 if rounded else 0.08) / rows
			width = s1 - s0
			shape = [
				(s0, high), (s1, high), (s1, low + drop + sag),
				(s1 - width * 0.14, low + drop * 0.25 + sag), (s0 + width * 0.5, low + sag),
				(s0 + width * 0.14, low + drop * 0.25 + sag), (s0, low + drop + sag),
			]
			points = [surface(s, d) for s, d in shape]
			svg.path(poly_d([(x + 0.6, y + 3.6) for x, y in points]), SOOT, opacity=0.3)
			color = rng.choice(palette)
			svg.path(poly_d(points), color, tone(color, -0.45), rim)
			lip = [surface(s0 + width * 0.12, low + drop + sag), surface(s0 + width * 0.5, low + 0.16 / rows + sag), surface(s1 - width * 0.2, low + drop * 0.8 + sag)]
			svg.curve(lip, tone(color, 0.34), 1.6, 0.8)
			if rng.random() < 0.18:
				x, y = surface(s0 + width * rng.uniform(0.3, 0.7), low + rng.uniform(0.35, 0.6) / rows)
				svg.ellipse(x, y, 3.2, 2.0, rng.choice((tone(color, -0.3), "#8CA05A")), opacity=0.75)


def thatch(svg, surface, rows, palette, rng, teeth=13):
	for row in range(rows):
		low = row / rows
		high = min((row + 1.3) / rows, 1.0)
		color = palette[row % len(palette)]
		shape = [(0.0, high), (1.0, high)]
		for i in range(teeth * 2, -1, -1):
			depth = rng.uniform(-0.16, 0.02) if i % 2 else rng.uniform(0.12, 0.28)
			shape.append((i / (teeth * 2), low + depth / rows))
		points = [surface(s, d) for s, d in shape]
		svg.path(poly_d([(x + 1, y + 4) for x, y in points]), SOOT, opacity=0.28)
		svg.path(poly_d(points), color, tone(color, -0.45), 1.5)
		for _ in range(46):
			s = rng.uniform(0.02, 0.98)
			d = low + rng.uniform(0.12, 0.95) / rows
			length = rng.uniform(0.25, 0.55) / rows
			shade = tone(color, rng.choice((-0.3, -0.2, 0.4, 0.55)))
			svg.line([surface(s, min(d + length, 1.0)), surface(s + rng.uniform(-0.012, 0.012), d)], shade, 1.3, 0.9)


def ground_patch(svg, centre, radius, fill, rng, inner=None, points=22):
	u, v = centre
	def ring(scale):
		shape = []
		for i in range(points):
			angle = math.tau * i / points
			reach = rng.uniform(0.9, 1.07) * scale
			cu, cv = math.cos(angle), math.sin(angle)
			limit = max(abs(cu), abs(cv)) ** 0.62
			shape.append(at(u + cu / limit * radius * reach, v + cv / limit * radius * reach))
		return smooth_d(shape)
	svg.path(ring(1.06), fill, opacity=0.45)
	svg.path(ring(0.96), fill, opacity=0.9)
	if inner:
		svg.path(ring(0.72), inner, opacity=0.6)
	for _ in range(70):
		x, y = at(u + rng.uniform(-radius, radius) * 0.9, v + rng.uniform(-radius, radius) * 0.9)
		size = rng.uniform(0.9, 2.4)
		svg.ellipse(x, y, size * 1.5, size * 0.8, tone(fill, rng.choice((-0.2, -0.12, 0.3))), opacity=0.8)


def cast_shadow(svg, u0, u1, v0, v1, reach, skew=0.12):
	for scale, opacity in ((1.0, 0.11), (0.82, 0.1), (0.62, 0.1)):
		far = reach * scale
		svg.iso_poly([
			(u1, v0, 0), (u0, v0, 0), (u0 - far, v0 + skew * scale, 0), (u0 - far, v1 + skew * scale, 0),
			(u0, v1, 0), (u1, v1, 0),
		], SHADE, opacity=opacity)


def contact_shadow(svg, u0, u1, v0, v1):
	for grow, opacity in ((0.11, 0.1), (0.06, 0.14), (0.025, 0.2)):
		svg.iso_poly([(u0 - grow, v0 - grow, 0), (u1 + grow, v0 - grow, 0), (u1 + grow, v1 + grow, 0), (u0 - grow, v1 + grow, 0)], SOOT, opacity=opacity)


def blades(svg, x, y, color, rng, height=13.0, count=5):
	for i in range(count):
		lean = (i - (count - 1) / 2) * 3.2 + rng.uniform(-1.5, 1.5)
		tall = height * rng.uniform(0.65, 1.1) * (1.0 - abs(lean) / 30.0)
		base = x + lean * 0.35
		own = tone(color, rng.uniform(-0.1, 0.18))
		svg.path(
			f"M{base - 2.2:.2f} {y:.2f} Q{base + lean * 0.3 - 1:.2f} {y - tall * 0.6:.2f} {base + lean:.2f} {y - tall:.2f} "
			f"Q{base + lean * 0.4 + 2:.2f} {y - tall * 0.5:.2f} {base + 2.2:.2f} {y:.2f} Z",
			own, tone(color, -0.4), 1.0,
		)


def tuft(svg, u, v, rng, color="#69A452", height=13.0):
	x, y = at(u, v)
	svg.ellipse(x + 2, y, 11, 4, SHADE, opacity=0.2)
	blades(svg, x, y + 1, color, rng, height)


def flower(svg, x, y, petal, radius=3.0):
	for i in range(5):
		angle = math.tau * i / 5
		svg.circle(x + math.cos(angle) * radius * 0.8, y + math.sin(angle) * radius * 0.6, radius * 0.62, petal, tone(petal, -0.35), 0.8)
	svg.circle(x, y, radius * 0.45, "#FFD15C")


def pebble(svg, x, y, radius, color, rng):
	svg.ellipse(x + 1.5, y + radius * 0.35, radius * 1.15, radius * 0.45, SHADE, opacity=0.25)
	shape = [(x + math.cos(math.tau * i / 7) * radius * rng.uniform(0.85, 1.15), y - radius * 0.3 + math.sin(math.tau * i / 7) * radius * 0.65 * rng.uniform(0.85, 1.1)) for i in range(7)]
	svg.path(smooth_d(shape), color, tone(color, -0.45), 1.4)
	svg.ellipse(x - radius * 0.25, y - radius * 0.62, radius * 0.42, radius * 0.2, tone(color, 0.45))


def leaves(svg, x, y, radius, color, rng, blooms=None):
	svg.ellipse(x + 2, y + 1, radius * 1.3, radius * 0.45, SHADE, opacity=0.25)
	for dx, dy, k in ((-0.75, -0.5, 0.7), (0.75, -0.5, 0.72), (0.0, -0.95, 0.85), (0.0, -0.3, 0.8)):
		svg.circle(x + dx * radius, y + dy * radius, radius * k, tone(color, -0.12), tone(color, -0.5), 1.5)
	for _ in range(16):
		px = x + rng.uniform(-1.0, 1.0) * radius
		py = y - radius * 0.75 + rng.uniform(-0.8, 0.5) * radius
		amount = 0.28 if py < y - radius * 0.8 else -0.05
		svg.ellipse(px, py, 3.4, 2.2, tone(color, amount))
	if blooms:
		for dx, dy in ((-0.8, -0.7), (0.15, -1.35), (0.85, -0.45), (-0.1, -0.45)):
			flower(svg, x + dx * radius, y + dy * radius, blooms, 3.2)


def crag(svg, x, y, width, height, rng, cap=None):
	def jitter(px, py):
		return (x + px * width + rng.uniform(-0.05, 0.05) * width, y + py * height + rng.uniform(-0.05, 0.05) * height)
	shape = [jitter(*p) for p in ((-0.48, 0.0), (-0.52, -0.42), (-0.32, -0.82), (-0.04, -1.0), (0.28, -0.88), (0.5, -0.52), (0.47, -0.04), (0.16, 0.08), (-0.2, 0.07))]
	spine = jitter(-0.02, -0.56)
	foot = jitter(0.06, 0.07)
	base = rng.choice(("#AE9D9B", "#A5959B", "#B8A69A"))
	svg.poly(shape, base)
	svg.poly([shape[0], shape[1], shape[2], shape[3], spine, foot, shape[8]], tone(base, 0.28))
	svg.poly([shape[3], shape[4], shape[5], shape[6], shape[7], foot, spine], "#776880")
	svg.poly([shape[2], shape[3], shape[4], spine], tone(base, 0.52))
	svg.line([shape[1], shape[2], shape[3]], "#FBF0E2", 2.0, 0.85)
	svg.line([spine, foot], "#5E4E66", 1.6, 0.9)
	for _ in range(3):
		px, py = x + rng.uniform(-0.38, -0.06) * width, y - rng.uniform(0.12, 0.6) * height
		svg.line([(px, py), (px + width * 0.12, py + height * 0.03), (px + width * 0.2, py - height * 0.02)], "#7C6B78", 1.6, 0.85)
		svg.line([(px, py + 2.2), (px + width * 0.12, py + height * 0.03 + 2.2)], "#F6EADC", 1.2, 0.7)
	for _ in range(3):
		px, py = x + rng.uniform(0.1, 0.38) * width, y - rng.uniform(0.12, 0.6) * height
		svg.line([(px, py), (px - 2, py + height * 0.09), (px + 2, py + height * 0.16)], "#4E4058", 1.4, 0.8)
	for _ in range(9):
		px, py = x + rng.uniform(-0.36, 0.34) * width, y - rng.uniform(0.05, 0.7) * height
		svg.ellipse(px, py, 1.6, 1.2, rng.choice(("#EFE2D4", "#6E5F74", "#CDBBAE")))
	svg.poly(shape, "none", "#4E4058", 1.8)
	if cap == "grass":
		top = [shape[2], shape[3], shape[4], jitter(0.14, -0.74), jitter(0.0, -0.8), jitter(-0.16, -0.72)]
		svg.blob(top, "#8CBB66", "#4F7A48", 1.4, tension=0.7)
		blades(svg, x - width * 0.14, y - height * 0.8, "#86B45E", rng, height * 0.14, 3)
		blades(svg, x + width * 0.14, y - height * 0.84, "#74A254", rng, height * 0.12, 3)
	elif cap == "snow":
		top = [shape[1], shape[2], shape[3], shape[4], shape[5], jitter(0.3, -0.56), jitter(0.14, -0.7), jitter(-0.02, -0.52), jitter(-0.18, -0.68), jitter(-0.34, -0.5)]
		svg.blob(top, "#F4F8FF", "#8FA3C4", 1.6, tension=0.6)
		svg.curve([shape[3], shape[4], shape[5]], "#C9DAF0", 2.6)


def shadow_dot(svg, x, y, rx, ry=None):
	svg.ellipse(x + rx * 0.3, y + 1, rx * 1.2, ry or rx * 0.45, SHADE, opacity=0.24)
