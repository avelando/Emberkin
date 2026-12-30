import re
import math

from svg import smooth_d
from characters import head_d, LINE, SHADOW, TINT_INK

BASE = "#D8D2D0"
SHADE = "#B6AAA9"
BACK = "#BCB1B0"
NAPE = "#998C8E"
COIL = "#9C8F91"
GLINT = "#F7F4F3"
EDGE = 4.5


def piece(svg, d, fill=BASE, shades=(), edge=EDGE):
	svg.path(d, fill)
	if shades:
		svg.clip(d)
		for shade_d, color in shades:
			svg.path(shade_d, color)
		svg.end()
	svg.path(d, "none", TINT_INK, edge)
	svg.silhouette.append(d)


def wedge(svg, start, control, end, width, color=TINT_INK):
	dx, dy = end[0] - start[0], end[1] - start[1]
	length = math.hypot(dx, dy) or 1.0
	nx, ny = -dy / length * width / 2, dx / length * width / 2
	svg.path(
		f"M{start[0] + nx:.1f} {start[1] + ny:.1f} Q{control[0] + nx * 0.6:.1f} {control[1] + ny * 0.6:.1f} {end[0]:.1f} {end[1]:.1f} "
		f"Q{control[0] - nx * 0.6:.1f} {control[1] - ny * 0.6:.1f} {start[0] - nx:.1f} {start[1] - ny:.1f} Z",
		color,
	)


def wedges(svg, entries, width=6.0, color=TINT_INK):
	for start, control, end in entries:
		wedge(svg, start, control, end, width, color)


def mirror(entries, sign):
	return [tuple((x * sign, y) for x, y in entry) for entry in entries]


def brow_shadow(svg, d):
	svg.clip(head_d("front"))
	svg.group("translate(1 12)")
	svg.path(d, SHADOW, opacity=0.2)
	svg.end()
	svg.end()


def glint(svg, x=0, y=0):
	svg.path(
		f"M{-116 + x} {-366 + y} C{-108 + x} {-398 + y} {-82 + x} {-420 + y} {-50 + x} {-426 + y} L{-62 + x} {-411 + y} "
		f"L{-44 + x} {-413 + y} C{-74 + x} {-404 + y} {-100 + x} {-388 + y} {-116 + x} {-366 + y} Z",
		GLINT,
	)


def crown_shade():
	return "M70 -450 C150 -416 186 -340 172 -200 L200 -100 L200 -470 Z M96 -428 C134 -392 152 -344 150 -290 C168 -340 156 -404 96 -428 Z"


def below(y, depth=22):
	points = " ".join(f"Q{x + 24} {y + (depth if index % 2 else -depth)} {x + 48} {y}" for index, x in enumerate(range(-204, 180, 48)))
	return f"M-204 {y} {points} L204 40 L-204 40 Z"


BOB_CROWN = "C-182 -360 -132 -438 -32 -446 Q-18 -474 16 -466 Q2 -458 4 -448 C112 -450 180 -378 176 -262"
BOB_FRONT = (
	f"M-112 -168 C-150 -170 -182 -198 -178 -250 {BOB_CROWN} C182 -198 154 -166 112 -164 "
	"Q134 -194 126 -232 Q122 -266 108 -292 "
	"Q106 -262 94 -252 Q76 -248 62 -258 Q64 -282 60 -306 "
	"Q52 -260 40 -251 Q22 -245 8 -254 Q11 -282 6 -308 "
	"Q0 -260 -12 -250 Q-30 -245 -45 -256 Q-41 -284 -44 -310 "
	"Q-56 -262 -69 -252 Q-86 -246 -98 -257 Q-95 -276 -102 -292 "
	"Q-118 -264 -118 -230 Q-126 -194 -112 -168 Z"
)


