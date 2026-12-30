import math

from svg import capsule_d, ellipse_d, smooth_d
from characters import canvas, head_d, LINE, SHADOW, TINT_INK

BASE = "#D8D2D0"
SHADE = "#B3A7A6"
SHINE = "#FFFFFF"
GRADIENT = "hair"
GRADIENT_STOPS = (("0", "#EBE6E4"), ("0.4", BASE), ("1", "#C3B9B8"))
CAP_REGION = "M-192 -270 L-192 -286 Q-150 -346 2 -350 Q154 -346 192 -286 L192 40 L-192 40 Z"


def fill(svg):
	if GRADIENT not in "".join(svg.defs):
		marks = "".join(f'<stop offset="{offset}" stop-color="{color}"/>' for offset, color in GRADIENT_STOPS)
		svg.defs.append(f'<linearGradient id="{GRADIENT}" gradientUnits="userSpaceOnUse" x1="0" y1="-460" x2="0" y2="-60">{marks}</linearGradient>')
	return f"url(#{GRADIENT})"


def merged(svg, points, tension=0.9, seam=-262):
	d = smooth_d(points, True, tension)
	svg.path(d, fill(svg))
	svg.clip(f"M-192 {seam} H192 V40 H-192 Z")
	svg.path(d, "none", TINT_INK, LINE)
	svg.end()


def shape(svg, d, shades=()):
	svg.shaded(d, fill(svg), TINT_INK, LINE, [(shade, SHADE) for shade in shades])


def blob(svg, points, tension=1.0, shades=()):
	shape(svg, smooth_d(points, True, tension), shades)


def cluster(svg, shapes):
	svg.union(shapes, fill(svg), TINT_INK, LINE)


def circles(points):
	return [ellipse_d(x, y, r, r) for x, y, r in points]


def strand(svg, points, width=5.5):
	svg.curve(points, SHADE, width)


def line(svg, points, width=LINE):
	svg.curve(points, TINT_INK, width)


def shine(svg, dx=0, dy=0):
	svg.curve([(-96 + dx, -348 + dy), (-70 + dx, -380 + dy), (-32 + dx, -396 + dy)], SHINE, 13, 0.95)
	svg.curve([(-6 + dx, -400 + dy), (3 + dx, -401 + dy)], SHINE, 11, 0.95)


def crown(end=-236):
	return f"M-138 {end} C-154 -350 -96 -424 2 -424 C100 -424 156 -350 140 {end}"


def cap(fringe, end=-236):
	return f"{crown(end)} {fringe} Z"


def side_shade():
	return smooth_d([(82, -430), (180, -360), (180, -120), (112, -200), (112, -310)])


def fringe_shadow(svg, d):
	svg.clip(head_d("front"))
	svg.group("translate(0 11)")
	svg.path(d, SHADOW, opacity=0.2)
	svg.end()
	svg.end()


def bangs(svg, d):
	fringe_shadow(svg, d)
	shape(svg, d, [side_shade()])


def lock(svg, sign, length, width=1.0, flick=0.0):
	x = 122 * sign
	merged(svg, [
		(x - 18 * sign * width, -306), (x + 10 * sign, -310), (x + 17 * sign * width, -254),
		(x + 9 * sign * width, -236 + length * 0.55), (x + (flick - 2) * sign, -236 + length),
		(x - 13 * sign * width, -236 + length * 0.55), (x - 14 * sign * width, -256),
	], 0.9)


