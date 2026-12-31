import json
import math
import re
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets"

INK = "#5B3B3A"
CROPS = {}
CROP_PADDING = 1
ARGUMENTS = {"M": 2, "L": 2, "Q": 4, "C": 6, "A": 7, "Z": 0}


def path_bounds(d):
	points = []
	x = y = 0.0
	for command, body in re.findall(r"([MLQCAZHVmlqcazhv])([^MLQCAZHVmlqcazhv]*)", d):
		values = [float(value) for value in re.findall(r"-?\d*\.?\d+(?:[eE][-+]?\d+)?", body)]
		kind = command.upper()
		origin = (x, y) if command.islower() else (0.0, 0.0)
		if kind in ("H", "V"):
			for value in values:
				if kind == "H":
					x = value + (x if command == "h" else 0.0)
				else:
					y = value + (y if command == "v" else 0.0)
				points.append((x, y))
			continue
		step = ARGUMENTS[kind]
		for i in range(0, len(values), step or 1):
			if kind == "A":
				rx, ry = values[i], values[i + 1]
				x, y = values[i + 5] + origin[0], values[i + 6] + origin[1]
				points.extend(((x - rx, y - ry), (x + rx, y + ry)))
			else:
				found = [(values[j] + origin[0], values[j + 1] + origin[1]) for j in range(i, i + step, 2)]
				points.extend(found)
				x, y = found[-1]
			origin = (x, y) if command.islower() else (0.0, 0.0)
	return points


def content_bounds(items):
	left = top = math.inf
	right = bottom = -math.inf
	for item in items:
		if not item.startswith("<path"):
			if item.startswith("<g transform"):
				raise ValueError("cropping does not follow group transforms")
			continue
		points = path_bounds(re.search(r' d="([^"]*)"', item).group(1))
		stroke = re.search(r'stroke-width="([^"]*)"', item)
		reach = float(stroke.group(1)) if stroke else 0.0
		shift = re.search(r'transform="translate\(([^ ]+) ([^)]+)\)"', item)
		dx, dy = (float(shift.group(1)), float(shift.group(2))) if shift else (0.0, 0.0)
		for x, y in points:
			left, right = min(left, x + dx - reach), max(right, x + dx + reach)
			top, bottom = min(top, y + dy - reach), max(bottom, y + dy + reach)
	return left, top, right, bottom


def write_crops():
	target = ASSETS / "crops.json"
	target.write_text(json.dumps(dict(sorted(CROPS.items())), indent="\t") + "\n", encoding="utf-8", newline="\n")


def fmt(value):
	text = f"{value:.2f}".rstrip("0").rstrip(".")
	return "0" if text == "-0" else text


def pts(points):
	return " ".join(f"{fmt(x)},{fmt(y)}" for x, y in points)


def poly_d(points, closed=True):
	d = "M" + " L".join(f"{fmt(x)} {fmt(y)}" for x, y in points)
	return d + (" Z" if closed else "")


def smooth_d(points, closed=True, tension=1.0):
	count = len(points)
	d = f"M{fmt(points[0][0])} {fmt(points[0][1])}"
	last = count if closed else count - 1
	for i in range(last):
		p0 = points[(i - 1) % count] if closed or i > 0 else points[0]
		p1 = points[i]
		p2 = points[(i + 1) % count]
		p3 = points[(i + 2) % count] if closed or i + 2 < count else points[-1]
		c1 = (p1[0] + (p2[0] - p0[0]) * tension / 6, p1[1] + (p2[1] - p0[1]) * tension / 6)
		c2 = (p2[0] - (p3[0] - p1[0]) * tension / 6, p2[1] - (p3[1] - p1[1]) * tension / 6)
		d += f" C{fmt(c1[0])} {fmt(c1[1])} {fmt(c2[0])} {fmt(c2[1])} {fmt(p2[0])} {fmt(p2[1])}"
	return d + (" Z" if closed else "")


def capsule_d(p0, p1, r0, r1):
	angle = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
	nx, ny = -math.sin(angle), math.cos(angle)
	a = (p0[0] + nx * r0, p0[1] + ny * r0)
	b = (p1[0] + nx * r1, p1[1] + ny * r1)
	c = (p1[0] - nx * r1, p1[1] - ny * r1)
	d = (p0[0] - nx * r0, p0[1] - ny * r0)
	return (
		f"M{fmt(a[0])} {fmt(a[1])} L{fmt(b[0])} {fmt(b[1])} "
		f"A{fmt(r1)} {fmt(r1)} 0 0 0 {fmt(c[0])} {fmt(c[1])} "
		f"L{fmt(d[0])} {fmt(d[1])} A{fmt(r0)} {fmt(r0)} 0 0 0 {fmt(a[0])} {fmt(a[1])} Z"
	)


def ellipse_d(cx, cy, rx, ry):
	return (
		f"M{fmt(cx - rx)} {fmt(cy)} A{fmt(rx)} {fmt(ry)} 0 1 0 {fmt(cx + rx)} {fmt(cy)} "
		f"A{fmt(rx)} {fmt(ry)} 0 1 0 {fmt(cx - rx)} {fmt(cy)} Z"
	)


def stop_mark(offset, color, opacity=1.0):
	extra = f' stop-opacity="{fmt(opacity)}"' if opacity < 1.0 else ""
	return f'<stop offset="{fmt(offset)}" stop-color="{color}"{extra}/>'


