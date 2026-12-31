import math

from svg import Svg, smooth_d, ellipse_d, poly_d, capsule_d

W = 7

CREAM = "#FFF3DC"
CREAM_SHADE = "#E9D5B5"
EMBER = "#F2703D"
AMBER = "#FFB347"
PALE = "#FFE3A3"
WOOD_LIGHT = "#C98B5B"
WOOD = "#A56A43"
WOOD_DARK = "#7A4A33"
BARK = "#4E2E24"
ROOF = "#D9654F"
ROOF_DARK = "#B14A45"
ROOF_LINE = "#6E2730"
LEAF = "#8CC56B"
LEAF_DARK = "#5FA05A"
LEAF_LINE = "#35603F"
SKY = "#8CC0DE"
BLUE = "#6FA8C9"
BLUE_DARK = "#4B7BA3"
BLUE_LINE = "#2A3F5E"
ROSE = "#E8A0A8"
STONE = "#B9AFA8"
STONE_DARK = "#8D8490"
STONE_LINE = "#4F4754"
LINE = "#5B3B3A"
GOLD = "#F6C445"
GOLD_LINE = "#8A5A20"
VIOLET = "#9C85C4"
VIOLET_LINE = "#4A3A6B"


def canvas():
	return Svg(0, 0, 128, 128, 1)


def right_half(x=64):
	return f"M{x} -10 L140 -10 L140 140 L{x} 140 Z"


def lower_half(y=80):
	return f"M-10 {y} L140 {y} L140 140 L-10 140 Z"


def solid(svg, d, fill, line, shade=None, shade_d=None, light=None, light_d=None, width=W):
	shades = [(shade_d or right_half(), shade)] if shade else []
	lights = [(light_d, light)] if light else []
	svg.shaded(d, fill, line, width, shades, lights)


def stroke(svg, points, line, fill, width, smooth=False):
	d = smooth_d(points, False) if smooth else poly_d(points, False)
	svg.path(d, "none", line, width + W * 1.6)
	svg.path(d, "none", fill, width)


def heart_d(cx, cy, s):
	return (
		f"M{cx} {cy + s * 0.9} C{cx - s * 1.5} {cy} {cx - s * 1.15} {cy - s} {cx - s * 0.5} {cy - s * 0.82} "
		f"C{cx - s * 0.2} {cy - s * 0.74} {cx} {cy - s * 0.5} {cx} {cy - s * 0.32} "
		f"C{cx} {cy - s * 0.5} {cx + s * 0.2} {cy - s * 0.74} {cx + s * 0.5} {cy - s * 0.82} "
		f"C{cx + s * 1.15} {cy - s} {cx + s * 1.5} {cy} {cx} {cy + s * 0.9} Z"
	)


def star_points(cx, cy, outer, inner, count=5, turn=-90):
	points = []
	for i in range(count * 2):
		radius = outer if i % 2 == 0 else inner
		angle = math.radians(turn + i * 180 / count)
		points.append((cx + radius * math.cos(angle), cy + radius * math.sin(angle)))
	return points


def leaf_d(x0, y0, x1, y1, belly):
	mx, my = (x0 + x1) / 2, (y0 + y1) / 2
	nx, ny = -(y1 - y0), x1 - x0
	length = math.hypot(nx, ny) or 1
	nx, ny = nx / length * belly, ny / length * belly
	return f"M{x0} {y0} Q{mx + nx} {my + ny} {x1} {y1} Q{mx - nx} {my - ny} {x0} {y0} Z"


def rounded_d(x, y, w, h, r):
	return (
		f"M{x + r} {y} L{x + w - r} {y} Q{x + w} {y} {x + w} {y + r} L{x + w} {y + h - r} "
		f"Q{x + w} {y + h} {x + w - r} {y + h} L{x + r} {y + h} Q{x} {y + h} {x} {y + h - r} "
		f"L{x} {y + r} Q{x} {y} {x + r} {y} Z"
	)


def person(svg, cx, top, scale, shirt, shirt_shade, shirt_line, hair=WOOD_DARK):
	body = (
		f"M{cx - 30 * scale} {top + 98 * scale} Q{cx - 28 * scale} {top + 58 * scale} {cx} {top + 56 * scale} "
		f"Q{cx + 28 * scale} {top + 58 * scale} {cx + 30 * scale} {top + 98 * scale} "
		f"Q{cx} {top + 108 * scale} {cx - 30 * scale} {top + 98 * scale} Z"
	)
	solid(svg, body, shirt, shirt_line, shirt_shade, right_half(cx + 8 * scale))
	svg.ellipse(cx, top + 34 * scale, 33 * scale, 30 * scale, "#F6C9A0", LINE, W)
	cap = (
		f"M{cx - 33 * scale} {top + 34 * scale} Q{cx - 36 * scale} {top} {cx} {top + 2 * scale} "
		f"Q{cx + 36 * scale} {top} {cx + 33 * scale} {top + 34 * scale} "
		f"Q{cx + 14 * scale} {top + 30 * scale} {cx + 6 * scale} {top + 18 * scale} "
		f"Q{cx - 10 * scale} {top + 34 * scale} {cx - 33 * scale} {top + 34 * scale} Z"
	)
	svg.path(cap, hair, LINE, W - 1)
	for side in (-1, 1):
		svg.ellipse(cx + side * 13 * scale, top + 43 * scale, 4.5 * scale, 6 * scale, BARK)


def house_shape(svg, roof=ROOF, roof_shade=ROOF_DARK):
	walls = "M26 60 L102 60 L102 112 Q64 118 26 112 Z"
	solid(svg, walls, PALE, LINE, CREAM_SHADE)
	svg.path(rounded_d(52, 78, 26, 36, 11), WOOD, BARK, W - 2)
	svg.circle(71, 98, 3.5, GOLD)
	top = "M64 10 L120 58 Q122 70 108 68 L64 40 L20 68 Q6 70 8 58 Z"
	solid(svg, top, roof, ROOF_LINE, roof_shade)


def wheat(svg, x, y, lean, height):
	stroke(svg, [(x, y), (x + lean * 0.4, y - height * 0.55), (x + lean, y - height)], GOLD_LINE, GOLD, 5, True)
	tx, ty = x + lean, y - height
	for i in range(3):
		oy = ty + 8 + i * 15
		ox = tx - lean * i * 0.08
		for side in (-1, 1):
			svg.path(leaf_d(ox, oy + 14, ox + side * 20, oy - 4, 10), GOLD, GOLD_LINE, 5)
	svg.path(leaf_d(tx, ty + 12, tx + lean * 0.15, ty - 16, 10), PALE, GOLD_LINE, 5)