BLUNT = "Q126 -222 112 -228 Q114 -250 106 -268 Q70 -258 44 -270 Q36 -262 26 -270 Q-10 -258 -44 -270 Q-52 -262 -60 -270 Q-86 -262 -102 -272 Q-112 -250 -110 -224 Q-126 -224 -138 -236"
SWEPT = "Q128 -224 114 -232 Q114 -268 94 -290 Q62 -260 20 -264 Q38 -276 46 -294 Q4 -260 -56 -260 Q-36 -272 -28 -288 Q-62 -270 -96 -266 Q-108 -250 -106 -224 Q-126 -224 -138 -236"
CURTAIN = "Q126 -224 110 -232 Q110 -266 82 -288 Q36 -300 14 -352 Q-4 -300 -52 -288 Q-92 -270 -100 -230 Q-122 -226 -138 -236"
CHOPPY = "Q128 -228 116 -236 Q112 -262 100 -276 Q90 -262 74 -258 Q70 -272 62 -282 Q46 -262 24 -256 Q24 -272 18 -284 Q0 -264 -26 -258 Q-24 -274 -28 -284 Q-48 -264 -70 -262 Q-72 -276 -78 -282 Q-92 -262 -104 -256 Q-108 -240 -116 -232 Q-130 -230 -138 -236"
ROUNDED = "Q128 -228 116 -240 Q112 -272 92 -280 Q70 -250 46 -276 Q24 -248 -2 -276 Q-26 -250 -52 -276 Q-74 -250 -96 -274 Q-108 -262 -108 -232 Q-126 -230 -138 -236"
OPEN = "Q130 -232 122 -240 Q122 -300 84 -330 Q50 -350 14 -346 Q-4 -330 -14 -348 Q-72 -346 -104 -306 Q-118 -284 -118 -240 Q-130 -232 -138 -236"
SHORT_SWEPT = "Q132 -262 120 -258 Q116 -290 94 -308 Q60 -280 16 -282 Q36 -294 42 -312 Q-4 -278 -54 -280 Q-36 -292 -30 -306 Q-68 -286 -98 -286 Q-104 -272 -112 -262 Q-126 -262 -138 -262"
PIXIE = "Q130 -256 118 -250 Q112 -280 92 -298 Q84 -272 56 -262 Q58 -280 56 -294 Q30 -270 -6 -264 Q-2 -280 -4 -292 Q-30 -272 -64 -268 Q-60 -284 -62 -296 Q-82 -276 -102 -272 Q-104 -258 -110 -248 Q-126 -252 -138 -262"
HAIRLINE = "Q132 -264 120 -262 Q118 -306 92 -322 Q50 -336 8 -328 Q-44 -336 -88 -318 Q-112 -302 -116 -262 Q-126 -262 -138 -262"


def nape(points, end=-236):
	path = smooth_d([(140, end)] + points + [(-138, end)], False)
	return f"{crown(end)} L{path[1:]} Z"


NAPE_ROUND = [(134, -196), (96, -166), (40, -160), (-40, -160), (-96, -166), (-132, -196)]
NAPE_SHORT = [(128, -214), (96, -200), (72, -182), (44, -196), (8, -178), (-24, -196), (-56, -180), (-80, -200), (-122, -212)]
NAPE_HIGH = [(128, -226), (104, -206), (60, -190), (0, -184), (-60, -190), (-102, -206), (-126, -226)]


def back_cap(svg, points, end=-236):
	shape(svg, nape(points, end), [side_shade()])


def whorl(svg):
	strand(svg, [(0, -418), (20, -394), (48, -384)])
	strand(svg, [(-2, -416), (-24, -396), (-30, -372)])


def ties(svg, x, y):
	svg.ellipse(x, y, 15, 13, "#FFFFFF", TINT_INK, LINE)


def short_front(behind, front, top):
	blob(behind, [(0, -426), (112, -396), (150, -302), (144, -222), (110, -200), (0, -230), (-108, -200), (-144, -224), (-150, -304), (-110, -398)])
	bangs(front, cap(SHORT_SWEPT, -262))
	shape(top, "M-8 -418 C-12 -456 30 -470 52 -446 C30 -448 20 -436 24 -420 Z")
	shine(front)
	strand(front, [(30, -396), (58, -362), (92, -340)])


def short_back(behind, front, top):
	back_cap(front, NAPE_SHORT, -250)
	shape(top, "M8 -418 C12 -456 -30 -470 -52 -446 C-30 -448 -20 -436 -24 -420 Z")
	whorl(front)
	shine(front)