def bob_front(behind, front, top):
	back = (
		"M-150 -330 C-190 -270 -196 -188 -170 -162 Q-148 -142 -118 -158 Q-98 -138 -62 -158 Q-30 -142 0 -160 "
		"Q30 -142 64 -158 Q100 -138 120 -158 Q150 -142 170 -162 C196 -188 190 -270 150 -330 Z"
	)
	piece(behind, back, BACK, ((below(-204, 10), NAPE),))
	wedges(behind, mirror([((158, -172), (172, -210), (168, -256)), ((122, -160), (138, -182), (142, -214))], -1) + [((158, -172), (172, -210), (168, -256)), ((122, -160), (138, -182), (142, -214))])
	brow_shadow(front, BOB_FRONT)
	piece(front, BOB_FRONT, BASE, (
		(crown_shade(), SHADE),
		("M-118 -232 Q-128 -194 -112 -168 Q-146 -184 -144 -236 Q-138 -270 -112 -288 Z", SHADE),
		("M126 -232 Q134 -194 112 -164 Q152 -180 158 -236 Q154 -276 116 -296 Z", SHADE),
	))
	wedges(front, [
		((60, -305), (52, -344), (28, -380)), ((7, -307), (-4, -350), (-8, -396)),
		((-44, -309), (-62, -346), (-84, -366)), ((-112, -170), (-156, -208), (-152, -286)),
		((114, -167), (156, -204), (154, -284)), ((2, -446), (30, -424), (70, -406)),
	])
	glint(front)


def bob_back(behind, front, top):
	hem = (
		f"M-178 -250 {BOB_CROWN} C184 -188 168 -148 140 -152 Q122 -132 98 -154 Q72 -134 46 -156 Q18 -136 -8 -156 "
		"Q-34 -136 -60 -156 Q-86 -134 -110 -154 Q-130 -134 -146 -154 C-174 -148 -188 -190 -178 -250 Z"
	)
	piece(front, hem, BASE, ((below(-196, 14), NAPE), (crown_shade(), SHADE)))
	upper = "M-178 -270 Q-166 -218 -130 -196 Q-126 -220 -112 -234 Q-92 -200 -54 -190 Q-58 -216 -44 -232 Q-20 -192 24 -188 Q14 -214 26 -234 Q52 -198 92 -194 Q84 -218 94 -238 Q118 -206 148 -202 Q140 -226 150 -246 Q160 -232 176 -232"
	front.path(upper + " L176 -250 Q160 -250 150 -268 Q128 -224 94 -258 Q62 -216 26 -254 Q-8 -214 -44 -252 Q-76 -218 -112 -254 Q-146 -228 -178 -290 Z", SHADE)
	front.path(upper, "none", TINT_INK, 3.5)
	wedges(front, [
		((-112, -234), (-124, -290), (-110, -340)), ((-44, -232), (-54, -300), (-38, -356)), ((26, -234), (36, -306), (22, -362)), ((94, -238), (108, -296), (96, -350)),
		((98, -155), (102, -176), (100, -194)), ((-60, -157), (-64, -178), (-60, -196)),
		((0, -428), (-28, -400), (-72, -386)), ((2, -428), (34, -404), (74, -392)),
	])
	glint(front)