def log(svg, x0, y0, x1, y1, r):
	svg.line([(x0, y0), (x1, y1)], BARK, r * 2 + W * 2 - 2)
	svg.line([(x0, y0), (x1, y1)], WOOD, r * 2 - 2)
	svg.line([(x0, y0 - r * 0.45), (x1, y1 - r * 0.45)], WOOD_LIGHT, r * 0.55)
	svg.circle(x0, y0, r, "#FFD9A0", BARK, W - 1)
	svg.circle(x0, y0, r * 0.5, "none", WOOD_LIGHT, 4)


def loaf(svg):
	d = "M10 82 C6 46 36 26 64 26 C94 26 122 46 118 82 C118 100 108 108 96 108 L32 108 C20 108 10 100 10 82 Z"
	svg.shaded(d, "#E8A45A", "#6E3A24", W, [("M0 90 Q64 108 128 86 L128 128 L0 128 Z", "#C47A3C")], [(ellipse_d(44, 46, 30, 14), "#FFCB80")])
	for x in (38, 64, 90):
		svg.curve([(x - 9, 44), (x + 1, 58), (x + 5, 76)], "#6E3A24", 13)
		svg.curve([(x - 9, 44), (x + 1, 58), (x + 5, 76)], PALE, 7)


def fish_shape(svg, cx, cy, s):
	tail = poly_d([(cx + 30 * s, cy), (cx + 56 * s, cy - 26 * s), (cx + 50 * s, cy), (cx + 56 * s, cy + 26 * s)])
	solid(svg, tail, BLUE_DARK, BLUE_LINE)
	body = f"M{cx - 52 * s} {cy} Q{cx - 16 * s} {cy - 42 * s} {cx + 38 * s} {cy} Q{cx - 16 * s} {cy + 42 * s} {cx - 52 * s} {cy} Z"
	solid(svg, body, SKY, BLUE_LINE, BLUE, lower_half(cy + 6 * s))
	svg.circle(cx - 30 * s, cy - 6 * s, 7 * s, BLUE_LINE)
	svg.circle(cx - 32 * s, cy - 8 * s, 2.5 * s, CREAM)
	svg.curve([(cx - 10 * s, cy - 16 * s), (cx - 2 * s, cy), (cx - 10 * s, cy + 16 * s)], BLUE_LINE, 5 * s)


def apple(svg, cx, cy, r, fill, shade, line):
	d = (
		f"M{cx} {cy - r * 0.62} C{cx + r * 0.55} {cy - r * 1.08} {cx + r * 1.2} {cy - r * 0.5} {cx + r} {cy + r * 0.25} "
		f"C{cx + r * 0.82} {cy + r} {cx + r * 0.3} {cy + r * 1.12} {cx} {cy + r * 0.86} "
		f"C{cx - r * 0.3} {cy + r * 1.12} {cx - r * 0.82} {cy + r} {cx - r} {cy + r * 0.25} "
		f"C{cx - r * 1.2} {cy - r * 0.5} {cx - r * 0.55} {cy - r * 1.08} {cx} {cy - r * 0.62} Z"
	)
	solid(svg, d, fill, line, shade, right_half(cx + r * 0.2))
	svg.ellipse(cx - r * 0.45, cy - r * 0.2, r * 0.18, r * 0.28, CREAM, opacity=0.75)
	stroke(svg, [(cx, cy - r * 0.62), (cx + r * 0.16, cy - r * 1.12)], BARK, WOOD, 4)


def food():
	svg = canvas()
	fish_shape(svg, 46, 46, 0.72)
	wheat(svg, 78, 78, 18, 66)
	apple(svg, 66, 62, 24, ROOF, ROOF_DARK, ROOF_LINE)
	basket = "M10 66 L118 66 L104 112 Q64 124 24 112 Z"
	solid(svg, basket, WOOD_LIGHT, BARK, WOOD, right_half(78))
	for x in (38, 64, 90):
		svg.line([(x, 72), (x - (64 - x) * -0.1, 112)], WOOD_DARK, 6)
	solid(svg, rounded_d(6, 58, 116, 18, 9), AMBER, BARK, EMBER, lower_half(70))
	svg.save("icons/food.svg")


def grain():
	svg = canvas()
	wheat(svg, 56, 114, -30, 80)
	wheat(svg, 72, 114, 30, 80)
	wheat(svg, 64, 116, 2, 96)
	stroke(svg, [(48, 92), (80, 92)], ROOF_LINE, ROOF, 11)
	svg.save("icons/grain.svg")


def fish():
	svg = canvas()
	fish_shape(svg, 62, 64, 1.08)
	svg.save("icons/fish.svg")


def fruit():
	svg = canvas()
	apple(svg, 56, 72, 40, ROOF, ROOF_DARK, ROOF_LINE)
	apple(svg, 94, 86, 24, AMBER, EMBER, GOLD_LINE)
	solid(svg, leaf_d(64, 30, 104, 16, 22), LEAF, LEAF_LINE, LEAF_DARK, lower_half(24))
	svg.save("icons/fruit.svg")


def meat():
	svg = canvas()
	stroke(svg, [(70, 62), (100, 32)], LINE, CREAM, 12)
	for x, y in ((98, 22), (110, 34)):
		svg.circle(x, y, 13, CREAM, LINE, W - 1)
	svg.circle(101, 31, 9, CREAM)
	body = "M14 82 C10 54 38 32 64 40 C86 46 96 68 84 90 C70 116 20 118 14 82 Z"
	solid(svg, body, "#D96A55", ROOF_LINE, ROOF_DARK, lower_half(90), "#F29B7E", ellipse_d(40, 62, 24, 13))
	svg.ellipse(40, 82, 14, 11, PALE, ROOF_LINE, 4)
	svg.save("icons/meat.svg")