def bob_front(behind, front, top):
	blob(behind, [(0, -428), (116, -396), (156, -302), (164, -220), (156, -170), (124, -150), (96, -166), (60, -184), (-60, -184), (-96, -166), (-124, -150), (-156, -170), (-164, -220), (-156, -302), (-116, -396)], 0.95)
	for sign in (-1, 1):
		strand(behind, [(150 * sign, -228), (148 * sign, -188), (128 * sign, -164)])
	bangs(front, cap(BLUNT))
	for sign in (-1, 1):
		merged(front, [(104 * sign, -312), (134 * sign, -306), (148 * sign, -244), (142 * sign, -196), (112 * sign, -168), (120 * sign, -200), (112 * sign, -250)], 0.9)
	shine(front)
	strand(front, [(34, -398), (66, -366), (90, -316)])
	strand(front, [(-20, -340), (-30, -308), (-44, -286)], 4.5)


def bob_back(behind, front, top):
	blob(front, [(0, -428), (116, -396), (158, -300), (166, -208), (148, -162), (104, -158), (52, -148), (0, -156), (-52, -148), (-104, -158), (-148, -162), (-166, -208), (-158, -300), (-116, -396)], 0.95, [side_shade()])
	whorl(front)
	shine(front)
	strand(front, [(-104, -268), (-108, -214), (-126, -176)])
	strand(front, [(104, -268), (108, -214), (126, -176)])
	strand(front, [(-30, -230), (-34, -194), (-48, -170)])
	strand(front, [(46, -236), (50, -196), (64, -170)])


WAVY = [
	(0, -428), (114, -398), (152, -308), (154, -240), (176, -196), (158, -156), (178, -116), (156, -78), (170, -52), (126, -46), (96, -74),
	(60, -54), (20, -76), (-20, -56), (-60, -76), (-96, -54), (-128, -46), (-170, -54), (-156, -80), (-178, -116), (-158, -156), (-176, -196), (-154, -240), (-152, -308), (-114, -398),
]


def long_wavy_front(behind, front, top):
	blob(behind, WAVY, 1.0)
	for sign in (-1, 1):
		strand(behind, [(140 * sign, -224), (150 * sign, -180), (136 * sign, -140), (148 * sign, -96)])
	bangs(front, cap(CURTAIN))
	for sign in (-1, 1):
		x = 122 * sign
		merged(front, [(x - 16 * sign, -296), (x + 16 * sign, -290), (x + 26 * sign, -232), (x + 10 * sign, -196), (x + 28 * sign, -158), (x + 6 * sign, -136), (x - 6 * sign, -168), (x - 16 * sign, -196), (x - 4 * sign, -232), (x - 18 * sign, -262)])
	shine(front)


def long_wavy_back(behind, front, top):
	back_cap(front, NAPE_HIGH)
	blob(front, [(0, -424), (110, -392), (146, -306), (150, -236), (170, -203), (152, -172), (174, -142), (150, -116), (160, -100), (110, -96), (70, -112), (30, -95), (-10, -112), (-50, -95), (-92, -112), (-130, -95), (-164, -101), (-150, -122), (-172, -147), (-152, -176), (-170, -204), (-148, -238), (-146, -308), (-108, -394)], 1.0, [side_shade()])
	whorl(front)
	shine(front)
	for x in (-82, -18, 52, 108):
		strand(front, [(x, -270), (x + 20, -223), (x - 6, -179), (x + 14, -130)])


def long_front(behind, front, top):
	blob(behind, [(0, -428), (112, -398), (150, -310), (156, -200), (168, -96), (142, -70), (110, -92), (70, -76), (0, -100), (-70, -76), (-110, -92), (-142, -70), (-168, -96), (-156, -200), (-150, -310), (-112, -398)], 0.9)
	bangs(front, cap(SWEPT))
	for sign in (-1, 1):
		lock(front, sign, 110, 0.9, 4)
	shine(front)
	strand(front, [(30, -400), (60, -362), (88, -310)])