WAVY_CROWN = "C-190 -382 -118 -448 -12 -445 Q2 -458 8 -438 Q18 -458 36 -446 C126 -440 186 -376 170 -286"
WAVY_FRONT = (
	f"M-128 -94 Q-164 -112 -157 -144 Q-150 -164 -169 -186 Q-188 -212 -165 -240 Q-150 -258 -172 -286 {WAVY_CROWN} "
	"Q150 -258 165 -240 Q188 -212 169 -186 Q150 -164 157 -144 Q164 -112 130 -94 "
	"Q142 -126 128 -144 Q112 -166 128 -188 Q146 -212 126 -240 Q112 -258 116 -284 "
	"Q112 -262 96 -248 Q98 -276 84 -292 Q84 -268 68 -258 Q62 -292 40 -310 Q42 -276 18 -256 Q22 -310 8 -376 "
	"Q4 -320 -26 -292 Q-24 -272 -38 -256 Q-42 -290 -52 -300 Q-52 -274 -62 -262 Q-60 -282 -70 -294 Q-78 -262 -102 -250 Q-94 -272 -104 -292 "
	"Q-122 -272 -116 -240 Q-102 -214 -124 -190 Q-142 -166 -122 -142 Q-108 -122 -128 -94 Z"
)
WAVY_HEM = (
	"C-182 -256 -160 -222 -180 -190 Q-194 -162 -170 -138 Q-156 -120 -180 -96 Q-192 -68 -166 -56 Q-148 -48 -134 -62 "
	"Q-118 -32 -88 -50 Q-68 -62 -52 -46 Q-20 -22 6 -50 Q32 -26 60 -48 Q80 -62 96 -46 Q126 -32 138 -62 Q156 -46 174 -58 "
	"Q192 -72 180 -96 Q156 -120 170 -138 Q194 -162 180 -190 Q160 -222 182 -256"
)


def long_wavy_front(behind, front, top):
	back = f"M-150 -310 {WAVY_HEM} Q184 -286 150 -310 Z"
	piece(behind, back, BACK, ((below(-150, 16), NAPE),))
	for sign in (-1, 1):
		wedges(behind, mirror([((136, -64), (160, -110), (146, -160)), ((96, -48), (112, -96), (100, -150)), ((160, -140), (176, -176), (156, -220))], sign))
	brow_shadow(front, WAVY_FRONT)
	piece(front, WAVY_FRONT, BASE, (
		(crown_shade(), SHADE),
		("M-116 -240 Q-102 -214 -124 -190 Q-142 -166 -122 -142 Q-108 -122 -128 -94 Q-142 -128 -148 -154 Q-164 -186 -146 -212 Q-132 -234 -144 -270 Z", SHADE),
		("M126 -240 Q146 -212 128 -188 Q112 -166 128 -144 Q142 -126 130 -94 Q156 -130 148 -156 Q138 -176 156 -198 Q166 -224 140 -274 Z", SHADE),
	))
	for sign in (-1, 1):
		wedges(front, mirror([((128, -98), (146, -140), (134, -168)), ((150, -188), (166, -214), (146, -250))], sign))
	wedges(front, [
		((8, -377), (6, -412), (10, -440)), ((40, -309), (42, -340), (26, -368)), ((-52, -299), (-52, -342), (-28, -376)),
		((84, -292), (80, -330), (58, -360)), ((-70, -294), (-70, -332), (-54, -358)),
	])
	glint(front, -8, 4)


def long_wavy_back(behind, front, top):
	whole = f"M-150 -310 {WAVY_HEM} Q184 -286 170 -310 C182 -388 126 -440 36 -446 Q18 -458 8 -438 Q2 -458 -12 -445 C-118 -448 -188 -384 -150 -310 Z"
	upper = "M-158 -300 Q-176 -224 -146 -176 Q-138 -154 -156 -130 Q-118 -134 -100 -160 Q-88 -130 -104 -108 Q-62 -116 -44 -150 Q-28 -116 -40 -94 Q2 -104 18 -146 Q40 -118 30 -96 Q72 -108 80 -150 Q100 -124 122 -116 Q112 -146 126 -164 Q142 -140 164 -136 Q142 -172 156 -200 Q176 -240 158 -300"
	piece(front, whole, BACK, ((below(-118, 14), NAPE),))
	inner = f"{upper} C168 -386 118 -438 36 -442 Q18 -452 8 -434 Q2 -452 -12 -441 C-110 -444 -176 -382 -158 -300 Z"
	piece(front, inner, BASE, ((crown_shade(), SHADE),))
	wedges(front, [
		((-100, -160), (-84, -222), (-108, -296)), ((-44, -150), (-30, -210), (-48, -286)), ((18, -146), (34, -212), (12, -300)),
		((80, -150), (96, -212), (78, -286)), ((126, -164), (140, -210), (126, -270)),
		((8, -436), (-20, -400), (-70, -384)), ((10, -436), (40, -404), (84, -394)),
	])
	wedges(front, [((-60, -52), (-48, -84), (-64, -116)), ((50, -50), (62, -84), (46, -112)), ((120, -56), (138, -84), (128, -108)), ((-136, -64), (-150, -92), (-134, -118))])
	glint(front)