def hide():
	svg = canvas()
	d = "M40 16 Q64 30 88 16 L116 26 L104 50 Q96 62 104 76 L118 104 L92 108 Q64 92 36 108 L10 104 L24 76 Q32 62 24 50 L12 26 Z"
	solid(svg, d, WOOD_LIGHT, BARK, WOOD)
	svg.ellipse(50, 56, 13, 17, PALE, opacity=0.85)
	svg.ellipse(78, 74, 10, 12, PALE, opacity=0.85)
	for x, y in ((40, 28), (88, 28), (30, 98), (98, 98)):
		svg.circle(x, y, 5, BARK)
	svg.save("icons/hide.svg")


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
		svg.shaded(body, WOOD_LIGHT, BARK, W - 1, [(f"M{x + 4 + lean} 0 L{x + 40} 0 L{x + 40} 128 L{x + 4 - lean} 128 Z", "#935C3B")])
		svg.path(f"M{x - 17 + lean} {top + 12} L{x + lean} {top} L{x + 17 + lean} {top + 12} L{x + lean} {top + 22} Z", "#FFD9A0", BARK, W - 2)
	svg.path("M10 72 Q64 88 118 72 L118 92 Q64 108 10 92 Z", ROOF, ROOF_LINE, W - 1)
	svg.save("icons/firewood.svg")


def plank():
	svg = canvas()
	for y, x in ((78, 8), (50, 20), (22, 10)):
		top = poly_d([(x, y + 14), (x + 90, y - 4), (x + 108, y + 8), (x + 18, y + 28)])
		front = poly_d([(x + 18, y + 28), (x + 108, y + 8), (x + 108, y + 22), (x + 18, y + 42)])
		end = poly_d([(x, y + 14), (x + 18, y + 28), (x + 18, y + 42), (x, y + 28)])
		solid(svg, front, WOOD, BARK)
		solid(svg, end, "#FFD9A0", BARK)
		solid(svg, top, "#E8B477", BARK)
		svg.line([(x + 30, y + 14), (x + 74, y + 5)], WOOD, 4)
	svg.save("icons/plank.svg")


def rock(svg, points, fill, shade, light):
	d = poly_d(points)
	cx = sum(p[0] for p in points) / len(points)
	cy = sum(p[1] for p in points) / len(points)
	solid(svg, d, fill, STONE_LINE, shade, right_half(cx + 6), light, ellipse_d(cx - 10, cy - 14, 18, 9))


def stone():
	svg = canvas()
	rock(svg, [(34, 44), (60, 14), (92, 24), (104, 56), (70, 70), (38, 66)], STONE, STONE_DARK, "#D9D0C8")
	rock(svg, [(8, 92), (24, 62), (56, 60), (70, 92), (52, 114), (20, 112)], STONE, STONE_DARK, "#D9D0C8")
	rock(svg, [(64, 88), (80, 62), (110, 66), (122, 96), (102, 114), (70, 112)], "#CFC6BF", STONE_DARK, "#E8E1DA")
	svg.save("icons/stone.svg")


def ingot(svg, x, y):
	front = poly_d([(x, y + 20), (x + 52, y + 20), (x + 44, y + 44), (x + 8, y + 44)])
	top = poly_d([(x + 10, y), (x + 44, y), (x + 52, y + 20), (x, y + 20)])
	solid(svg, front, "#7C8AA0", BLUE_LINE, "#5F6B82", right_half(x + 30))
	solid(svg, top, "#B9C6D8", BLUE_LINE)
	svg.line([(x + 16, y + 8), (x + 30, y + 8)], CREAM, 5)


def iron():
	svg = canvas()
	ingot(svg, 8, 68)
	ingot(svg, 68, 68)
	ingot(svg, 38, 24)
	svg.save("icons/iron.svg")


def fiber():
	svg = canvas()
	for dx, top in ((-30, 44), (-15, 30), (0, 36), (15, 28), (30, 46)):
		d = [(64 - dx * 0.5, 118), (64, 84), (64 + dx, top)]
		svg.curve(d, LEAF_LINE, 17)
		svg.curve(d, LEAF, 9)
	for x, y in ((31, 45), (64, 28), (97, 45)):
		petals = [(x + 13 * math.cos(math.radians(a)), y + 13 * math.sin(math.radians(a))) for a in range(-90, 270, 72)]
		for px, py in petals:
			svg.circle(px, py, 10, BLUE, BLUE_LINE, 6)
		for px, py in petals:
			svg.circle(px, py, 8.5, SKY)
		svg.circle(x, y, 9, PALE, GOLD_LINE, 4)
	svg.path("M40 76 Q64 88 88 76 L88 97 Q64 108 40 97 Z", AMBER, "#8A4A1E", W)
	svg.save("icons/fiber.svg")


def cloth():
	svg = canvas()
	sheet = "M30 46 L112 46 L112 100 Q92 112 72 102 Q52 94 30 106 Z"
	svg.shaded(sheet, BLUE, BLUE_LINE, W, [("M92 30 L130 30 L130 128 L92 128 Z", BLUE_DARK)])
	for y in (68, 86):
		svg.curve([(36, y), (72, y - 3), (108, y)], CREAM, 7)
	roll = "M30 20 L110 20 Q122 34 110 50 L30 50 Z"
	svg.shaded(roll, SKY, BLUE_LINE, W, [("M0 40 L128 40 L128 60 L0 60 Z", BLUE_DARK)])
	svg.ellipse(30, 35, 14, 15, BLUE, BLUE_LINE, W)
	svg.curve([(30, 28), (37, 35), (30, 42), (25, 36), (30, 33)], CREAM, 4.5)
	svg.save("icons/cloth.svg")


def winter_clothes():
	svg = canvas()
	sweater = "M44 22 Q64 36 84 22 L106 32 L122 82 L100 92 L94 70 L94 112 L34 112 L34 70 L28 92 L6 82 L22 32 Z"
	svg.shaded(sweater, ROOF, ROOF_LINE, W, [("M78 0 L130 0 L130 128 L78 128 Z", ROOF_DARK)])
	svg.clip(sweater)
	svg.path("M0 62 L128 62 L128 82 L0 82 Z", CREAM)
	svg.line([(0, 72), (10, 66), (22, 78), (34, 66), (46, 78), (58, 66), (70, 78), (82, 66), (94, 78), (106, 66), (118, 78), (128, 70)], BLUE_DARK, 6)
	svg.path("M30 100 L98 100 L98 116 L30 116 Z", CREAM, ROOF_LINE, 4)
	svg.end()
	svg.path(sweater, "none", ROOF_LINE, W)
	svg.path("M44 22 Q64 36 84 22 Q82 46 64 46 Q46 46 44 22 Z", CREAM, ROOF_LINE, W - 2)
	svg.save("icons/winter_clothes.svg")