def long_back(behind, front, top):
	blob(front, [(0, -428), (112, -398), (150, -310), (156, -212), (164, -130), (134, -110), (96, -122), (52, -104), (10, -121), (-36, -104), (-80, -122), (-132, -110), (-164, -130), (-156, -212), (-150, -310), (-112, -398)], 0.8, [side_shade()])
	whorl(front)
	shine(front)
	for x in (-96, -40, 36, 96):
		strand(front, [(x * 0.8, -260), (x, -189), (x * 1.04, -136)])


def tail_shape(sign, high):
	if high:
		points = [(84, -376), (150, -384), (188, -318), (184, -224), (160, -150), (170, -120), (128, -142), (120, -212), (126, -286), (92, -318)]
	else:
		points = [(104, -262), (150, -262), (182, -218), (172, -160), (188, -108), (146, -116), (112, -146), (104, -204)]
	return smooth_d([(x * sign, y) for x, y in points], True, 0.95)


def tail(svg, sign, high):
	shape(svg, tail_shape(sign, high))
	if high:
		strand(svg, [(120 * sign, -360), (162 * sign, -300), (150 * sign, -190)])
	else:
		strand(svg, [(132 * sign, -244), (156 * sign, -196), (150 * sign, -136)])


def tails_front(behind, front, top):
	for sign in (-1, 1):
		tail(behind, sign, False)
	blob(behind, [(0, -426), (112, -396), (146, -300), (132, -214), (0, -200), (-132, -214), (-146, -300), (-112, -396)])
	bangs(front, cap(ROUNDED))
	for sign in (-1, 1):
		lock(front, sign, 56, 0.8, -4)
		ties(front, 134 * sign, -250)
	shine(front)


def tails_back(behind, front, top):
	back_cap(front, NAPE_HIGH)
	strand(front, [(2, -420), (-6, -320), (2, -196)])
	for sign in (-1, 1):
		tail(front, sign, False)
		ties(front, 122 * sign, -258)
	shine(front)


def ponytail_front(behind, front, top):
	tail(behind, -1, True)
	blob(behind, [(0, -426), (112, -396), (146, -302), (134, -222), (0, -214), (-134, -222), (-146, -302), (-112, -396)])
	bangs(front, cap(CHOPPY))
	lock(front, -1, 40, 0.6, -6)
	lock(front, 1, 62, 0.7, -8)
	ties(front, -112, -374)
	shine(front)


def ponytail_back(behind, front, top):
	back_cap(front, NAPE_HIGH)
	tail(front, 1, True)
	ties(front, 100, -368)
	strand(front, [(-110, -250), (-60, -330), (60, -376)])
	strand(front, [(-20, -196), (20, -300), (70, -368)])
	shine(front)


def bun(svg, x, y, r):
	shape(svg, ellipse_d(x, y, r, r * 0.92), [ellipse_d(x + r * 0.9, y + r * 0.5, r, r)])
	strand(svg, [(x - r * 0.55, y + r * 0.2), (x - r * 0.2, y - r * 0.45), (x + r * 0.45, y - r * 0.3), (x + r * 0.4, y + r * 0.25), (x, y + r * 0.2)])


def bun_front(behind, front, top):
	bun(behind, -6, -428, 50)
	blob(behind, [(0, -424), (110, -392), (142, -300), (128, -224), (0, -210), (-128, -224), (-142, -300), (-110, -392)])
	bangs(front, cap(CURTAIN, -262))
	for sign in (-1, 1):
		merged(front, [(124 * sign, -282), (136 * sign, -262), (126 * sign, -216), (134 * sign, -184), (116 * sign, -204), (116 * sign, -254)], 0.9)
	shine(front)
	line(front, [(-44, -418), (-6, -408), (32, -418)])