SHORT_CROWN = "C-182 -372 -126 -440 -38 -444 Q-44 -462 -14 -470 Q-20 -458 -4 -448 Q10 -470 44 -465 Q26 -458 24 -446 C118 -442 172 -376 162 -288"
SHORT_FRONT = (
	f"M-154 -228 Q-148 -250 -160 -268 {SHORT_CROWN} Q168 -262 188 -252 Q166 -238 150 -246 Q150 -226 164 -212 Q128 -214 116 -240 "
	"Q120 -278 106 -306 Q104 -284 80 -272 Q84 -290 74 -306 Q60 -280 20 -270 Q34 -290 30 -312 "
	"Q4 -284 -42 -274 Q-24 -294 -27 -314 Q-54 -288 -92 -278 Q-80 -292 -84 -310 Q-94 -286 -108 -278 "
	"Q-116 -252 -108 -228 Q-128 -216 -154 -228 Z"
)


def short_front(behind, front, top):
	back = (
		"M-140 -320 C-168 -272 -148 -234 -170 -204 Q-144 -208 -128 -196 Q-122 -172 -92 -174 Q-92 -190 -80 -196 "
		"L80 -196 Q92 -190 92 -174 Q122 -172 128 -196 Q144 -208 172 -200 C150 -232 170 -276 140 -320 Z"
	)
	piece(behind, back, BACK, ((below(-214, 8), NAPE),))
	brow_shadow(front, SHORT_FRONT)
	piece(front, SHORT_FRONT, BASE, (
		(crown_shade(), SHADE),
		("M-108 -228 Q-116 -252 -108 -272 Q-132 -282 -138 -256 Q-140 -234 -154 -228 Q-128 -216 -108 -228 Z", SHADE),
		("M30 -312 Q36 -290 20 -270 Q50 -280 66 -294 Q56 -304 30 -312 Z", SHADE),
	))
	wedges(front, [
		((74, -293), (76, -344), (40, -388)), ((30, -299), (24, -352), (-6, -392)), ((-27, -301), (-48, -350), (-84, -376)),
		((-84, -299), (-102, -330), (-132, -340)), ((106, -297), (122, -330), (146, -346)),
		((-14, -450), (10, -422), (58, -406)), ((-150, -240), (-148, -276), (-160, -306)),
	])
	glint(front, -4, 0)


def short_back(behind, front, top):
	hem = (
		f"M-156 -240 Q-154 -262 -160 -268 {SHORT_CROWN} Q170 -244 186 -224 Q160 -224 148 -234 Q146 -212 128 -198 Q124 -214 110 -220 "
		"Q96 -188 66 -184 Q66 -204 54 -210 Q46 -174 16 -160 Q18 -184 4 -196 Q-6 -172 -36 -172 Q-32 -192 -42 -204 "
		"Q-66 -180 -96 -188 Q-86 -206 -96 -220 Q-116 -200 -138 -204 Q-128 -218 -134 -230 Q-148 -222 -164 -230 Q-154 -236 -156 -240 Z"
	)
	piece(front, hem, BASE, ((below(-214, 16), NAPE), (crown_shade(), SHADE)))
	upper = "M-150 -330 Q-134 -268 -100 -250 Q-102 -272 -92 -284 Q-66 -240 -26 -228 Q-34 -254 -22 -268 Q6 -232 46 -228 Q34 -252 42 -270 Q72 -238 108 -244 Q98 -264 102 -282 Q122 -262 148 -266"
	front.path(upper + " L148 -282 Q124 -274 104 -294 Q90 -254 46 -250 Q30 -240 -20 -274 Q-50 -250 -90 -292 Q-118 -276 -150 -330 Z", SHADE)
	front.path(upper, "none", TINT_INK, 3.5)
	wedges(front, [
		((-92, -284), (-100, -330), (-128, -366)), ((-22, -268), (-30, -320), (-60, -366)), ((42, -270), (44, -330), (20, -378)), ((102, -282), (112, -326), (92, -372)),
		((-8, -440), (-40, -410), (-88, -392)), ((-6, -440), (34, -408), (92, -398)),
	])
	glint(front)