def villagers(svg):
	person(svg, 40, 6, 0.82, BLUE, BLUE_DARK, BLUE_LINE, BARK)
	person(svg, 90, 10, 0.82, LEAF, LEAF_DARK, LEAF_LINE, "#C4542A")
	person(svg, 64, 20, 1.0, EMBER, ROOF_DARK, ROOF_LINE)


def villager(svg):
	person(svg, 64, 8, 1.1, EMBER, ROOF_DARK, ROOF_LINE)


def idle(svg):
	person(svg, 52, 18, 0.98, STONE, STONE_DARK, STONE_LINE)
	for x, y, s in ((88, 46, 12), (104, 22, 17)):
		points = [(x - s, y - s), (x + s, y - s), (x - s, y + s), (x + s, y + s)]
		stroke(svg, points, BLUE_LINE, SKY, 5)


def housing(svg):
	house_shape(svg)


def happiness(svg):
	svg.circle(64, 66, 52, GOLD, GOLD_LINE, W)
	svg.ellipse(46, 36, 16, 9, PALE)
	for x in (44, 84):
		svg.curve([(x - 11, 58), (x, 46), (x + 11, 58)], BARK, 8)
	svg.path("M34 74 Q64 82 94 74 Q88 104 64 104 Q40 104 34 74 Z", ROOF, BARK, W - 1)


def health(svg):
	solid(svg, heart_d(64, 66, 50), "#E8736C", ROOF_LINE, ROOF_DARK, right_half(76), ROSE, ellipse_d(40, 44, 15, 10))
	cross = poly_d([(54, 42), (74, 42), (74, 56), (88, 56), (88, 76), (74, 76), (74, 90), (54, 90), (54, 76), (40, 76), (40, 56), (54, 56)])
	svg.path(cross, CREAM, ROOF_LINE, W - 2)


def comfort(svg):
	solid(svg, rounded_d(20, 14, 88, 62, 26), ROSE, ROOF_LINE, "#C97C88", right_half(72))
	solid(svg, rounded_d(8, 58, 112, 40, 18), ROOF, ROOF_LINE, ROOF_DARK, lower_half(80))
	for x in (22, 106):
		stroke(svg, [(x, 98), (x, 114)], BARK, WOOD, 9)
	svg.path(heart_d(64, 42, 17), CREAM, ROOF_LINE, 4)


def hunger(svg):
	svg.ellipse(68, 70, 36, 36, CREAM, LINE, W)
	svg.ellipse(68, 70, 21, 21, CREAM_SHADE, LINE, 5)
	stroke(svg, [(16, 26), (16, 112)], STONE_LINE, STONE, 8)
	for x in (6, 16, 26):
		stroke(svg, [(x, 16), (x, 40)], STONE_LINE, STONE, 3)
	stroke(svg, [(118, 52), (118, 112)], STONE_LINE, STONE, 8)
	svg.ellipse(118, 34, 9, 22, STONE, STONE_LINE, 6)
	svg.circle(104, 100, 22, ROOF, ROOF_LINE, W - 1)
	svg.path(rounded_d(99, 87, 10, 16, 5), CREAM)
	svg.circle(104, 111, 5, CREAM)


def snowflake(svg, cx, cy, r, line, fill, width):
	arms = []
	for i in range(6):
		angle = math.radians(i * 60 - 90)
		dx, dy = math.cos(angle), math.sin(angle)
		tip = (cx + dx * r, cy + dy * r)
		arms.append([(cx, cy), tip])
		base = (cx + dx * r * 0.62, cy + dy * r * 0.62)
		for side in (-1, 1):
			a = angle + side * math.radians(48)
			arms.append([base, (base[0] + math.cos(a) * r * 0.32, base[1] + math.sin(a) * r * 0.32)])
	for arm in arms:
		svg.path(poly_d(arm, False), "none", line, width + W * 1.5)
	for arm in arms:
		svg.path(poly_d(arm, False), "none", fill, width)


def cold(svg):
	snowflake(svg, 64, 64, 50, BLUE_LINE, SKY, 9)
	svg.circle(64, 64, 10, CREAM, BLUE_LINE, 5)


def mask(svg):
	d = "M16 28 Q64 14 112 28 Q116 96 64 116 Q12 96 16 28 Z"
	solid(svg, d, VIOLET, VIOLET_LINE, "#7C66A8", right_half(72))
	for x in (42, 86):
		svg.curve([(x - 12, 54), (x, 44), (x + 12, 54)], VIOLET_LINE, 9)
	svg.path("M38 72 Q64 80 90 72 Q84 98 64 98 Q44 98 38 72 Z", CREAM, VIOLET_LINE, W - 1)


def spring(svg):
	for a in range(-90, 270, 72):
		svg.circle(64 + 30 * math.cos(math.radians(a)), 66 + 30 * math.sin(math.radians(a)), 24, ROSE, ROOF_LINE, W)
	for a in range(-90, 270, 72):
		svg.circle(64 + 29 * math.cos(math.radians(a)), 66 + 29 * math.sin(math.radians(a)), 20, ROSE)
	svg.circle(64, 66, 18, GOLD, GOLD_LINE, W - 1)


def summer(svg):
	for i in range(8):
		a = math.radians(i * 45)
		stroke(svg, [(64 + 42 * math.cos(a), 64 + 42 * math.sin(a)), (64 + 55 * math.cos(a), 64 + 55 * math.sin(a))], GOLD_LINE, AMBER, 9)
	svg.circle(64, 64, 30, GOLD, GOLD_LINE, W)
	svg.ellipse(53, 52, 11, 8, PALE)


def autumn(svg):
	d = "M64 8 L78 34 L98 24 L94 52 L120 52 L102 72 L114 86 L76 90 L70 100 L58 100 L52 90 L14 86 L26 72 L8 52 L34 52 L30 24 L50 34 Z"
	solid(svg, d, EMBER, ROOF_LINE, ROOF_DARK, right_half(64))
	stroke(svg, [(64, 44), (64, 116)], ROOF_LINE, AMBER, 6)
	for side in (-1, 1):
		svg.line([(64, 76), (64 + side * 24, 58)], AMBER, 5)


def winter(svg):
	snowflake(svg, 64, 58, 44, BLUE_LINE, CREAM, 8)
	d = "M8 112 Q30 88 56 102 Q80 86 120 112 Z"
	solid(svg, d, CREAM, BLUE_LINE, "#C9DAF0", right_half(72))