def bun_back(behind, front, top):
	back_cap(front, NAPE_HIGH, -250)
	bun(top, 4, -404, 54)
	strand(front, [(-100, -270), (-50, -350), (-20, -370)])
	strand(front, [(100, -270), (60, -350), (30, -370)])
	strand(front, [(0, -196), (4, -300), (0, -350)])


def buns_front(behind, front, top):
	blob(behind, [(0, -426), (112, -396), (146, -300), (130, -216), (0, -206), (-130, -216), (-146, -300), (-112, -396)])
	for sign in (-1, 1):
		bun(top, 108 * sign, -404, 44)
	bangs(front, cap(ROUNDED, -262))
	for sign in (-1, 1):
		lock(front, sign, 50, 0.6, -2)
	shine(front)


def buns_back(behind, front, top):
	back_cap(front, NAPE_HIGH, -250)
	strand(front, [(0, -422), (-4, -310), (0, -198)])
	for sign in (-1, 1):
		bun(top, 108 * sign, -404, 44)
	shine(front)


def braid(svg, points, ribbon=True):
	count = len(points)
	beads = []
	for index, (x, y, r) in enumerate(points):
		beads.append(ellipse_d(x + (5 if index % 2 else -5), y, r, r * 0.82))
	x, y, r = points[-1]
	tip = smooth_d([(x - r * 0.8, y + r * 0.5), (x + r * 0.8, y + r * 0.5), (x + r * 0.6, y + r * 2.1), (x, y + r * 1.6), (x - r * 0.6, y + r * 2.1)])
	shape(svg, tip)
	for index in range(count - 1, -1, -1):
		shape(svg, beads[index])
		bx, by, br = points[index]
		lean = 1 if index % 2 else -1
		strand(svg, [(bx - br * 0.6 * lean, by - br * 0.4), (bx, by + br * 0.1), (bx + br * 0.5 * lean, by + br * 0.4)], 4.5)
	if ribbon:
		ties(svg, x, y + r * 0.85)


def side_braid(sign):
	return [(124 * sign, -232, 25), (130 * sign, -198, 25), (132 * sign, -164, 23), (130 * sign, -132, 20)]


def braids_front(behind, front, top):
	blob(behind, [(0, -426), (112, -396), (146, -300), (132, -210), (0, -196), (-132, -210), (-146, -300), (-112, -396)])
	bangs(front, cap(CURTAIN))
	for sign in (-1, 1):
		braid(front, side_braid(sign))
	shine(front)


def braids_back(behind, front, top):
	back_cap(front, NAPE_HIGH)
	strand(front, [(0, -422), (-4, -310), (0, -190)])
	for sign in (-1, 1):
		braid(front, [(92 * sign, -212, 27), (108 * sign, -178, 27), (116 * sign, -143, 25), (118 * sign, -110, 21)])
	shine(front)


def plait_front(behind, front, top):
	blob(behind, [(0, -426), (114, -396), (150, -300), (138, -208), (0, -190), (-138, -208), (-150, -300), (-114, -396)])
	bangs(front, cap(SWEPT))
	lock(front, 1, 70, 0.7, -8)
	braid(front, [(-118, -238, 32), (-126, -196, 33), (-122, -154, 31), (-112, -116, 27), (-104, -86, 21)])
	shine(front)


def plait_back(behind, front, top):
	back_cap(front, NAPE_HIGH)
	braid(front, [(6, -228, 40), (-4, -182, 40), (4, -138, 36), (-2, -98, 30), (2, -66, 23)])
	strand(front, [(-110, -260), (-60, -250), (-14, -236)])
	strand(front, [(110, -260), (60, -250), (20, -236)])
	shine(front)


def ring(radius_x, radius_y, centre_y, count, r, start=150, sweep=240):
	points = []
	for index in range(count):
		angle = math.radians(start + sweep * index / (count - 1))
		points.append((radius_x * math.cos(angle), centre_y + radius_y * math.sin(angle), r))
	return points


