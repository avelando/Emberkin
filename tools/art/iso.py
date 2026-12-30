import math

from svg import Svg, poly_d, smooth_d, capsule_d, ellipse_d

WOOD = ("#C98B5B", "#A56A43", "#7A4A33", "#4E2E24")
TIMBER = ("#A56A43", "#7A4A33", "#5E3626", "#3F231A")
CREAM = ("#FFF3DC", "#E9D5B5", "#C9AE8C", "#8E6F5A")
STONE = ("#CFC6BD", "#B9AFA8", "#8D8490", "#5E5562")
ROOF = ("#D9654F", "#B14A45", "#8C3436", "#6E2730")
BLUE = ("#6FA8C9", "#4B7BA3", "#3A628A", "#2A3F5E")
LEAF = ("#8CC56B", "#5FA05A", "#3F7A55", "#2C563D")
STRAW = ("#FFD983", "#E8B45A", "#C08B3E", "#8A602C")
PINK = ("#E8A0A8", "#CF7D8B", "#A95C6C", "#7C3E50")
EMBER = ("#F2703D", "#FFB347", "#FFE3A3", "#A8402A")
GLASS = "#FFD98A"
SHADOW = "#3D3A5C"
LINE = 2.6

MARGIN = 8


def at(u, v, h=0.0):
	return ((v - u) * 64, -(u + v) * 32 - h)


class Building(Svg):
	def __init__(self, size, height, scale=2):
		super().__init__(-size * 64 - MARGIN, -height + MARGIN, size * 128 + MARGIN * 2, height, scale)
		self.size = size
		self.weight = (0.9, 1.4)

	def ground(self, fill, edge, inset=0.0):
		n = self.size - inset
		points = [at(inset, inset), at(n, inset), at(n, n), at(inset, n)]
		self.poly(points, fill, edge, LINE)

	def iso_poly(self, coords, fill="none", line=None, width=LINE, opacity=1.0):
		self.poly([at(*c) for c in coords], fill, line, width, opacity)

	def iso_line(self, coords, color, width, opacity=1.0):
		self.line([at(*c) for c in coords], color, width, opacity)

	def shadow(self, u0, u1, v0, v1, opacity=0.18):
		self.iso_poly([(u0, v0, 0), (u1, v0, 0), (u1, v1, 0), (u0, v1, 0)], SHADOW, opacity=opacity)

	def box(self, u0, u1, v0, v1, h0, h1, colors, top=True, line=None):
		lit, shade, edge = colors
		line = line or edge
		self.iso_poly([(u1, v0, h0), (u0, v0, h0), (u0, v0, h1), (u1, v0, h1)], lit, line)
		self.iso_poly([(u0, v0, h0), (u0, v1, h0), (u0, v1, h1), (u0, v0, h1)], shade, line)
		if top:
			self.iso_poly([(u0, v0, h1), (u1, v0, h1), (u1, v1, h1), (u0, v1, h1)], lit, line)

	def cylinder(self, u, v, h, radius, height, side, top, edge):
		x, y = at(u, v, h)
		ry = radius / 2
		self.path(
			f"M{x - radius} {y - height} L{x - radius} {y} A{radius} {ry} 0 0 0 {x + radius} {y} L{x + radius} {y - height} Z",
			side, edge, LINE,
		)
		self.ellipse(x, y - height, radius, ry, top, edge, LINE)

	def post(self, u, v, h0, h1, width, color, edge):
		a, b = at(u, v, h0), at(u, v, h1)
		self.line([a, b], edge, width + LINE * 2)
		self.line([a, b], color, width)

	def beam(self, start, end, width, color, edge):
		a, b = at(*start), at(*end)
		self.line([a, b], edge, width + LINE * 2)
		self.line([a, b], color, width)

	def log(self, start, end, radius, colors=WOOD, rings=True):
		a, b = at(*start), at(*end)
		self.line([a, b], colors[3], radius * 2 + LINE * 2)
		self.line([a, b], colors[1], radius * 2)
		self.line([(a[0], a[1] - radius * 0.45), (b[0], b[1] - radius * 0.45)], colors[0], radius * 0.55)
		if rings:
			self.circle(a[0], a[1], radius, "#EBC08C", colors[3], LINE)
			self.circle(a[0], a[1], radius * 0.45, "none", colors[0], 1.6)


