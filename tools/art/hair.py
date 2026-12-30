import math

import locks
from svg import capsule_d, ellipse_d, smooth_d
from characters import canvas, head_d, HEAD, LINE, SHADOW, TINT_INK

BASE = "#D8D2D0"
SHADE = "#B3A7A6"
SHINE = "#FFFFFF"
GRADIENT = "hair"
GRADIENT_STOPS = (("0", "#EBE6E4"), ("0.4", BASE), ("1", "#C3B9B8"))
HAIR_SCALE = 0.625
FACE_SHRINK = 0.975
HEAD_CENTRE_Y = -277
BODY_REGION = "M-104 -200 H104 V0 H-104 Z"
CAP_EDGE = "M-192 -286 Q-150 -346 2 -350 Q154 -346 192 -286"
CAP_REGION = f"{CAP_EDGE} L192 40 L-192 40 Z"


def fill(svg):
	if GRADIENT not in "".join(svg.defs):
		marks = "".join(f'<stop offset="{offset}" stop-color="{color}"/>' for offset, color in GRADIENT_STOPS)
		svg.defs.append(f'<linearGradient id="{GRADIENT}" gradientUnits="userSpaceOnUse" x1="0" y1="-460" x2="0" y2="-60">{marks}</linearGradient>')
	return f"url(#{GRADIENT})"


def face_region():
	points = [(x * FACE_SHRINK, HEAD_CENTRE_Y + (y - HEAD_CENTRE_Y) * FACE_SHRINK) for x, y in HEAD]
	return f"{smooth_d(points)} {BODY_REGION}"


def gather(svg, d, shades=()):
	if svg.anchor is None:
		svg.anchor = len(svg.items)
	svg.parts.append((d, shades))


def hull(svg, d):
	if svg.hull is not None:
		gather(svg.hull, d)


def merged(svg, points, tension=0.9):
	d = smooth_d(points, True, tension)
	gather(svg, d)
	hull(svg, d)


def flush(svg, region=None):
	if not svg.parts:
		return
	start = len(svg.items)
	if region:
		svg.clip(region)
	for d, _ in svg.parts:
		svg.path(d, "none", TINT_INK, LINE * 2)
	if region:
		svg.end()
	for d, _ in svg.parts:
		svg.path(d, fill(svg))
	for d, shades in svg.parts:
		for shade in shades:
			svg.clip(d)
			svg.path(shade, SHADE)
			svg.end()
	block = svg.items[start:]
	del svg.items[start:]
	svg.items[svg.anchor:svg.anchor] = block


def shape(svg, d, shades=()):
	if svg.collects:
		gather(svg, d, shades)
		return
	svg.shaded(d, fill(svg), TINT_INK, LINE, [(shade, SHADE) for shade in shades])


def blob(svg, points, tension=1.0, shades=()):
	shape(svg, smooth_d(points, True, tension), shades)


def cluster(svg, shapes):
	if svg.collects:
		for d in shapes:
			gather(svg, d)
		return
	svg.union(shapes, fill(svg), TINT_INK, LINE)


def face_cluster(svg, shapes):
	for d in shapes:
		gather(svg, d)
		hull(svg, d)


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
	gather(svg, d, (side_shade(),))
	hull(svg, d)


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
		points = [(84, -376), (136, -386), (168, -320), (166, -226), (148, -156), (156, -124), (120, -142), (114, -212), (122, -286), (92, -318)]
	else:
		points = [(104, -262), (146, -262), (170, -218), (162, -160), (174, -108), (140, -116), (112, -146), (104, -204)]
	return smooth_d([(x * sign, y) for x, y in points], True, 0.95)


def tail(svg, sign, high):
	shape(svg, tail_shape(sign, high))
	if high:
		strand(svg, [(114 * sign, -360), (148 * sign, -300), (138 * sign, -190)])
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