def bumps(points, swell=1.16):
	d = f"M{points[0][0]:.1f} {points[0][1]:.1f}"
	for index in range(1, len(points)):
		x, y = points[index]
		radius = math.hypot(x - points[index - 1][0], y - points[index - 1][1]) / 2 * swell
		d += f" A{radius:.1f} {radius:.1f} 0 0 1 {x:.1f} {y:.1f}"
	return d


def ring(cx, cy, rx, ry, start, end, count):
	return [
		(cx + rx * math.cos(math.radians(start + (end - start) * index / (count - 1))), cy + ry * math.sin(math.radians(start + (end - start) * index / (count - 1))))
		for index in range(count)
	]


AFRO_OUTER = ring(0, -318, 170, 138, 142, 398, 18)
AFRO_EDGE = [(122, -232), (116, -268), (96, -296), (66, -308), (32, -300), (0, -312), (-34, -301), (-66, -311), (-96, -294), (-116, -266), (-122, -232)]
AFRO_CLUMPS = [
	(-134, -362, 30), (-84, -412, 30), (-18, -434, 30), (54, -426, 30), (116, -386, 30), (146, -320, 28), (-148, -296, 26),
	(-108, -332, 26), (-48, -374, 28), (20, -388, 28), (84, -354, 28), (132, -256, 22), (-136, -240, 22), (-58, -332, 20), (38, -336, 20),
]


def clumps(svg, entries):
	for x, y, r in entries:
		svg.path(
			f"M{x - r:.0f} {y + r * 0.2:.0f} C{x - r * 0.5:.0f} {y + r * 1.15:.0f} {x + r * 0.8:.0f} {y + r * 1.05:.0f} {x + r:.0f} {y - r * 0.2:.0f} "
			f"C{x + r * 0.6:.0f} {y + r * 0.66:.0f} {x - r * 0.4:.0f} {y + r * 0.76:.0f} {x - r:.0f} {y + r * 0.2:.0f} Z",
			SHADE,
		)


def coil(svg, x, y, turn, color, size=10.0, width=6.0):
	wedge(svg, (x - size, y + size * 0.3 * turn), (x - size * 0.5, y - size * 1.1), (x + size * 0.6, y - size * 0.5), width, color)
	wedge(svg, (x + size * 0.4, y - size * 0.62), (x + size * 1.2, y + size * 0.3), (x, y + size * 0.7), width * 0.8, color)


def coil_field(svg, entries):
	offsets = ((-13, -6), (12, -10), (1, 11))
	for index, (x, y, r) in enumerate(entries):
		for step, (dx, dy) in enumerate(offsets):
			coil(svg, x + dx * r / 28, y + dy * r / 28, 1 if (index + step) % 2 else -1, COIL, 9)


def lit_coils(svg):
	for x, y in ((-112, -388), (-86, -412), (-54, -424), (-120, -352)):
		coil(svg, x, y, 1, GLINT, 9, 5.5)


def afro_front(behind, front, top):
	back = bumps(ring(0, -304, 168, 152, -90, 270, 24)) + " Z"
	piece(behind, back, BACK, ((below(-232, 14), NAPE),))
	cloud = bumps(AFRO_OUTER) + "".join(f" A19 19 0 0 1 {x} {y}" for x, y in AFRO_EDGE) + " A40 40 0 0 1 " + f"{AFRO_OUTER[0][0]:.1f} {AFRO_OUTER[0][1]:.1f} Z"
	brow_shadow(front, cloud)
	piece(front, cloud, BASE, (("M60 -470 C150 -430 196 -340 180 -200 L200 -200 L200 -470 Z", SHADE),))
	clumps(front, AFRO_CLUMPS)
	coil_field(front, AFRO_CLUMPS[:13])
	lit_coils(front)