def curl_marks(svg, points):
	for x, y in points:
		svg.curve([(x - 10, y + 2), (x - 6, y - 8), (x + 5, y - 9), (x + 10, y), (x + 3, y + 5)], SHADE, 5.5)


AFRO_MARKS = [(-128, -360), (-70, -410), (2, -424), (76, -406), (132, -356), (-150, -288), (150, -290), (-96, -352), (94, -354), (-32, -382), (40, -376)]


def afro_behind():
	return circles(ring(130, 122, -308, 13, 44, 148, 244)) + [ellipse_d(0, -310, 148, 122)]


def afro_cap(svg):
	shapes = circles(ring(108, 104, -312, 9, 30, 180, 180)) + [cap("Q132 -268 118 -274 Q108 -300 82 -302 Q60 -330 34 -312 Q8 -334 -18 -312 Q-46 -332 -70 -306 Q-96 -310 -112 -280 Q-126 -268 -138 -252", -252)]
	cluster(svg, shapes)


def afro_front(behind, front, top):
	cluster(behind, afro_behind())
	fringe_shadow(front, cap("Q108 -300 34 -312 Q-18 -312 -70 -306 Q-112 -280 -138 -252", -252))
	afro_cap(front)
	curl_marks(front, AFRO_MARKS)
	front.curve([(-108, -372), (-84, -402), (-50, -418)], SHINE, 12, 0.9)


def afro_back(behind, front, top):
	cluster(front, afro_behind() + [ellipse_d(0, -250, 120, 76)])
	curl_marks(front, AFRO_MARKS + [(-60, -292), (10, -310), (76, -288), (-112, -244), (-40, -224), (38, -232), (108, -244)])
	front.curve([(-108, -372), (-84, -402), (-50, -418)], SHINE, 12, 0.9)


CURL_EDGE = [(-132, -228, 25), (-146, -266, 27), (-142, -310, 30), (-122, -354, 34), (-86, -388, 36), (-40, -408, 38), (12, -412, 38), (62, -400, 38), (104, -376, 36), (132, -338, 32), (146, -294, 29), (140, -250, 27), (128, -214, 22)]


def curls_cap(svg):
	fringe = [(-92, -306, 27), (-54, -304, 30), (-12, -312, 30), (32, -302, 31), (74, -308, 29), (108, -292, 25)]
	shapes = circles(CURL_EDGE[2:-2] + fringe) + [ellipse_d(2, -352, 122, 58)]
	cluster(svg, shapes)


def curls_front(behind, front, top):
	cluster(behind, circles(CURL_EDGE) + [ellipse_d(2, -312, 134, 96)])
	fringe_shadow(front, cap("Q108 -292 74 -280 Q32 -268 -12 -282 Q-54 -272 -92 -280 Q-126 -262 -138 -252", -252))
	curls_cap(front)
	curl_marks(front, [(-104, -350), (-58, -372), (-4, -384), (50, -372), (98, -346), (-78, -312), (-30, -320), (18, -312), (66, -322), (100, -298)])
	front.curve([(-96, -376), (-72, -396), (-44, -406)], SHINE, 11, 0.9)


def curls_back(behind, front, top):
	nape_curls = [(-96, -196, 30), (-48, -184, 32), (4, -180, 32), (56, -186, 32), (102, -200, 28)]
	cluster(front, circles(CURL_EDGE + nape_curls) + [ellipse_d(2, -292, 132, 108)])
	curl_marks(front, [(-104, -340), (-48, -368), (16, -376), (74, -356), (-76, -286), (-14, -300), (52, -292), (110, -282), (-96, -232), (-34, -236), (30, -228), (84, -238)])
	front.curve([(-96, -376), (-72, -396), (-44, -406)], SHINE, 11, 0.9)