class Svg:
	def __init__(self, x, y, width, height, scale):
		self.view = (x, y, width, height)
		self.scale = scale
		self.items = []
		self.defs = []
		self.clips = 0
		self.paints = 0
		self.weight = None
		self.winter = False

	def add(self, text):
		self.items.append(text)

	def under(self, d, line, width, filled=True):
		fill = line if filled else "none"
		self.add(
			f'<path d="{d}" fill="{fill}" stroke="{line}" stroke-width="{fmt(width)}" stroke-linejoin="round" '
			f'stroke-linecap="round" transform="translate({fmt(self.weight[0])} {fmt(self.weight[1])})"/>'
		)

	def path(self, d, fill="none", line=None, width=3, opacity=1.0, cap="round"):
		if self.weight and line and fill != "none" and opacity >= 1.0 and width >= 2:
			self.under(d, line, width)
		text = f'<path d="{d}" fill="{fill}"'
		if line:
			text += f' stroke="{line}" stroke-width="{fmt(width)}" stroke-linejoin="round" stroke-linecap="{cap}"'
		if opacity < 1.0:
			text += f' opacity="{fmt(opacity)}"'
		self.add(text + "/>")

	def poly(self, points, fill="none", line=None, width=3, opacity=1.0):
		self.path(poly_d(points), fill, line, width, opacity)

	def line(self, points, color, width, opacity=1.0):
		self.path(poly_d(points, False), "none", color, width, opacity)

	def curve(self, points, color, width, opacity=1.0):
		self.path(smooth_d(points, False), "none", color, width, opacity)

	def blob(self, points, fill, line=None, width=3, opacity=1.0, tension=1.0):
		self.path(smooth_d(points, True, tension), fill, line, width, opacity)

	def ellipse(self, cx, cy, rx, ry, fill="none", line=None, width=3, opacity=1.0):
		self.path(ellipse_d(cx, cy, rx, ry), fill, line, width, opacity)

	def circle(self, cx, cy, r, fill="none", line=None, width=3, opacity=1.0):
		self.ellipse(cx, cy, r, r, fill, line, width, opacity)

	def clip(self, d):
		self.clips += 1
		name = f"c{self.clips}"
		self.defs.append(f'<clipPath id="{name}"><path d="{d}"/></clipPath>')
		self.add(f'<g clip-path="url(#{name})">')

	def end(self):
		self.add("</g>")

	def shaded(self, d, fill, line, width=3, shades=(), lights=()):
		if self.weight and line:
			self.under(d, line, width)
		self.path(d, fill)
		if shades or lights:
			self.clip(d)
			for shade_d, color in shades:
				self.path(shade_d, color)
			for light_d, color in lights:
				self.path(light_d, color)
			self.end()
		if line:
			self.path(d, "none", line, width)

	def union(self, shapes, fill, line, width):
		for d in shapes:
			if self.weight:
				self.under(d, line, width * 2)
			self.path(d, line, line, width * 2)
		for d in shapes:
			self.path(d, fill)

	def gradient(self, stops, x1=0, y1=0, x2=0, y2=1):
		self.paints += 1
		name = f"g{self.paints}"
		marks = "".join(stop_mark(*stop) for stop in stops)
		self.defs.append(f'<linearGradient id="{name}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{marks}</linearGradient>')
		return f"url(#{name})"

	def glow(self, cx, cy, rx, ry, color, opacity):
		self.paints += 1
		name = f"g{self.paints}"
		self.defs.append(
			f'<radialGradient id="{name}"><stop offset="0" stop-color="{color}" stop-opacity="{fmt(opacity)}"/>'
			f'<stop offset="0.55" stop-color="{color}" stop-opacity="{fmt(opacity * 0.7)}"/>'
			f'<stop offset="1" stop-color="{color}" stop-opacity="0"/></radialGradient>'
		)
		self.path(ellipse_d(cx, cy, rx, ry), f"url(#{name})")

	def group(self, transform):
		self.add(f'<g transform="{transform}">')

	def cropped(self, relative):
		x, y, width, height = self.view
		scale = self.scale
		full_width, full_height = round(width * scale), round(height * scale)
		left, top, right, bottom = content_bounds(self.items)
		if left > right:
			left, top, right, bottom = x, y, x + 1 / scale, y + 1 / scale
		step = Fraction(scale).numerator
		px = max(0, math.floor(((left - x) * scale - CROP_PADDING) / step) * step)
		py = max(0, math.floor(((top - y) * scale - CROP_PADDING) / step) * step)
		qx = min(full_width, math.ceil(((right - x) * scale + CROP_PADDING) / step) * step)
		qy = min(full_height, math.ceil(((bottom - y) * scale + CROP_PADDING) / step) * step)
		CROPS[f"res://assets/{relative}"] = [px, py, full_width, full_height]
		return x + px / scale, y + py / scale, (qx - px) / scale, (qy - py) / scale

	def save(self, relative, crop=False):
		x, y, width, height = self.cropped(relative) if crop else self.view
		target = ASSETS / relative
		target.parent.mkdir(parents=True, exist_ok=True)
		head = (
			f'<svg xmlns="http://www.w3.org/2000/svg" width="{fmt(width * self.scale)}" '
			f'height="{fmt(height * self.scale)}" viewBox="{fmt(x)} {fmt(y)} {fmt(width)} {fmt(height)}">'
		)
		parts = [head]
		if self.defs:
			parts.append("<defs>" + "".join(self.defs) + "</defs>")
		parts.extend(self.items)
		parts.append("</svg>")
		target.write_text("\n".join(parts) + "\n", encoding="utf-8", newline="\n")