def cat_food(svg):
	svg.path("M20 62 L108 62 Q108 112 64 114 Q20 112 20 62 Z", CREAM, LINE, W)
	stroke(svg, [(48, 14), (44, 26), (52, 36)], LINE, CREAM, 5, True)
	stroke(svg, [(78, 10), (74, 24), (82, 34)], LINE, CREAM, 5, True)
	apple(svg, 46, 58, 20, ROOF, ROOF_DARK, ROOF_LINE)
	apple(svg, 82, 56, 20, LEAF, LEAF_DARK, LEAF_LINE)
	solid(svg, rounded_d(10, 62, 108, 16, 8), EMBER, ROOF_LINE, ROOF_DARK, lower_half(70))


def hammer(svg, x0, y0, x1, y1):
	stroke(svg, [(x0, y0), (x1, y1)], BARK, WOOD_LIGHT, 13)
	angle = math.atan2(y1 - y0, x1 - x0) + math.pi / 2
	dx, dy = math.cos(angle) * 27, math.sin(angle) * 27
	svg.path(capsule_d((x1 - dx, y1 - dy), (x1 + dx, y1 + dy), 14, 14), STONE, STONE_LINE, W)
	svg.line([(x1 - dx * 0.7, y1 - dy * 0.7), (x1 + dx * 0.5, y1 + dy * 0.5)], CREAM, 6)


def saw_tool(svg):
	blade = [(14, 66), (94, 30), (112, 62)]
	teeth = []
	for i in range(1, 9):
		t = i / 9
		x, y = 112 - 98 * t, 62 + 4 * t
		teeth.append((x + 6, y + 14))
		teeth.append((x, y))
	d = poly_d(blade + teeth)
	solid(svg, d, "#CFD8E4", BLUE_LINE, "#A9B6C9", lower_half(58))
	svg.path(rounded_d(82, 24, 36, 46, 14), WOOD, BARK, W)
	svg.path(rounded_d(94, 38, 13, 18, 6), BARK)


def cat_materials(svg):
	stroke(svg, [(24, 108), (86, 46)], BARK, WOOD_LIGHT, 13)
	head = "M58 24 Q92 10 118 46 Q110 62 100 68 Q84 40 58 36 Z"
	solid(svg, head, STONE, STONE_LINE, STONE_DARK, right_half(96))
	hammer(svg, 104, 108, 40, 42)


def crate(svg, x, y, w, h):
	solid(svg, rounded_d(x, y, w, h, 8), WOOD_LIGHT, BARK, WOOD, right_half(x + w * 0.62))
	svg.line([(x + 10, y + h - 10), (x + w - 10, y + 10)], BARK, 13)
	svg.line([(x + 10, y + h - 10), (x + w - 10, y + 10)], AMBER, 7)
	svg.path(rounded_d(x + 9, y + 9, w - 18, h - 18, 3), "none", BARK, 5)


def cat_storage(svg):
	crate(svg, 8, 62, 56, 54)
	crate(svg, 66, 62, 56, 54)
	crate(svg, 36, 10, 56, 52)


def cat_services(svg):
	solid(svg, heart_d(64, 48, 38), "#E8736C", ROOF_LINE, ROOF_DARK, right_half(72), ROSE, ellipse_d(48, 32, 11, 7))
	hand = "M8 86 Q26 72 46 86 L78 90 Q84 100 72 102 L54 100 L80 106 L112 84 Q124 82 120 94 Q96 120 70 120 L36 112 L8 116 Z"
	solid(svg, hand, "#F6C9A0", LINE, "#E2A87E", lower_half(106))


def cat_beauty(svg):
	bow = "M64 62 Q30 20 12 36 Q2 64 18 92 Q34 104 64 70 Q94 104 110 92 Q126 64 116 36 Q98 20 64 62 Z"
	solid(svg, bow, ROSE, ROOF_LINE, "#C97C88", right_half(64))
	svg.circle(64, 66, 16, ROOF, ROOF_LINE, W)
	svg.path(poly_d(star_points(100, 108, 17, 7, 4)), GOLD, GOLD_LINE, 5)


def cat_roads(svg):
	road = "M46 10 L82 10 L120 118 L8 118 Z"
	solid(svg, road, STONE, STONE_LINE, STONE_DARK, right_half(64))
	for y, h, w in ((22, 14, 7), (52, 18, 9), (88, 22, 12)):
		svg.path(rounded_d(64 - w / 2, y, w, h, 3), CREAM)
	for x, y in ((18, 44), (108, 44), (10, 74), (116, 74)):
		svg.circle(x, y, 9, LEAF, LEAF_LINE, 4)


def build(svg):
	hammer(svg, 26, 110, 78, 46)


def campfire(svg):
	log(svg, 26, 112, 96, 94, 10)
	log(svg, 102, 112, 34, 94, 10)
	flame = "M64 8 C70 30 102 40 98 70 C96 94 78 100 64 100 C46 100 30 90 30 68 C30 50 44 44 46 30 C56 36 58 44 58 50 C66 40 68 26 64 8 Z"
	solid(svg, flame, EMBER, ROOF_LINE, "#D9542F", right_half(76))
	svg.path("M64 50 C72 64 82 68 80 82 C78 94 70 97 64 97 C54 97 48 90 48 80 C48 68 62 64 64 50 Z", GOLD)


def settings(svg):
	points = []
	for i in range(8):
		for offset, radius in ((-13, 42), (-9, 57), (9, 57), (13, 42)):
			a = math.radians(i * 45 + offset)
			points.append((64 + radius * math.cos(a), 64 + radius * math.sin(a)))
	solid(svg, poly_d(points), STONE, STONE_LINE, STONE_DARK, right_half(68))
	svg.circle(64, 64, 19, CREAM, STONE_LINE, W)


def close(svg):
	for a, b in (((28, 28), (100, 100)), ((100, 28), (28, 100))):
		svg.path(poly_d([a, b], False), "none", LINE, 34)
	for a, b in (((28, 28), (100, 100)), ((100, 28), (28, 100))):
		svg.path(poly_d([a, b], False), "none", ROOF, 19)


def back(svg):
	d = poly_d([(10, 64), (60, 18), (60, 44), (116, 44), (116, 84), (60, 84), (60, 110)])
	solid(svg, d, AMBER, LINE, EMBER, lower_half(66))


def confirm(svg):
	stroke(svg, [(22, 68), (52, 98), (106, 32)], LEAF_LINE, LEAF, 20)