def puffs_front(behind, front, top):
	blob(behind, [(0, -424), (110, -392), (140, -300), (124, -230), (0, -220), (-124, -230), (-140, -300), (-110, -392)])
	for sign in (-1, 1):
		x = 122 * sign
		cluster(top, circles([(x + dx, -402 + dy, r) for dx, dy, r in ((0, 0, 44), (-30, -16, 24), (0, -34, 24), (30, -16, 24), (36, 18, 24), (-34, 20, 22))]))
		curl_marks(top, [(x - 18, -412), (x + 16, -398), (x, -430)])
		ties(front, 98 * sign, -368)
	bangs(front, cap(HAIRLINE, -262))
	for sign in (-1, 1):
		ties(front, 100 * sign, -376)
	line(front, [(0, -422), (4, -376), (8, -330)])
	strand(front, [(-20, -400), (-52, -372), (-92, -366)])
	strand(front, [(24, -400), (56, -372), (94, -366)])
	shine(front, 0, 8)


def puffs_back(behind, front, top):
	back_cap(front, NAPE_HIGH, -250)
	line(front, [(0, -422), (-2, -310), (0, -190)])
	for sign in (-1, 1):
		x = 122 * sign
		cluster(top, circles([(x + dx, -402 + dy, r) for dx, dy, r in ((0, 0, 44), (-30, -16, 24), (0, -34, 24), (30, -16, 24), (36, 18, 24), (-34, 20, 22))]))
		curl_marks(top, [(x - 18, -412), (x + 16, -398), (x, -430)])


def loc(svg, points, width=23):
	svg.curve(points, TINT_INK, width + LINE * 2)
	svg.curve(points, BASE, width)
	for index in range(1, len(points)):
		for t in (0.3, 0.8):
			x = points[index - 1][0] + (points[index][0] - points[index - 1][0]) * t
			y = points[index - 1][1] + (points[index][1] - points[index - 1][1]) * t
			svg.curve([(x - width * 0.3, y - 3), (x, y + 2), (x + width * 0.3, y - 3)], SHADE, 4.5)


def locs_front(behind, front, top):
	for sign in (-1, 1):
		loc(behind, [(96 * sign, -300), (140 * sign, -230), (150 * sign, -150)])
		loc(behind, [(80 * sign, -290), (112 * sign, -200), (116 * sign, -130)])
		loc(behind, [(60 * sign, -290), (80 * sign, -200), (78 * sign, -140)])
	blob(behind, [(0, -426), (112, -396), (146, -300), (126, -230), (0, -220), (-126, -230), (-146, -300), (-112, -396)])
	bangs(front, cap(HAIRLINE, -262))
	for sign in (-1, 1):
		loc(front, [(52 * sign, -402), (116 * sign, -350), (140 * sign, -262), (144 * sign, -186)])
		loc(front, [(20 * sign, -408), (84 * sign, -378), (118 * sign, -310), (122 * sign, -234), (114 * sign, -176)])
	loc(front, [(6, -412), (-30, -376), (-66, -336), (-84, -292)], 22)
	loc(front, [(16, -410), (50, -382), (82, -336), (98, -296)], 22)
	shine(front, 0, 4)


def locs_back(behind, front, top):
	back_cap(front, NAPE_HIGH, -250)
	for x in (-128, 128, -92, 92, -54, 54, -18, 18):
		loc(front, [(x * 0.25, -404), (x * 0.82, -336), (x, -246), (x * 1.04, -150 if abs(x) > 60 else -130)], 25)
	shine(front)


COIL_EDGE = [(-128, -262, 14), (-132, -290, 16), (-126, -322, 17), (-110, -354, 19), (-86, -380, 20), (-56, -398, 21), (-22, -408, 21), (16, -410, 21), (52, -402, 21), (86, -384, 20), (112, -356, 19), (128, -322, 17), (134, -290, 16), (130, -264, 14)]


