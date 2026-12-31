from svg import Svg, ellipse_d, smooth_d
from characters import INK, LINE

SCALE = 0.66
BLANKET = ("#FFFFFF", "#D6D6DE", "#F1F1F6")


def load_canvas():
	return Svg(-80, -64, 160, 128, SCALE)


def crate():
	svg = load_canvas()
	svg.path("M-48 -30 H48 L46 36 H-46 Z", "#CE915F", INK, LINE)
	svg.path("M-54 -38 H54 V-22 H-54 Z", "#E0A86E", INK, LINE)
	for x in (-30, 30):
		svg.line([(x, -20), (x, 34)], "#80503A", 9)
	svg.line([(-28, 30), (28, -14)], "#AB6F47", 11)
	return svg


def sack():
	svg = load_canvas()
	body = smooth_d([(-16, -30), (-46, -6), (-52, 30), (-28, 42), (28, 42), (52, 30), (46, -6), (16, -30)], True, 0.8)
	svg.shaded(body, "#E9CF9E", INK, LINE, [(ellipse_d(44, 20, 24, 44), "#C9A873")])
	svg.path("M-16 -30 L-26 -50 Q0 -40 26 -50 L16 -30 Z", "#E9CF9E", INK, LINE)
	svg.line([(-18, -30), (18, -30)], INK, 13)
	svg.line([(-18, -30), (18, -30)], "#E06A52", 7)
	svg.curve([(-24, 2), (-8, 10), (8, 4)], "#C9A873", 5)
	return svg


def basket():
	svg = load_canvas()
	svg.curve([(-38, -10), (-22, -48), (22, -48), (38, -10)], INK, 17)
	svg.curve([(-38, -10), (-22, -48), (22, -48), (38, -10)], "#AB6F47", 9)
	for x, y, color in ((-26, -16, "#E06A52"), (-6, -24, "#93CB70"), (16, -18, "#FFBC54"), (32, -10, "#E06A52"), (-40, -8, "#93CB70"), (4, -10, "#E06A52")):
		svg.circle(x, y, 15, color, INK, 4.5)
	body = "M-54 -10 H54 Q50 40 26 42 H-26 Q-50 40 -54 -10 Z"
	svg.shaded(body, "#CE915F", INK, LINE, [(ellipse_d(48, 24, 22, 40), "#AB6F47")])
	svg.clip(body)
	for y in (6, 22):
		svg.line([(-60, y), (60, y)], "#80503A", 5)
	for x in range(-42, 56, 21):
		svg.line([(x, -10), (x * 0.82, 44)], "#80503A", 4)
	svg.end()
	svg.path("M-58 -16 H58 V-4 H-58 Z", "#E0BC80", INK, LINE)
	return svg


def log():
	svg = load_canvas()
	svg.path("M-58 -20 H52 V26 H-58 Z", "#A9704A", INK, LINE)
	for x, y in ((-40, -6), (-8, 10), (22, -4)):
		svg.line([(x, y), (x + 22, y)], "#80503A", 6)
	svg.ellipse(-58, 3, 12, 23, "#E9B87C", INK, LINE)
	svg.ellipse(52, 3, 13, 23, "#E9B87C", INK, LINE)
	svg.ellipse(52, 3, 6, 12, "none", "#A9704A", 3.5)
	svg.curve([(6, -20), (10, -34), (24, -34)], INK, 8)
	svg.ellipse(28, -36, 10, 6, "#93CB70", INK, 3.5)
	return svg


def fish():
	svg = load_canvas()
	for dy, color, shade in ((-14, "#9FC6DE", "#74A6C6"), (16, "#8FBBD6", "#5089AE")):
		body = smooth_d([(-50, dy), (-24, dy - 18), (18, dy - 14), (38, dy), (18, dy + 15), (-24, dy + 17)], True, 0.8)
		svg.path(f"M34 {dy} L60 {dy - 18} Q50 {dy} 60 {dy + 18} Z", shade, INK, LINE)
		svg.shaded(body, color, INK, LINE, [(ellipse_d(0, dy + 20, 44, 14), shade)])
		svg.circle(-30, dy - 3, 5.5, INK)
		svg.curve([(-14, dy - 10), (-8, dy), (-14, dy + 10)], shade, 4.5)
	return svg


def planks():
	svg = load_canvas()
	for dy, color in ((14, "#C9925F"), (-4, "#E0A86E"), (-22, "#EBBB82")):
		svg.path(f"M-68 {dy} H62 V{dy + 17} H-68 Z", color, INK, LINE)
		svg.path(f"M62 {dy} l8 -5 v17 l-8 5 Z", "#AB6F47", INK, 4)
		svg.line([(-44, dy + 9), (-10, dy + 9)], "#AB6F47", 3.5)
	for x in (-36, 34):
		svg.line([(x, -24), (x, 32)], INK, 13)
		svg.line([(x, -24), (x, 32)], "#E0BC80", 7)
	return svg


def stone():
	svg = load_canvas()
	body = "M-50 14 L-40 -24 L-8 -40 L30 -34 L52 -6 L44 32 L6 40 L-32 36 Z"
	svg.shaded(body, "#BDB5AE", INK, LINE, [(ellipse_d(46, 24, 34, 44), "#948B94")])
	svg.curve([(-32, -16), (-10, -30), (16, -28)], "#E4DED7", 8)
	svg.curve([(2, -2), (12, 10), (8, 24)], "#948B94", 5)
	return svg


LOADS = {"crate": crate, "sack": sack, "basket": basket, "log": log, "fish": fish, "planks": planks, "stone": stone}


def blanket():
	svg = Svg(-384, -96, 448, 448, 0.5)
	axis = (-0.894, 0.447)
	across = (0.447, 0.894)

	def at(along, side, lift=0.0):
		return (
			(axis[0] * along + across[0] * side) * 4.0,
			(axis[1] * along + across[1] * side - lift) * 4.0,
		)

	top = [at(36, -30), at(32, 0, 7), at(36, 30)]
	foot = [at(82, 29), at(88, 0, 4), at(82, -29)]
	cover = smooth_d(top + foot, True, 0.45)
	side = smooth_d([at(36, 30), at(82, 29), at(82, 29, -9), at(36, 30, -9)], True, 0.2)
	svg.path(side, BLANKET[1], INK, LINE)
	svg.shaded(cover, BLANKET[0], INK, LINE, [(smooth_d([at(38, 12), at(84, 12), at(84, 40), at(38, 40)], True, 0.3), BLANKET[2])])
	svg.curve([at(52, -20, 4), at(62, -2, 9), at(76, 6, 4)], BLANKET[1], 8)
	svg.curve([at(58, 16, 1), at(70, 20, 3), at(80, 18, 1)], BLANKET[1], 7)
	fold = smooth_d([at(36, -30), at(32, 0, 7), at(36, 30), at(46, 30), at(43, 0, 9), at(46, -30)], True, 0.35)
	svg.path(fold, BLANKET[2], INK, LINE)
	svg.save("characters/bed/blanket.svg")


def build_loads():
	for name, draw in LOADS.items():
		draw().save(f"characters/loads/{name}.svg")
	blanket()
