from svg import smooth_d
from characters import TINT_INK
from locks import BASE, SHADE, BACK, NAPE, EDGE, piece, wedge, wedges, mirror, brow_shadow, glint, crown_shade, below, woven

NAPE_BEHIND = "M-140 -320 C-166 -260 -154 -208 -116 -182 Q-60 -166 0 -176 Q60 -166 116 -182 C154 -208 166 -260 140 -320 Z"
TAILS_FRONT = (
	"M-134 -214 Q-160 -244 -164 -292 C-180 -388 -112 -446 0 -446 C112 -446 180 -388 164 -292 Q160 -244 134 -214 "
	"Q112 -232 114 -262 Q112 -290 104 -300 Q96 -262 66 -254 Q74 -280 66 -304 Q46 -258 16 -252 Q30 -282 22 -310 "
	"Q-6 -266 -40 -256 Q-24 -284 -30 -310 Q-56 -268 -88 -258 Q-78 -282 -86 -298 Q-100 -270 -114 -262 Q-112 -232 -134 -214 Z"
)
TAILS_CAP = (
	"M-160 -260 C-184 -388 -112 -446 0 -446 C112 -446 184 -388 160 -260 Q148 -200 106 -182 Q52 -166 0 -186 "
	"Q-52 -166 -106 -182 Q-148 -200 -160 -260 Z"
)
LOW_TAIL = (
	"M122 -238 C166 -250 186 -214 180 -176 Q176 -146 186 -118 Q170 -118 160 -130 Q164 -100 144 -76 "
	"Q132 -100 134 -124 Q120 -104 98 -102 C122 -136 108 -188 110 -224 Z"
)


def low_tail(svg, sign):
	d = LOW_TAIL if sign > 0 else (
		"M-122 -238 C-166 -250 -186 -214 -180 -176 Q-176 -146 -186 -118 Q-170 -118 -160 -130 Q-164 -100 -144 -76 "
		"Q-132 -100 -134 -124 Q-120 -104 -98 -102 C-122 -136 -108 -188 -110 -224 Z"
	)
	piece(svg, d, BASE, ((below(-140, 14), SHADE),))
	wedges(svg, mirror([((142, -90), (158, -150), (136, -222)), ((172, -130), (166, -180), (146, -224))], sign))
	tie(svg, 126 * sign, -232)


def tie(svg, x, y):
	piece(svg, f"M{x - 17} {y - 9} Q{x} {y - 18} {x + 17} {y - 9} Q{x + 22} {y + 2} {x + 15} {y + 10} Q{x} {y + 3} {x - 15} {y + 10} Q{x - 22} {y + 2} {x - 17} {y - 9} Z", "#FFFFFF", edge=4)


def tails_front(behind, front, top):
	piece(behind, NAPE_BEHIND, BACK, ((below(-224, 8), NAPE),))
	brow_shadow(front, TAILS_FRONT)
	piece(front, TAILS_FRONT, BASE, ((crown_shade(), SHADE),))
	wedges(front, [
		((66, -302), (60, -350), (34, -388)), ((22, -308), (12, -356), (-12, -394)), ((-30, -308), (-48, -350), (-80, -374)),
		((104, -298), (118, -332), (142, -344)), ((-86, -296), (-104, -322), (-136, -330)),
	])
	for sign in (-1, 1):
		low_tail(front, sign)
	glint(front)


def tails_back(behind, front, top):
	piece(front, TAILS_CAP, BASE, ((below(-214, 12), NAPE), (crown_shade(), SHADE)))
	wedge(front, (0, -446), (-8, -310), (0, -188), 8)
	for sign in (-1, 1):
		wedges(front, mirror([((90, -200), (90, -316), (12, -420)), ((140, -250), (130, -370), (60, -428))], sign))
		low_tail(front, sign)
	glint(front)


LONG_FRONT = (
	"M-166 -168 C-178 -236 -182 -300 -162 -352 C-140 -420 -86 -446 0 -446 C86 -446 140 -420 162 -352 C182 -300 178 -236 166 -168 "
	"Q142 -158 116 -170 Q122 -220 116 -262 Q90 -254 64 -262 Q58 -280 52 -296 Q54 -272 48 -260 Q12 -252 -24 -260 "
	"Q-30 -280 -38 -294 Q-34 -270 -42 -260 Q-80 -254 -114 -264 Q-122 -220 -116 -170 Q-142 -158 -166 -168 Z"
)
LONG_HEM = "182 -160 186 -66 Q166 -52 140 -64 Q120 -50 92 -64 Q62 -50 30 -64 Q0 -50 -30 -64 Q-62 -50 -92 -64 Q-120 -50 -140 -64 Q-166 -52 -186 -66 C-172 -160"


def long_front(behind, front, top):
	back = f"M-156 -320 Q-176 -280 -178 -240 L178 -240 Q176 -280 156 -320 Z"
	sheet = f"M-156 -320 C-184 -250 -172 -160 -186 -66 Q-150 -50 -112 -64 Q-70 -48 0 -62 Q70 -48 112 -64 Q150 -50 186 -66 C172 -160 184 -250 156 -320 Z"
	piece(behind, sheet, BACK, ((below(-160, 8), NAPE),))
	wedges(behind, mirror([((150, -70), (146, -160), (150, -230)), ((112, -66), (116, -120), (112, -180))], 1))
	wedges(behind, mirror([((150, -70), (146, -160), (150, -230)), ((112, -66), (116, -120), (112, -180))], -1))
	brow_shadow(front, LONG_FRONT)
	piece(front, LONG_FRONT, BASE, ((crown_shade(), SHADE),))
	wedges(front, [
		((52, -296), (54, -350), (36, -396)), ((-38, -294), (-40, -350), (-24, -398)), ((116, -262), (126, -330), (104, -386)),
		((-114, -264), (-124, -330), (-104, -386)), ((-142, -168), (-146, -240), (-138, -300)), ((142, -168), (146, -240), (138, -300)),
	])
	glint(front)