def bun(svg, x, y, r):
	shape(svg, ellipse_d(x, y, r, r * 0.92), [ellipse_d(x + r * 0.9, y + r * 0.5, r, r)])
	strand(svg, [(x - r * 0.55, y + r * 0.2), (x - r * 0.2, y - r * 0.45), (x + r * 0.45, y - r * 0.3), (x + r * 0.4, y + r * 0.25), (x, y + r * 0.2)])


def bun_front(behind, front, top):
	bun(behind, -6, -422, 48)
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




CURL_EDGE = [(-132, -228, 25), (-146, -266, 27), (-142, -310, 30), (-122, -354, 34), (-86, -388, 36), (-40, -408, 38), (12, -412, 38), (62, -400, 38), (104, -376, 36), (132, -338, 32), (146, -294, 29), (140, -250, 27), (128, -214, 22)]


def curls_cap(svg):
	fringe = [(-92, -306, 27), (-54, -304, 30), (-12, -312, 30), (32, -302, 31), (74, -308, 29), (108, -292, 25)]
	shapes = circles(CURL_EDGE[2:-2] + fringe) + [ellipse_d(2, -352, 122, 58)]
	face_cluster(svg, shapes)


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
	loc(front, [(4, -414), (-44, -398), (-90, -362), (-114, -310)], 22)
	loc(front, [(16, -414), (64, -396), (102, -358), (122, -308)], 22)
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
	face_cluster(front, circles(COIL_EDGE) + [d])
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
	"short": locks.STYLES["short"],
	"bob": locks.STYLES["bob"],
	"tails": (tails_front, tails_back),
	"long_wavy": locks.STYLES["long_wavy"],
	"long": (long_front, long_back),
	"ponytail": locks.STYLES["ponytail"],
	"bun": (bun_front, bun_back),
	"space_buns": (buns_front, buns_back),
	"braids": locks.STYLES["braids"],
	"plait": (plait_front, plait_back),
	"afro": locks.STYLES["afro"],
	"curls": (curls_front, curls_back),
	"puffs": (puffs_front, puffs_back),
	"locs": (locs_front, locs_back),
	"coils": (coils_front, coils_back),
	"pixie": (pixie_front, pixie_back),
}

CAPPED = ("curls",) + tuple(locks.STYLES)


def cut_line(svg):
	if not svg.silhouette:
		return
	svg.clips += 1
	name = f"c{svg.clips}"
	paths = "".join(f'<path d="{d}"/>' for d in svg.silhouette)
	svg.defs.append(f'<clipPath id="{name}">{paths}</clipPath>')
	svg.add(f'<g clip-path="url(#{name})">')
	svg.path(CAP_EDGE, "none", TINT_INK, LINE * 1.8)
	svg.end()


def build_layers(view, style, capped=False):
	build = STYLES[style][0 if view == "front" else 1]
	layers = {name: canvas(HAIR_SCALE) for name in ("behind", "front", "top")}
	for layer in layers.values():
		layer.parts, layer.anchor, layer.hull, layer.collects, layer.silhouette = [], None, None, False, []
	behind, front = layers["behind"], layers["front"]
	if view == "front" and style not in locks.STYLES:
		behind.collects = True
		front.hull = behind
	if capped:
		behind.clip(CAP_REGION)
		front.clip(CAP_REGION)
	opened = {name: len(layer.items) for name, layer in layers.items()}
	build(behind, front, layers["top"])
	flush(front, face_region())
	flush(behind)
	if capped:
		for layer in (behind, front):
			cut_line(layer)
	for name in ("behind", "front"):
		if capped and len(layers[name].items) > opened[name]:
			layers[name].end()
		elif capped:
			layers[name].items.clear()
	return layers


def hair(view, style):
	for name, layer in build_layers(view, style).items():
		if layer.items:
			layer.save(f"characters/{view}/hair/{style}_{name}.svg")
	if style not in CAPPED:
		return
	layers = build_layers(view, style, True)
	for name in ("behind", "front"):
		if layers[name].items:
			layers[name].save(f"characters/{view}/hair/{style}_{name}_capped.svg")


def build_hair(view):
	for style in STYLES:
		hair(view, style)
