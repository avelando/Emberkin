from svg import ellipse_d, smooth_d
from characters import canvas, side, mirrored, INK, LINE
from faces import CENTRE, EYE_Y, eye_centre

WHITE = "#FFF9F0"
CORAL = "#EE8591"
HONEY = "#FFC352"
SKY = "#74B6DB"
LEAF = "#86C265"
PLUM = "#9E66B0"
RED = "#E4604E"
TEAL = "#48A79E"
GOLD = "#FFD45C"
AQUA = "#9BE0F2"


def save(svg, view, name):
	svg.save(f"characters/{view}/accessories/{name}.svg")


def flower(svg, x, y, r, petal, heart=HONEY):
	for dx, dy in ((0, -1), (0.95, -0.31), (0.59, 0.81), (-0.59, 0.81), (-0.95, -0.31)):
		svg.circle(x + dx * r, y + dy * r, r * 0.72, petal, INK, 4)
	svg.circle(x, y, r * 0.62, heart, INK, 3.5)


def leaf(svg, x, y, dx, dy, color=LEAF):
	mx, my = x + dx / 2, y + dy / 2
	svg.path(f"M{x} {y} Q{mx - dy * 0.45} {my + dx * 0.45} {x + dx} {y + dy} Q{mx + dy * 0.45} {my - dx * 0.45} {x} {y} Z", color, INK, 4)
	svg.line([(x, y), (x + dx * 0.7, y + dy * 0.7)], INK, 2.5)


def flower_clip(svg, view):
	s = side(view)
	leaf(svg, -112 * s, -334, -26 * s, 16)
	flower(svg, -108 * s, -350, 19, WHITE)


def bow(svg, view):
	s = side(view)
	x, y = -92 * s, -390
	for direction in (-1, 1):
		d = smooth_d([(x, y), (x + 38 * direction, y - 28), (x + 50 * direction, y - 4), (x + 38 * direction, y + 22)], True, 0.7)
		svg.path(d, RED, INK, LINE)
		svg.line([(x + 14 * direction, y), (x + 32 * direction, y - 4)], "#B4433F", 5)
	svg.ellipse(x, y, 12, 15, RED, INK, LINE)


def headband(svg, view):
	s = side(view)
	points = mirrored([(-136, -296), (-102, -366), (-30, -398), (40, -398), (108, -364), (138, -296)], s)
	svg.curve(points, INK, 27)
	svg.curve(points, TEAL, 17)
	for x, y in mirrored([(-86, -376), (-32, -397), (30, -399), (84, -381)], s):
		svg.circle(x, y, 4, WHITE)


def flower_crown(svg, view):
	s = side(view)
	points = mirrored([(-128, -322), (-90, -374), (-30, -398), (40, -398), (100, -372), (132, -322)], s)
	svg.curve(points, INK, 17)
	svg.curve(points, "#5E9E5A", 9)
	colors = (WHITE, CORAL, HONEY, WHITE, CORAL, SKY)
	for (x, y), color in zip(points, colors):
		leaf(svg, x, y, 24 * s, 12)
		flower(svg, x, y - 2, 13, color, HONEY if color != HONEY else WHITE)


def beret(svg, view):
	s = side(view)
	body = smooth_d(mirrored([(-138, -356), (-126, -426), (-52, -460), (40, -450), (92, -410), (78, -382), (0, -388), (-80, -362), (-116, -340)], s), True, 0.9)
	svg.shaded(body, PLUM, INK, LINE, [(ellipse_d(60 * s, -386, 96, 34), "#7D4E91")])
	svg.line([(-46 * s, -454), (-54 * s, -465)], INK, 14)


def sprig(svg, view):
	s = side(view)
	leaf(svg, -104 * s, -342, -46 * s, -34)
	leaf(svg, -104 * s, -342, -54 * s, 4, "#B5D77A")
	leaf(svg, -104 * s, -342, -18 * s, -50, "#5FA05A")
	svg.circle(-102 * s, -340, 9, RED, INK, 4)


def hair_pins(svg, view):
	s = side(view)
	for y, color in ((-330, HONEY), (-306, SKY)):
		points = [(72 * s, y), (110 * s, y - 14)]
		svg.line(points, INK, 18)
		svg.line(points, color, 10)