def long_back(behind, front, top):
	whole = f"M-162 -300 C-184 -390 -108 -446 0 -446 C108 -446 184 -390 162 -300 C190 -250 {LONG_HEM} -190 -250 -162 -300 Z"
	piece(front, whole, BASE, ((below(-126, 8), NAPE), (crown_shade(), SHADE)))
	wedge(front, (0, -446), (-6, -420), (-4, -390), 7)
	wedges(front, [
		((-132, -68), (-120, -200), (-124, -320)), ((-72, -64), (-62, -200), (-70, -340)), ((-4, -62), (2, -200), (-6, -330)),
		((68, -64), (60, -200), (70, -340)), ((132, -68), (122, -200), (124, -320)),
	], 5.0)
	glint(front)


PLAIT_FRONT = (
	"M-138 -208 Q-164 -250 -164 -292 C-180 -388 -112 -446 0 -446 C112 -446 180 -388 166 -288 Q164 -240 134 -206 "
	"Q118 -216 116 -244 Q118 -268 108 -288 Q90 -262 60 -262 Q80 -280 82 -300 Q40 -262 -10 -264 Q20 -284 28 -312 "
	"Q-30 -268 -82 -272 Q-62 -292 -56 -320 Q-72 -298 -98 -290 Q-116 -268 -114 -240 Q-120 -216 -138 -208 Z"
)


def plait_front(behind, front, top):
	piece(behind, NAPE_BEHIND, BACK, ((below(-224, 8), NAPE),))
	brow_shadow(front, PLAIT_FRONT)
	piece(front, PLAIT_FRONT, BASE, ((crown_shade(), SHADE),))
	wedges(front, [
		((-56, -318), (-40, -372), (-2, -408)), ((28, -308), (40, -350), (8, -408)), ((82, -298), (96, -350), (50, -412)),
		((-98, -290), (-110, -340), (-84, -390)), ((138, -214), (140, -290), (104, -362)),
	])
	woven(front, 126, -220, 140, -92, 44, 5)
	glint(front, -4, 0)


def plait_back(behind, front, top):
	piece(front, TAILS_CAP, BASE, ((below(-214, 12), NAPE), (crown_shade(), SHADE)))
	wedges(front, [
		((-108, -186), (-120, -340), (20, -428)), ((-146, -250), (-130, -390), (-20, -438)), ((-30, -184), (-90, -260), (-90, -300)),
		((110, -196), (110, -330), (40, -420)), ((150, -260), (136, -380), (60, -430)),
	])
	woven(front, -74, -216, -126, -92, 44, 5)
	glint(front)


LOC_CAP = (
	"M-148 -270 C-174 -386 -106 -442 0 -442 C106 -442 174 -386 148 -270 Q136 -262 122 -272 Q112 -300 96 -306 "
	"Q84 -290 64 -304 Q46 -288 26 -308 Q8 -290 -12 -308 Q-32 -290 -52 -306 Q-70 -290 -90 -304 Q-108 -298 -118 -272 Q-132 -262 -148 -270 Z"
)


def rope(svg, points, width=27, color=BASE):
	d = smooth_d(points, False)
	svg.path(d, "none", TINT_INK, width + EDGE * 1.6)
	svg.path(d, "none", color, width)
	for index in range(1, len(points)):
		for t in (0.45, 0.95):
			x = points[index - 1][0] + (points[index][0] - points[index - 1][0]) * t
			y = points[index - 1][1] + (points[index][1] - points[index - 1][1]) * t
			wedge(svg, (x - width * 0.42, y - 5), (x, y + 6), (x + width * 0.42, y - 5), 5.0, TINT_INK)


def locs_front(behind, front, top):
	for sign in (-1, 1):
		for points in (((90, -300), (146, -236), (170, -150)), ((70, -290), (132, -200), (140, -108)), ((50, -290), (94, -200), (96, -130)), ((30, -290), (50, -220), (52, -156))):
			rope(behind, [(x * sign, y) for x, y in points], 27, BACK)
	brow_shadow(front, LOC_CAP)
	piece(front, LOC_CAP, BASE, ((crown_shade(), SHADE),))
	wedges(front, [((-90, -306), (-96, -370), (-40, -430)), ((-12, -310), (-30, -380), (-4, -440)), ((64, -306), (60, -380), (20, -438)), ((122, -274), (130, -360), (80, -420))])
	for sign in (-1, 1):
		rope(front, [(60 * sign, -420), (122 * sign, -374), (156 * sign, -290), (170 * sign, -212)])
		rope(front, [(34 * sign, -408), (96 * sign, -366), (128 * sign, -290), (130 * sign, -206), (138 * sign, -156)])
	rope(front, [(-10, -430), (-54, -388), (-62, -318)], 23)
	rope(front, [(10, -430), (50, -398), (84, -350), (96, -306)], 23)
	glint(front, 0, 6)


def locs_back(behind, front, top):
	piece(front, TAILS_CAP, BASE, ((below(-214, 12), NAPE),))
	for x, end in ((-150, -150), (150, -150), (-112, -116), (112, -116), (-70, -134), (70, -134), (-24, -108), (24, -108)):
		rope(front, [(x * 0.2, -426), (x * 0.78, -360), (x * 1.04, -262), (x * 1.12, end)], 30)
	rope(front, [(0, -436), (-2, -330), (0, -240), (2, -160)], 30)
	glint(front)


STYLES = {
	"tails": (tails_front, tails_back),
	"long": (long_front, long_back),
	"plait": (plait_front, plait_back),
	"locs": (locs_front, locs_back),
}