class Face:
	def __init__(self, svg, side, fixed, start, end):
		self.svg = svg
		self.side = side
		self.fixed = fixed
		self.start = start
		self.end = end

	def point(self, t, h):
		if self.side == "sw":
			return at(self.end - t, self.fixed, h)
		return at(self.fixed, self.start + t, h)

	def poly(self, coords, fill="none", line=None, width=LINE, opacity=1.0):
		self.svg.poly([self.point(*c) for c in coords], fill, line, width, opacity)

	def line(self, coords, color, width, opacity=1.0):
		self.svg.line([self.point(*c) for c in coords], color, width, opacity)

	def rect(self, t0, t1, h0, h1, fill, line=None, width=LINE, opacity=1.0):
		self.poly([(t0, h0), (t1, h0), (t1, h1), (t0, h1)], fill, line, width, opacity)

	def arch(self, t0, t1, h0, h1, rise, fill, line=None, width=LINE):
		mid = (t0 + t1) / 2
		half = (t1 - t0) / 2
		coords = [(t0, h0)]
		for i in range(13):
			angle = math.pi * (1 - i / 12)
			coords.append((mid + half * math.cos(angle), h1 - rise + rise * math.sin(angle)))
		coords.append((t1, h0))
		self.poly(coords, fill, line, width)

	def window(self, t0, t1, h0, h1, frame=CREAM, glass=GLASS, box=False, shutters=None):
		mid = (t0 + t1) / 2
		pad = 0.045
		rise = (h1 - h0) * 0.32
		gx, gy = self.point(mid, (h0 + h1) / 2)
		reach = math.dist(self.point(t0, h0), self.point(t1, h0))
		if shutters:
			for a, b in ((t0 - 0.16, t0 - 0.05), (t1 + 0.05, t1 + 0.16)):
				self.rect(a, b, h0 - 1, h1 - 2, shutters[0], shutters[3], 2)
				for k in (0.3, 0.55, 0.8):
					h = h0 + (h1 - h0) * k - 3
					self.line([(a + 0.02, h), (b - 0.02, h)], shutters[2], 1.6)
		self.arch(t0 - pad, t1 + pad, h0 - 3, h1 + 4, rise + 3, frame[0], frame[3], 2.2)
		warm = self.svg.gradient([(0, "#FFF1C2"), (0.5, glass), (1, "#FF9F43")])
		self.arch(t0, t1, h0, h1, rise, warm, frame[3], 1.6)
		self.poly([(t0 + 0.02, h1 - rise), (t0 + (t1 - t0) * 0.45, h1 - 3), (t0 + 0.02, h0 + (h1 - h0) * 0.35)], "#FFFFFF", opacity=0.45)
		self.line([(mid, h0), (mid, h1)], frame[0], 2.6)
		self.line([(t0, h1 - rise - 2), (t1, h1 - rise - 2)], frame[0], 2.6)
		self.rect(t0 - pad - 0.02, t1 + pad + 0.02, h0 - 6, h0 - 1, frame[1], frame[3], 1.8)
		self.svg.glow(gx, gy, reach * 1.25, (h1 - h0) * 1.05, "#FFC35C", 0.3)
		if box:
			self.rect(t0 - 0.07, t1 + 0.07, h0 - 15, h0 - 6, WOOD[1], WOOD[3], 2)
			for i in range(5):
				t = t0 + (t1 - t0) * i / 4
				x, y = self.point(t, h0 - 5)
				self.svg.circle(x, y, 4.6, LEAF[1], LEAF[3], 1.4)
				self.svg.circle(x, y - 3, 2.9, "#E8A0A8" if i % 2 else "#FFE3A3", "#A95C6C" if i % 2 else "#C08B3E", 1)

	def door(self, t0, t1, height, wood=WOOD, frame=CREAM, rise=12, knob=True):
		self.arch(t0 - 0.05, t1 + 0.05, 0, height + 4, rise + 3, frame[1], frame[3], 2.2)
		self.arch(t0, t1, 0, height, rise, wood[1], wood[3], 2.2)
		for i in (1, 2):
			t = t0 + (t1 - t0) * i / 3
			self.line([(t, 1), (t, height - rise * 0.3)], wood[2], 2)
		if knob:
			x, y = self.point(t1 - (t1 - t0) * 0.22, height * 0.42)
			self.svg.circle(x, y, 3, "#FFD983", wood[3], 1.4)

	def stones(self, height, colors=STONE, length=None):
		length = length if length is not None else self.end - self.start
		self.rect(0, length, 0, height, colors[1], colors[3], 2.2)
		step = 0.22
		count = int(length / step)
		for i in range(count):
			t = (i + 0.5) * length / count
			x, y = self.point(t, height * 0.5)
			self.svg.ellipse(x, y, 6.5, height * 0.34, colors[0] if i % 2 else colors[2], colors[3], 1.2)

	def planks(self, h0, h1, color, spacing=0.2):
		length = self.end - self.start
		t = spacing
		while t < length - 0.04:
			self.line([(t, h0), (t, h1)], color, 1.8)
			t += spacing


def sw_face(svg, v, u0, u1):
	return Face(svg, "sw", v, u0, u1)


def se_face(svg, u, v0, v1):
	return Face(svg, "se", u, v0, v1)


def mix(a, b, t):
	return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def edge_point(eave, ridge, t, sag):
	a, b = at(*eave), at(*ridge)
	return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + sag * 4 * t * (1 - t))


