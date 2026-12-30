import math

from svg import Svg, smooth_d, ellipse_d, poly_d, INK

W = 7


def canvas():
	return Svg(0, 0, 128, 128, 1)


def food():
	svg = canvas()
	loaf = "M10 82 C6 46 36 26 64 26 C94 26 122 46 118 82 C118 100 108 108 96 108 L32 108 C20 108 10 100 10 82 Z"
	svg.shaded(loaf, "#E8A45A", "#6E3A24", W, [("M0 90 Q64 108 128 86 L128 128 L0 128 Z", "#C47A3C")], [(ellipse_d(44, 46, 30, 14), "#FFCB80")])
	for x in (38, 64, 90):
		svg.curve([(x - 9, 44), (x + 1, 58), (x + 5, 76)], "#6E3A24", 13)
		svg.curve([(x - 9, 44), (x + 1, 58), (x + 5, 76)], "#FFE3A3", 7)
	svg.save("icons/food.svg")


def log(svg, x0, y0, x1, y1, r):
	svg.line([(x0, y0), (x1, y1)], "#4E2E24", r * 2 + W * 2 - 2)
	svg.line([(x0, y0), (x1, y1)], "#A56A43", r * 2 - 2)
	svg.line([(x0, y0 - r * 0.45), (x1, y1 - r * 0.45)], "#C98B5B", r * 0.55)
	svg.circle(x0, y0, r, "#FFD9A0", "#4E2E24", W - 1)
	svg.circle(x0, y0, r * 0.5, "none", "#C98B5B", 4)


def wood():
	svg = canvas()
	log(svg, 30, 92, 78, 70, 20)
	log(svg, 68, 100, 98, 86, 20)
	log(svg, 44, 56, 90, 35, 20)
	svg.save("icons/wood.svg")


def firewood():
	svg = canvas()
	for x, lean, top in ((36, -10, 24), (92, 10, 26), (64, 0, 12)):
		body = f"M{x - 17 + lean} {top + 12} L{x + lean} {top} L{x + 17 + lean} {top + 12} L{x + 17 - lean} 114 L{x - 17 - lean} 114 Z"
		svg.shaded(body, "#C98B5B", "#4E2E24", W - 1, [(f"M{x + 4 + lean} 0 L{x + 40} 0 L{x + 40} 128 L{x + 4 - lean} 128 Z", "#935C3B")])
		svg.path(f"M{x - 17 + lean} {top + 12} L{x + lean} {top} L{x + 17 + lean} {top + 12} L{x + lean} {top + 22} Z", "#FFD9A0", "#4E2E24", W - 2)
	svg.path("M10 72 Q64 88 118 72 L118 92 Q64 108 10 92 Z", "#D9654F", "#6E2730", W - 1)
	svg.save("icons/firewood.svg")


def fiber():
	svg = canvas()
	for dx, top in ((-30, 44), (-15, 30), (0, 36), (15, 28), (30, 46)):
		d = [(64 - dx * 0.5, 118), (64, 84), (64 + dx, top)]
		svg.curve(d, "#35603F", 17)
		svg.curve(d, "#8CC56B", 9)
	for x, y in ((31, 45), (64, 28), (97, 45)):
		petals = [(x + 13 * math.cos(math.radians(a)), y + 13 * math.sin(math.radians(a))) for a in range(-90, 270, 72)]
		for px, py in petals:
			svg.circle(px, py, 10, "#6FA8C9", "#2A3F5E", 6)
		for px, py in petals:
			svg.circle(px, py, 8.5, "#8CC0DE")
		svg.circle(x, y, 9, "#FFE3A3", "#8A5A20", 4)
	svg.path("M40 76 Q64 88 88 76 L88 97 Q64 108 40 97 Z", "#FFB347", "#8A4A1E", W)
	svg.save("icons/fiber.svg")


def cloth():
	svg = canvas()
	sheet = "M30 46 L112 46 L112 100 Q92 112 72 102 Q52 94 30 106 Z"
	svg.shaded(sheet, "#6FA8C9", "#2A3F5E", W, [("M92 30 L130 30 L130 128 L92 128 Z", "#4B7BA3")])
	for y in (68, 86):
		svg.curve([(36, y), (72, y - 3), (108, y)], "#FFF3DC", 7)
	roll = "M30 20 L110 20 Q122 34 110 50 L30 50 Z"
	svg.shaded(roll, "#8CC0DE", "#2A3F5E", W, [("M0 40 L128 40 L128 60 L0 60 Z", "#4B7BA3")])
	svg.ellipse(30, 35, 14, 15, "#6FA8C9", "#2A3F5E", W)
	svg.curve([(30, 28), (37, 35), (30, 42), (25, 36), (30, 33)], "#FFF3DC", 4.5)
	svg.save("icons/cloth.svg")


def winter_clothes():
	svg = canvas()
	sweater = "M44 22 Q64 36 84 22 L106 32 L122 82 L100 92 L94 70 L94 112 L34 112 L34 70 L28 92 L6 82 L22 32 Z"
	svg.shaded(sweater, "#D9654F", "#6E2730", W, [("M78 0 L130 0 L130 128 L78 128 Z", "#B14A45")])
	svg.clip(sweater)
	svg.path("M0 62 L128 62 L128 82 L0 82 Z", "#FFF3DC")
	svg.line([(0, 72), (10, 66), (22, 78), (34, 66), (46, 78), (58, 66), (70, 78), (82, 66), (94, 78), (106, 66), (118, 78), (128, 70)], "#4B7BA3", 6)
	svg.path("M30 100 L98 100 L98 116 L30 116 Z", "#FFF3DC", "#6E2730", 4)
	svg.end()
	svg.path(sweater, "none", "#6E2730", W)
	svg.path("M44 22 Q64 36 84 22 Q82 46 64 46 Q46 46 44 22 Z", "#FFF3DC", "#6E2730", W - 2)
	svg.save("icons/winter_clothes.svg")


def build_icons():
	food()
	wood()
	firewood()
	fiber()
	cloth()
	winter_clothes()