def cancel(svg):
	svg.circle(64, 64, 52, ROOF, ROOF_LINE, W)
	for a, b in (((43, 43), (85, 85)), ((85, 43), (43, 85))):
		svg.path(poly_d([a, b], False), "none", CREAM, 17)


def upgrade(svg):
	d = poly_d([(64, 8), (114, 62), (86, 62), (86, 116), (42, 116), (42, 62), (14, 62)])
	solid(svg, d, LEAF, LEAF_LINE, LEAF_DARK, right_half(64))
	svg.path(poly_d(star_points(64, 70, 16, 7)), CREAM)


def demolish(svg):
	walls = "M16 64 L52 70 L44 86 L56 96 L48 114 L16 110 Z"
	solid(svg, walls, PALE, LINE)
	walls = "M68 72 L112 64 L112 110 L66 114 L74 98 L62 88 Z"
	solid(svg, walls, CREAM_SHADE, LINE)
	roof = "M10 62 L48 24 L62 38 L52 48 L62 60 L52 68 Z"
	solid(svg, roof, ROOF, ROOF_LINE)
	roof = "M70 36 L84 26 L120 62 L76 68 L82 54 L68 48 Z"
	solid(svg, roof, ROOF_DARK, ROOF_LINE)
	for x, y, r in ((60, 14, 7), (100, 16, 9), (58, 118, 6)):
		svg.circle(x, y, r, STONE, STONE_LINE, 4)


def pause(svg):
	for x in (24, 74):
		solid(svg, rounded_d(x, 18, 30, 92, 12), AMBER, LINE, EMBER, right_half(x + 18))


def resume(svg):
	d = "M30 20 Q30 8 42 14 L108 54 Q120 64 108 74 L42 114 Q30 120 30 108 Z"
	solid(svg, d, LEAF, LEAF_LINE, LEAF_DARK, lower_half(68))


def automatic(svg):
	for a0, a1 in ((200, 340), (20, 160)):
		points = [(64 + 42 * math.cos(math.radians(a)), 64 + 42 * math.sin(math.radians(a))) for a in range(a0, a1 + 1, 14)]
		stroke(svg, points, BLUE_LINE, SKY, 14, True)
	for a in (342, 162):
		t = math.radians(a)
		px, py = 64 + 42 * math.cos(t), 64 + 42 * math.sin(t)
		tx, ty = -math.sin(t), math.cos(t)
		nx, ny = math.cos(t), math.sin(t)
		head = poly_d([(px + nx * 18, py + ny * 18), (px + tx * 24, py + ty * 24), (px - nx * 18, py - ny * 18)])
		svg.path(head, SKY, BLUE_LINE, W - 1)
	svg.path(poly_d(star_points(64, 64, 19, 8)), GOLD, GOLD_LINE, 4)


def locate(svg):
	svg.ellipse(64, 112, 30, 9, CREAM_SHADE, LINE, 4)
	d = "M64 112 C40 80 24 66 24 48 C24 24 42 8 64 8 C86 8 104 24 104 48 C104 66 88 80 64 112 Z"
	solid(svg, d, ROOF, ROOF_LINE, ROOF_DARK, right_half(64))
	svg.circle(64, 48, 18, CREAM, ROOF_LINE, W)


def info(svg):
	svg.circle(64, 64, 52, BLUE, BLUE_LINE, W)
	svg.circle(64, 36, 10, CREAM)
	svg.path(rounded_d(54, 54, 20, 50, 9), CREAM)


def lock(svg):
	stroke(svg, [(40, 62), (40, 38), (48, 22), (64, 18), (80, 22), (88, 38), (88, 62)], STONE_LINE, STONE, 13, True)
	solid(svg, rounded_d(20, 56, 88, 62, 14), GOLD, GOLD_LINE, "#D9A32E", right_half(74))
	svg.circle(64, 80, 10, BARK)
	svg.path(poly_d([(60, 82), (68, 82), (72, 102), (56, 102)]), BARK)


def time(svg):
	for y in (8, 108):
		solid(svg, rounded_d(22, y, 84, 13, 6), WOOD_LIGHT, BARK)
	glass = "M34 22 L94 22 Q94 48 72 64 Q94 80 94 108 L34 108 Q34 80 56 64 Q34 48 34 22 Z"
	solid(svg, glass, "#D9EEF7", BLUE_LINE)
	svg.path("M44 40 L84 40 Q80 52 64 62 Q48 52 44 40 Z", AMBER)
	svg.path("M42 104 Q46 84 64 78 Q82 84 86 104 Z", AMBER)
	svg.line([(64, 62), (64, 82)], AMBER, 5)


def worker(svg):
	person(svg, 64, 18, 1.0, BLUE, BLUE_DARK, BLUE_LINE)
	helmet = "M28 46 Q30 8 64 8 Q98 8 100 46 Z"
	solid(svg, helmet, GOLD, GOLD_LINE, "#D9A32E", right_half(72))
	svg.path(rounded_d(20, 40, 88, 12, 6), GOLD, GOLD_LINE, W - 1)


def reach(svg):
	for rx, ry, fill in ((58, 38, "#CFE8F5"), (38, 25, SKY), (18, 12, BLUE)):
		svg.ellipse(64, 84, rx, ry, fill, BLUE_LINE, 6)
	stroke(svg, [(64, 82), (64, 26)], BARK, WOOD_LIGHT, 8)
	solid(svg, poly_d([(64, 10), (106, 26), (64, 46)]), EMBER, ROOF_LINE)


def speed(svg):
	for x in (16, 62):
		d = poly_d([(x, 20), (x + 52, 64), (x, 108), (x, 80), (x + 18, 64), (x, 48)])
		solid(svg, d, AMBER, LINE, EMBER, lower_half(64))


def speaker(svg):
	d = poly_d([(12, 46), (36, 46), (66, 18), (66, 110), (36, 82), (12, 82)])
	solid(svg, d, AMBER, LINE, EMBER, lower_half(66))
	for r, a in ((24, 45), (44, 48)):
		points = [(68 + r * math.cos(math.radians(t)), 64 + r * math.sin(math.radians(t))) for t in range(-a, a + 1, 15)]
		stroke(svg, points, BLUE_LINE, SKY, 7, True)


def music(svg):
	stroke(svg, [(48, 96), (48, 28), (104, 16), (104, 84)], VIOLET_LINE, VIOLET, 10)
	stroke(svg, [(48, 44), (104, 32)], VIOLET_LINE, VIOLET, 8)
	for x, y in ((34, 98), (90, 88)):
		svg.ellipse(x, y, 20, 15, VIOLET, VIOLET_LINE, W)