def coils_front(behind, front, top):
	blob(behind, [(0, -420), (110, -388), (138, -300), (124, -240), (0, -230), (-124, -240), (-138, -300), (-110, -388)])
	d = cap(HAIRLINE, -262)
	fringe_shadow(front, d)
	cluster(front, circles(COIL_EDGE) + [d])
	curl_marks(front, [(-88, -358), (-44, -382), (6, -390), (54, -380), (98, -354), (-106, -320), (-62, -350), (-14, -360), (36, -356), (82, -334), (114, -302)])
	shine(front, 0, 2)


def coils_back(behind, front, top):
	cluster(front, circles(COIL_EDGE) + [nape(NAPE_HIGH, -262)])
	curl_marks(front, [(-88, -358), (-30, -386), (36, -382), (96, -352), (-104, -300), (-56, -338), (4, -346), (62, -332), (108, -292), (-84, -250), (-30, -284), (28, -280), (78, -248), (-30, -222), (32, -220)])


def pixie_front(behind, front, top):
	blob(behind, [(0, -426), (114, -398), (152, -306), (150, -240), (162, -216), (126, -214), (0, -250), (-126, -214), (-162, -216), (-150, -240), (-152, -306), (-114, -398)], 0.8)
	bangs(front, cap(PIXIE, -262))
	merged(front, [(-138, -300), (-108, -296), (-110, -250), (-100, -212), (-128, -232), (-150, -226), (-140, -262)], 0.8)
	shape(top, "M30 -420 C44 -452 80 -450 94 -428 C74 -434 62 -422 60 -408 Z")
	shine(front)
	strand(front, [(36, -396), (70, -370), (100, -330)])


def pixie_back(behind, front, top):
	back_cap(front, [(150, -232), (118, -224), (110, -188), (80, -204), (58, -176), (28, -198), (0, -172), (-30, -198), (-60, -176), (-82, -204), (-112, -190), (-118, -224), (-150, -232)], -262)
	shape(top, "M-30 -420 C-44 -452 -80 -450 -94 -428 C-74 -434 -62 -422 -60 -408 Z")
	whorl(front)
	shine(front)


STYLES = {
	"short": (short_front, short_back),
	"bob": (bob_front, bob_back),
	"tails": (tails_front, tails_back),
	"long_wavy": (long_wavy_front, long_wavy_back),
	"long": (long_front, long_back),
	"ponytail": (ponytail_front, ponytail_back),
	"bun": (bun_front, bun_back),
	"space_buns": (buns_front, buns_back),
	"braids": (braids_front, braids_back),
	"plait": (plait_front, plait_back),
	"afro": (afro_front, afro_back),
	"curls": (curls_front, curls_back),
	"puffs": (puffs_front, puffs_back),
	"locs": (locs_front, locs_back),
	"coils": (coils_front, coils_back),
	"pixie": (pixie_front, pixie_back),
}

CAPPED = ("afro", "curls")


def build_layers(view, style):
	build = STYLES[style][0 if view == "front" else 1]
	layers = {name: canvas() for name in ("behind", "front", "top")}
	build(layers["behind"], layers["front"], layers["top"])
	return layers


def capped_layers(view, style):
	build = STYLES[style][0 if view == "front" else 1]
	layers = {name: canvas() for name in ("behind", "front", "top")}
	for name in ("behind", "front"):
		layers[name].clip(CAP_REGION)
	start = {name: len(layer.items) for name, layer in layers.items()}
	build(layers["behind"], layers["front"], layers["top"])
	for name in ("behind", "front"):
		layer = layers[name]
		if len(layer.items) > start[name]:
			layer.end()
		else:
			layer.items.clear()
	return layers


def hair(view, style):
	for name, layer in build_layers(view, style).items():
		if layer.items:
			layer.save(f"characters/{view}/hair/{style}_{name}.svg")
	if style not in CAPPED:
		return
	layers = capped_layers(view, style)
	for name in ("behind", "front"):
		if layers[name].items:
			layers[name].save(f"characters/{view}/hair/{style}_{name}_capped.svg")


def build_hair(view):
	for style in STYLES:
		hair(view, style)