def afro_back(behind, front, top):
	cloud = bumps(ring(0, -310, 170, 148, -90, 270, 24)) + " Z"
	piece(front, cloud, BASE, ((below(-226, 20), NAPE), ("M60 -470 C150 -430 196 -340 180 -200 L200 -200 L200 -470 Z", SHADE)))
	clumps(front, AFRO_CLUMPS + [(-70, -266, 28), (6, -286, 28), (80, -262, 28), (-112, -214, 24), (-34, -212, 26), (44, -206, 26), (112, -216, 22)])
	coil_field(front, AFRO_CLUMPS[:13] + [(-70, -266, 28), (6, -286, 28), (80, -262, 28), (-112, -214, 24), (-34, -212, 26), (44, -206, 26), (112, -216, 22)])
	lit_coils(front)


def segment(x, y, width, sign):
	return (
		f"M{x - width * sign:.0f} {y - 20:.0f} C{x + width * 0.1 * sign:.0f} {y - 30:.0f} {x + width * 1.05 * sign:.0f} {y - 8:.0f} {x + width * 0.62 * sign:.0f} {y + 12:.0f} "
		f"C{x + width * 0.3 * sign:.0f} {y + 26:.0f} {x - width * 0.2 * sign:.0f} {y + 26:.0f} {x - width * 0.34 * sign:.0f} {y + 22:.0f} "
		f"C{x - width * 0.5 * sign:.0f} {y + 2:.0f} {x - width * 1.1 * sign:.0f} {y - 2:.0f} {x - width * sign:.0f} {y - 20:.0f} Z"
	)


def woven(svg, x0, y0, x1, y1, width, count):
	steps = [(x0 + (x1 - x0) * index / (count - 1), y0 + (y1 - y0) * index / (count - 1), width * (1.0 - 0.24 * index / (count - 1))) for index in range(count)]
	end_x, end_y, end_width = steps[-1]
	tuft_y = end_y + 30
	tuft = (
		f"M{end_x - 10} {tuft_y - 8} C{end_x - end_width} {tuft_y + 12} {end_x - end_width * 0.8} {tuft_y + 34} {end_x - end_width * 0.7} {tuft_y + 44} "
		f"Q{end_x - 8} {tuft_y + 32} {end_x - 4} {tuft_y + 24} Q{end_x} {tuft_y + 44} {end_x + 6} {tuft_y + 52} "
		f"Q{end_x + 8} {tuft_y + 34} {end_x + 12} {tuft_y + 24} Q{end_x + 18} {tuft_y + 36} {end_x + end_width * 0.86} {tuft_y + 38} "
		f"C{end_x + end_width * 0.8} {tuft_y + 16} {end_x + end_width * 0.6} {tuft_y} {end_x + 10} {tuft_y - 8} Z"
	)
	piece(svg, tuft, BASE, edge=4)
	for index in range(count - 1, -1, -1):
		x, y, size = steps[index]
		sign = 1 if index % 2 else -1
		piece(svg, segment(x + 4 * sign, y, size, sign), BASE, ((f"M{x - 60} {y + 8} Q{x} {y + 20} {x + 60} {y - 4} L{x + 60} {y + 50} L{x - 60} {y + 50} Z", SHADE),), 4)
	bow = f"M{end_x - 17} {tuft_y - 14} Q{end_x} {tuft_y - 6} {end_x + 17} {tuft_y - 14} Q{end_x + 20} {tuft_y} {end_x + 15} {tuft_y + 3} Q{end_x} {tuft_y + 9} {end_x - 15} {tuft_y + 3} Q{end_x - 20} {tuft_y} {end_x - 17} {tuft_y - 14} Z"
	piece(svg, bow, "#FFFFFF", edge=4)