def language(svg):
	svg.circle(64, 64, 52, SKY, BLUE_LINE, W)
	svg.ellipse(64, 64, 22, 52, "none", BLUE_LINE, 5)
	svg.line([(14, 64), (114, 64)], BLUE_LINE, 5)
	for y, half in ((38, 45), (90, 45)):
		svg.line([(64 - half, y), (64 + half, y)], BLUE_LINE, 5)


def warning(svg):
	d = "M56 16 Q64 4 72 16 L120 102 Q124 116 110 116 L18 116 Q4 116 8 102 Z"
	solid(svg, d, GOLD, GOLD_LINE, "#D9A32E", right_half(72))
	svg.path(rounded_d(55, 42, 18, 40, 8), BARK)
	svg.circle(64, 98, 10, BARK)


def critical(svg):
	d = poly_d([(40, 8), (88, 8), (120, 40), (120, 88), (88, 120), (40, 120), (8, 88), (8, 40)])
	solid(svg, d, ROOF, ROOF_LINE, ROOF_DARK, right_half(72))
	svg.path(rounded_d(54, 26, 20, 50, 9), CREAM)
	svg.circle(64, 96, 11, CREAM)


def footprint(svg):
	diamond = poly_d([(64, 16), (120, 64), (64, 112), (8, 64)])
	solid(svg, diamond, LEAF, LEAF_LINE, LEAF_DARK, right_half(64))
	for a, b in (((36, 40), (92, 88)), ((92, 40), (36, 88))):
		svg.line([a, b], CREAM, 6)


def plus(svg):
	d = poly_d([(48, 14), (80, 14), (80, 48), (114, 48), (114, 80), (80, 80), (80, 114), (48, 114), (48, 80), (14, 80), (14, 48), (48, 48)])
	solid(svg, d, LEAF, LEAF_LINE, LEAF_DARK, lower_half(70))


def minus(svg):
	solid(svg, rounded_d(14, 46, 100, 36, 12), AMBER, LINE, EMBER, lower_half(66))


def full(svg):
	crate(svg, 16, 46, 96, 72)
	svg.path(poly_d([(64, 6), (92, 38), (36, 38)]), ROOF, ROOF_LINE, W - 1)


def bed(svg):
	stroke(svg, [(14, 34), (14, 108)], BARK, WOOD_LIGHT, 11)
	stroke(svg, [(114, 66), (114, 108)], BARK, WOOD_LIGHT, 11)
	solid(svg, rounded_d(14, 70, 100, 24, 6), CREAM, LINE)
	svg.ellipse(36, 62, 18, 12, CREAM, LINE, 5)
	solid(svg, "M52 60 Q112 52 114 74 L114 94 L52 94 Z", ROOF, ROOF_LINE, ROOF_DARK, lower_half(80))


def chart(svg):
	svg.path(rounded_d(8, 10, 112, 108, 16), CREAM, LINE, W)
	for x, top, fill in ((24, 68, LEAF), (54, 30, AMBER), (84, 50, BLUE)):
		svg.path(rounded_d(x, top, 22, 102 - top, 6), fill, LINE, 5)


def farmer(svg):
	brim = ellipse_d(58, 70, 54, 22)
	solid(svg, brim, GOLD, GOLD_LINE, "#D9A32E", lower_half(74))
	crown = "M30 68 Q30 24 58 24 Q86 24 86 68 Q58 80 30 68 Z"
	solid(svg, crown, PALE, GOLD_LINE, GOLD, right_half(64))
	svg.curve([(30, 62), (58, 72), (86, 62)], ROOF, 10)
	wheat(svg, 100, 120, 12, 70)


def axe(svg):
	stroke(svg, [(28, 114), (86, 34)], BARK, WOOD_LIGHT, 13)
	head = "M58 24 L90 10 Q126 36 110 74 Q98 60 80 54 Z"
	solid(svg, head, "#CFD8E4", BLUE_LINE, "#A9B6C9", right_half(96))


def scissors(svg, cx, cy):
	for side in (-1, 1):
		stroke(svg, [(cx - side * 24, cy + 28), (cx + side * 32, cy - 46)], BLUE_LINE, "#CFD8E4", 10)
	for side in (-1, 1):
		x, y = cx - side * 28, cy + 36
		svg.circle(x, y, 17, "none", LINE, 17)
		svg.circle(x, y, 17, "none", ROOF, 8)
	svg.circle(cx + 1, cy - 8, 6, GOLD, GOLD_LINE, 4)


def tailor(svg):
	scissors(svg, 54, 60)
	stroke(svg, [(92, 112), (112, 20)], STONE_LINE, CREAM, 6)
	svg.curve([(110, 26), (124, 50), (104, 72), (120, 100)], ROOF, 6)


def fisher(svg):
	stroke(svg, [(14, 112), (96, 14)], BARK, WOOD_LIGHT, 9)
	svg.line([(96, 14), (102, 78)], LINE, 5)
	stroke(svg, [(102, 78), (102, 96), (92, 106), (82, 98), (84, 88)], STONE_LINE, STONE, 7, True)
	fish_shape(svg, 46, 92, 0.6)


def healer(svg):
	solid(svg, leaf_d(64, 66, 30, 8, 30), LEAF, LEAF_LINE, LEAF_DARK, right_half(48))
	solid(svg, leaf_d(68, 66, 106, 18, 28), LEAF, LEAF_LINE, LEAF_DARK, right_half(88))
	bowl = "M14 62 L114 62 Q110 114 64 116 Q18 114 14 62 Z"
	solid(svg, bowl, "#CFC6BF", STONE_LINE, STONE_DARK, right_half(74))
	solid(svg, rounded_d(10, 58, 108, 14, 7), CREAM_SHADE, STONE_LINE)


def entertainer(svg):
	solid(svg, "M18 62 L110 62 L102 112 Q64 124 26 112 Z", ROOF, ROOF_LINE, ROOF_DARK, right_half(70))
	svg.line([(20, 66), (38, 108), (58, 68), (70, 112), (90, 68), (100, 106), (108, 66)], GOLD, 6)
	svg.ellipse(64, 60, 48, 18, CREAM, ROOF_LINE, W)
	for x0, y0, x1, y1 in ((20, 10, 58, 52), (108, 10, 70, 52)):
		stroke(svg, [(x0, y0), (x1, y1)], BARK, WOOD_LIGHT, 7)
		svg.circle(x0, y0, 9, PALE, BARK, 5)