def rake_points(eave, ridge, sag, count=10):
	return [edge_point(eave, ridge, i / count, sag) for i in range(count + 1)]


def slope(svg, eave_a, eave_b, ridge_b, ridge_a, fill, shade, edge, rows=4, scallops=True, sag=6, thick=8):
	low_a, low_b = at(*eave_a), at(*eave_b)
	if thick:
		svg.poly([low_a, low_b, (low_b[0], low_b[1] + thick), (low_a[0], low_a[1] + thick)], shade, edge, LINE)
	outline = rake_points(eave_b, ridge_b, sag) + rake_points(eave_a, ridge_a, sag)[::-1]
	svg.poly(outline, fill, edge, LINE)
	span = math.dist(low_a, low_b)
	tiles = max(2, int(span / 17))
	for row in range(rows):
		low = row / rows
		a = edge_point(eave_a, ridge_a, low, sag)
		b = edge_point(eave_b, ridge_b, low, sag)
		if row > 0 or scallops:
			d = f"M{a[0]:.2f} {a[1]:.2f}"
			for i in range(tiles):
				mx, my = a[0] + (b[0] - a[0]) * (i + 0.5) / tiles, a[1] + (b[1] - a[1]) * (i + 0.5) / tiles
				nx, ny = a[0] + (b[0] - a[0]) * (i + 1) / tiles, a[1] + (b[1] - a[1]) * (i + 1) / tiles
				d += f" Q{mx:.2f} {my + 8:.2f} {nx:.2f} {ny:.2f}"
			svg.path(d, "none", shade, 2.6)


class Gable:
	def __init__(self, svg, u0, u1, v0, v1, wall, rise, axis="u", over=0.14, sag=7):
		self.sag = sag
		self.svg = svg
		self.u0, self.u1, self.v0, self.v1 = u0, u1, v0, v1
		self.wall = wall
		self.rise = rise
		self.axis = axis
		self.over = over

	def corners(self):
		o = self.over
		if self.axis == "u":
			mid = (self.v0 + self.v1) / 2
			drop = self.rise * o / ((self.v1 - self.v0) / 2)
			low = self.wall - drop
			top = self.wall + self.rise
			front = [(self.u1 + o, self.v0 - o, low), (self.u0 - o, self.v0 - o, low), (self.u0 - o, mid, top), (self.u1 + o, mid, top)]
			back = [(self.u1 + o, self.v1 + o, low), (self.u0 - o, self.v1 + o, low), (self.u0 - o, mid, top), (self.u1 + o, mid, top)]
		else:
			mid = (self.u0 + self.u1) / 2
			drop = self.rise * o / ((self.u1 - self.u0) / 2)
			low = self.wall - drop
			top = self.wall + self.rise
			front = [(self.u0 - o, self.v0 - o, low), (self.u0 - o, self.v1 + o, low), (mid, self.v1 + o, top), (mid, self.v0 - o, top)]
			back = [(self.u1 + o, self.v0 - o, low), (self.u1 + o, self.v1 + o, low), (mid, self.v1 + o, top), (mid, self.v0 - o, top)]
		return front, back

	def back(self, colors):
		front, back = self.corners()
		fill = colors[1] if self.axis == "u" else colors[0]
		slope(self.svg, back[0], back[1], back[2], back[3], fill, colors[2], colors[3], scallops=False, sag=self.sag)

	def gable(self, color, edge, profile=None):
		if self.axis == "u":
			mid = (self.v0 + self.v1) / 2
			self.svg.iso_poly([(self.u0, self.v0, self.wall), (self.u0, self.v1, self.wall), (self.u0, mid, self.wall + self.rise)], color, edge)
		else:
			mid = (self.u0 + self.u1) / 2
			self.svg.iso_poly([(self.u1, self.v0, self.wall), (self.u0, self.v0, self.wall), (mid, self.v0, self.wall + self.rise)], color, edge)

	def front(self, colors, rows=4):
		front, back = self.corners()
		fill = colors[0] if self.axis == "u" else colors[1]
		shade = colors[1] if self.axis == "u" else colors[2]
		slope(self.svg, front[0], front[1], front[2], front[3], fill, shade, colors[3], rows, sag=self.sag)
		self.svg.iso_line([front[3], front[2]], colors[3], 9)
		self.svg.iso_line([front[3], front[2]], colors[0], 5)

	def rake(self, color, edge):
		front, back = self.corners()
		if self.axis == "u":
			first, ridge, second = front[1], front[2], back[1]
		else:
			first, ridge, second = front[0], front[3], back[0]
		points = rake_points(first, ridge, self.sag) + rake_points(second, ridge, self.sag)[::-1][1:]
		self.svg.under(poly_d(points, False), edge, 11, False)
		self.svg.line(points, edge, 11)
		self.svg.line(points, color, 6)
		for end in (points[0], points[-1]):
			self.svg.circle(end[0], end[1], 6, color, edge, 2)