def frame(svg, d, core):
	svg.path(d, "none", INK, 14)
	svg.path(d, "none", core, 6.5)


def round_glasses(svg, view):
	for sign in (-1, 1):
		x = eye_centre(sign)[0]
		frame(svg, ellipse_d(x, EYE_Y + 2, 43, 41), GOLD)
		svg.curve([(x - 24, EYE_Y - 15), (x - 16, EYE_Y - 23), (x - 6, EYE_Y - 26)], "#FFFFFF", 6, 0.8)
	frame(svg, smooth_d([(CENTRE - 16, EYE_Y - 6), (CENTRE + 1, EYE_Y - 14), (CENTRE + 17, EYE_Y - 6)], False), GOLD)


def square_glasses(svg, view):
	for sign in (-1, 1):
		x = eye_centre(sign)[0]
		d = smooth_d([(x - 38, EYE_Y - 28), (x, EYE_Y - 32), (x + 38, EYE_Y - 28), (x + 39, EYE_Y + 6), (x + 28, EYE_Y + 32), (x - 28, EYE_Y + 32), (x - 39, EYE_Y + 6)], True, 0.5)
		frame(svg, d, AQUA)
		svg.line([(x - 24, EYE_Y - 17), (x - 12, EYE_Y - 23)], "#FFFFFF", 5.5, 0.8)
	frame(svg, f"M{CENTRE - 14} {EYE_Y - 14} H{CENTRE + 16}", AQUA)


def freckles(svg, view):
	for centre in (CENTRE - 78, CENTRE + 82):
		for dx, dy in ((-15, -4), (-3, 3), (10, -5), (15, 6)):
			svg.circle(centre + dx, -200 + dy, 3.6, "#9A4E3A", opacity=0.8)


def bandage(svg, view):
	svg.group("rotate(-24 -82 -196)")
	svg.path("M-106 -207 h48 q9 11 0 22 h-48 q-9 -11 0 -22 Z", "#FFE0B8", INK, 4)
	svg.path("M-91 -207 h18 v22 h-18 Z", "#F3C28F")
	for x in (-86, -78):
		svg.circle(x, -196, 2.4, INK)
	svg.end()


def earrings(svg, view):
	s = side(view)
	svg.circle(-121 * s, -201, 11, "none", INK, 11)
	svg.circle(-121 * s, -201, 11, "none", HONEY, 6)


def neckerchief(svg, view):
	s = side(view)
	cloth = smooth_d(mirrored([(-48, -168), (2, -158), (50, -168), (30, -140), (6, -112), (-2, -112), (-26, -140)], s), True, 0.55)
	svg.shaded(cloth, SKY, INK, LINE, [(ellipse_d(46, -130, 26, 38), "#4E8CB4")])
	if view == "front":
		for x, y in ((-18, -144), (6, -130), (24, -146)):
			svg.circle(x, y, 4, WHITE)


def beads(svg, view):
	s = side(view)
	points = mirrored([(-38, -158), (-24, -142), (-8, -132), (8, -130), (24, -136), (38, -152)], s)
	svg.curve(points, INK, 5)
	for index, (x, y) in enumerate(points):
		svg.circle(x, y, 9.5, (CORAL, HONEY, TEAL)[index % 3], INK, 4)


ACCESSORIES = {
	"round_glasses": (round_glasses, ("front",)),
	"square_glasses": (square_glasses, ("front",)),
	"freckles": (freckles, ("front",)),
	"bandage": (bandage, ("front",)),
	"earrings": (earrings, ("front", "back")),
	"flower_clip": (flower_clip, ("front", "back")),
	"bow": (bow, ("front", "back")),
	"headband": (headband, ("front", "back")),
	"flower_crown": (flower_crown, ("front", "back")),
	"beret": (beret, ("front", "back")),
	"sprig": (sprig, ("front", "back")),
	"hair_pins": (hair_pins, ("front", "back")),
	"neckerchief": (neckerchief, ("front", "back")),
	"beads": (beads, ("front", "back")),
}


def build_accessories(view):
	for name, (build, views) in ACCESSORIES.items():
		if view in views:
			svg = canvas()
			build(svg, view)
			save(svg, view, name)