def carpenter(svg):
	saw_tool(svg)
	solid(svg, rounded_d(12, 94, 104, 22, 6), "#E8B477", BARK, WOOD_LIGHT, lower_half(108))


def pickaxe(svg):
	stroke(svg, [(34, 116), (74, 42)], BARK, WOOD_LIGHT, 13)
	head = "M10 50 Q56 0 120 46 L112 58 Q66 34 24 62 Z"
	solid(svg, head, STONE, STONE_LINE, STONE_DARK, right_half(70))


def miner(svg):
	pickaxe(svg)
	rock(svg, [(72, 96), (88, 76), (112, 82), (120, 104), (104, 118), (78, 114)], STONE, STONE_DARK, "#D9D0C8")


def herder(svg):
	stroke(svg, [(96, 118), (96, 30), (86, 16), (70, 18), (64, 32)], BARK, WOOD_LIGHT, 10, True)
	for x, y, r in ((28, 80, 18), (46, 70, 20), (64, 82, 18), (44, 92, 20)):
		svg.circle(x, y, r, CREAM, LINE, W)
	for x, y, r in ((28, 80, 15), (46, 70, 17), (64, 82, 15), (44, 92, 17)):
		svg.circle(x, y, r, CREAM)
	svg.ellipse(24, 86, 15, 19, "#7A5A52", LINE, W - 1)
	svg.circle(21, 82, 3.5, CREAM)


def optometrist(svg):
	for x in (36, 92):
		svg.circle(x, 68, 26, "#D9EEF7", LINE, 18)
		svg.circle(x, 68, 26, "none", ROOF, 8)
		svg.line([(x - 12, 62), (x - 2, 52)], CREAM, 6)
	stroke(svg, [(58, 60), (64, 54), (70, 60)], LINE, ROOF, 7, True)


def hairdresser(svg):
	scissors(svg, 44, 62)
	solid(svg, rounded_d(84, 14, 28, 100, 10), VIOLET, VIOLET_LINE, "#7C66A8", right_half(100))
	for y in range(26, 108, 14):
		svg.line([(86, y), (100, y)], VIOLET_LINE, 5)


def stylist(svg):
	stroke(svg, [(64, 46), (64, 34), (76, 26), (74, 12), (58, 14)], STONE_LINE, STONE, 8, True)
	stroke(svg, [(64, 46), (12, 90), (116, 90), (64, 46)], BARK, WOOD_LIGHT, 11)
	solid(svg, "M38 90 L90 90 L104 120 Q64 128 24 120 Z", ROSE, ROOF_LINE, "#C97C88", right_half(70))


def unassigned(svg):
	person(svg, 52, 16, 1.0, CREAM_SHADE, STONE, STONE_LINE)
	svg.circle(98, 32, 26, BLUE, BLUE_LINE, W)
	svg.curve([(88, 24), (98, 17), (108, 26), (98, 36), (98, 40)], CREAM, 8)
	svg.circle(98, 49, 5, CREAM)


RESOURCES = [food, grain, fish, fruit, meat, hide, wood, firewood, plank, stone, iron, fiber, cloth, winter_clothes]

PROFESSIONS = [
	farmer, tailor, fisher, healer, entertainer, carpenter, miner, herder, optometrist, hairdresser, stylist, unassigned,
]

def eraser(svg):
	body = poly_d([(20, 76), (72, 24), (112, 64), (76, 100), (44, 100)])
	solid(svg, body, ROSE, ROOF_LINE, ROOF, lower_half(70))
	solid(svg, poly_d([(20, 76), (44, 52), (84, 92), (76, 100), (44, 100)]), CREAM, LINE)
	svg.line([(24, 116), (110, 116)], LINE, W)


def move(svg):
	for points in (
		[(64, 8), (84, 34), (72, 34), (72, 56), (94, 56), (94, 44), (120, 64), (94, 84), (94, 72), (72, 72), (72, 94), (84, 94), (64, 120), (44, 94), (56, 94), (56, 72), (34, 72), (34, 84), (8, 64), (34, 44), (34, 56), (56, 56), (56, 34), (44, 34)],
	):
		solid(svg, poly_d(points), AMBER, LINE, EMBER, lower_half(64))


def island(svg):
	svg.circle(64, 64, 56, BLUE, BLUE_LINE, W)
	solid(svg, poly_d([(64, 30), (104, 64), (64, 98), (24, 64)]), LEAF, LEAF_LINE, LEAF_DARK, right_half(64))


def cart(svg):
	solid(svg, poly_d([(20, 42), (112, 42), (98, 86), (36, 86)]), WOOD_LIGHT, BARK, WOOD, lower_half(66))
	stroke(svg, [(6, 24), (24, 30), (36, 86)], BARK, WOOD, 8)
	svg.circle(66, 100, 18, STONE, STONE_LINE, W)
	svg.circle(66, 100, 5, STONE_LINE)
	solid(svg, rounded_d(40, 16, 30, 28, 6), GOLD, GOLD_LINE)
	solid(svg, rounded_d(72, 22, 28, 22, 6), EMBER, ROOF_LINE)


INTERFACE = [
	villagers, villager, idle, housing, happiness, health, comfort, hunger, cold, spring, summer, autumn, winter,
	cat_food, cat_materials, cat_storage, cat_services, cat_beauty, cat_roads, build, campfire, settings, close,
	back, confirm, cancel, upgrade, demolish, pause, resume, automatic, locate, info, lock, time, worker, reach,
	speed, music, language, warning, critical, footprint, plus, minus, full, bed, chart, eraser, move, island, cart,
]

ALIASES = {
	"fun": mask,
	"cat_housing": housing,
	"roads": cat_roads,
	"sound": speaker,
}

PROFESSION_ALIASES = {
	"lumberjack": axe,
	"builder": build,
}


def save_drawing(draw, path):
	svg = canvas()
	draw(svg)
	svg.save(path)


def build_icons():
	for draw in RESOURCES:
		draw()
	for draw in INTERFACE:
		save_drawing(draw, f"icons/ui/{draw.__name__}.svg")
	for name, draw in ALIASES.items():
		save_drawing(draw, f"icons/ui/{name}.svg")
	for draw in PROFESSIONS:
		save_drawing(draw, f"icons/professions/{draw.__name__}.svg")
	for name, draw in PROFESSION_ALIASES.items():
		save_drawing(draw, f"icons/professions/{name}.svg")