BRAID_FRONT = (
	"M-140 -218 Q-164 -248 -166 -292 C-182 -390 -114 -446 -14 -443 Q2 -440 6 -428 Q12 -442 28 -444 C126 -440 180 -380 164 -292 "
	"Q160 -248 142 -218 Q124 -222 116 -238 Q122 -270 108 -294 "
	"Q104 -264 84 -250 Q86 -276 70 -298 Q62 -264 38 -256 Q46 -294 8 -374 "
	"Q-26 -302 -32 -256 Q-40 -280 -54 -296 Q-66 -264 -94 -252 Q-86 -274 -96 -292 "
	"Q-112 -268 -114 -240 Q-122 -224 -140 -218 Z"
)


def braids_front(behind, front, top):
	back = "M-140 -320 C-166 -260 -154 -208 -116 -182 Q-60 -166 0 -176 Q60 -166 116 -182 C154 -208 166 -260 140 -320 Z"
	piece(behind, back, BACK, ((below(-224, 8), NAPE),))
	brow_shadow(front, BRAID_FRONT)
	piece(front, BRAID_FRONT, BASE, ((crown_shade(), SHADE),))
	wedges(front, [
		((8, -375), (2, -404), (7, -428)), ((38, -258), (56, -330), (32, -394)), ((-32, -258), (-48, -330), (-22, -396)),
		((70, -297), (80, -344), (66, -380)), ((-54, -295), (-70, -342), (-56, -382)),
		((-140, -222), (-134, -290), (-100, -360)), ((142, -222), (136, -290), (106, -362)),
	])
	for sign in (-1, 1):
		woven(front, 138 * sign, -224, 150 * sign, -104, 35, 4)
	glint(front, -4, 0)


def braids_back(behind, front, top):
	cap = (
		"M-160 -262 C-184 -388 -112 -446 -14 -443 Q2 -440 6 -428 Q12 -442 28 -444 C126 -440 180 -384 162 -266 "
		"Q150 -200 108 -180 Q56 -164 8 -186 Q-52 -162 -108 -180 Q-150 -200 -160 -262 Z"
	)
	piece(front, cap, BASE, ((below(-214, 12), NAPE), (crown_shade(), SHADE)))
	wedge(front, (6, -428), (-8, -310), (8, -186), 9)
	for sign in (-1, 1):
		wedges(front, mirror([((86, -206), (78, -316), (10, -404)), ((124, -224), (138, -330), (74, -412))], sign))
		woven(front, 98 * sign, -204, 124 * sign, -80, 38, 4)
	glint(front)


TAIL = (
	"M-84 -422 C-124 -480 -184 -456 -182 -384 C-184 -322 -156 -292 -164 -228 Q-168 -184 -183 -142 "
	"Q-162 -146 -154 -160 Q-156 -124 -134 -92 Q-116 -122 -116 -154 Q-102 -138 -84 -136 "
	"C-108 -172 -102 -212 -118 -252 C-134 -296 -146 -336 -128 -378 Q-112 -398 -78 -396 Z"
)


TAIL_SHADE = "M-134 -416 C-172 -400 -168 -350 -152 -310 C-138 -270 -148 -220 -144 -190 L-134 -92 L-80 -130 C-112 -180 -104 -220 -122 -264 C-140 -310 -150 -350 -128 -388 Z"
TAIL_STRANDS = (((-134, -100), (-142, -170), (-130, -240)), ((-180, -146), (-160, -200), (-164, -290)), ((-172, -372), (-160, -446), (-100, -434)), ((-166, -340), (-158, -420), (-116, -418)))


def flipped(d):
	return re.sub(r"(-?\d+) (-?\d+)", lambda point: f"{-int(point[1])} {point[2]}", d)


def tail(svg, sign=1):
	d, shade = (TAIL, TAIL_SHADE) if sign > 0 else (flipped(TAIL), flipped(TAIL_SHADE))
	piece(svg, d, BASE, ((shade, SHADE),))
	wedges(svg, mirror(TAIL_STRANDS, sign))


def tail_bow(svg, x, y):
	bow = f"M{x} {y - 4} Q{x - 24} {y - 30} {x - 30} {y - 8} Q{x - 30} {y + 16} {x} {y + 6} Q{x + 30} {y + 20} {x + 28} {y - 6} Q{x + 24} {y - 28} {x} {y - 4} Z"
	piece(svg, bow, "#FFFFFF", edge=4)
	piece(svg, f"M{x - 9} {y - 9} q9 -5 18 0 q5 9 0 18 q-9 5 -18 0 q-5 -9 0 -18 Z", BASE, edge=4)


PONY_FRONT = (
	"M-124 -238 Q-138 -262 -136 -290 C-148 -388 -100 -444 -8 -444 Q10 -464 42 -452 Q28 -448 30 -440 C124 -434 172 -372 160 -286 "
	"Q156 -230 170 -186 Q138 -194 124 -226 Q120 -260 110 -292 "
	"Q104 -270 92 -262 Q90 -290 70 -314 Q80 -266 56 -248 Q40 -290 10 -320 Q24 -262 -8 -247 Q-30 -300 -60 -322 "
	"Q-62 -280 -94 -258 Q-90 -280 -100 -294 Q-112 -272 -114 -250 Q-108 -244 -124 -238 Z"
)


def ponytail_front(behind, front, top):
	nape = "M-122 -320 C-142 -262 -130 -214 -102 -190 Q-60 -178 0 -186 Q60 -178 112 -188 C146 -214 158 -262 134 -320 Z"
	piece(behind, nape, BACK, ((below(-228, 8), NAPE),))
	tail(behind)
	brow_shadow(front, PONY_FRONT)
	piece(front, PONY_FRONT, BASE, (
		(crown_shade(), SHADE),
		("M124 -226 Q138 -194 170 -186 Q146 -220 146 -262 Q140 -290 116 -298 Z", SHADE),
	))
	wedges(front, [
		((70, -313), (58, -368), (10, -396)), ((10, -319), (-10, -366), (-60, -396)), ((-60, -321), (-82, -354), (-108, -396)),
		((110, -291), (122, -350), (92, -396)), ((158, -200), (140, -250), (142, -300)), ((-122, -246), (-118, -290), (-126, -336)),
	])
	glint(front, 24, -4)
	tail_bow(front, -108, -402)


def ponytail_back(behind, front, top):
	cap = (
		"M-148 -262 C-166 -386 -100 -446 -8 -444 Q10 -464 42 -452 Q28 -448 30 -440 C124 -434 176 -378 160 -262 "
		"Q148 -202 106 -182 Q52 -164 0 -184 Q-54 -162 -102 -182 Q-140 -202 -148 -262 Z"
	)
	piece(front, cap, BASE, ((below(-212, 12), NAPE), ("M-200 -470 L-60 -440 C-130 -400 -160 -320 -150 -190 L-200 -190 Z", SHADE)))
	wedges(front, [
		((-108, -186), (-116, -320), (-30, -408)), ((106, -186), (116, -320), (30, -408)), ((-144, -262), (-120, -382), (-32, -424)), ((146, -262), (122, -382), (32, -424)),
		((-60, -180), (-84, -250), (-70, -300)), ((60, -180), (86, -250), (72, -300)),
	])
	glint(front, -10, 0)
	tail(front, -1)
	tail_bow(front, 100, -416)


STYLES = {
	"short": (short_front, short_back),
	"bob": (bob_front, bob_back),
	"long_wavy": (long_wavy_front, long_wavy_back),
	"ponytail": (ponytail_front, ponytail_back),
	"braids": (braids_front, braids_back),
	"afro": (afro_front, afro_back),
}
