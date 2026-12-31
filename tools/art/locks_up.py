from svg import ellipse_d
from locks import BASE, SHADE, BACK, NAPE, piece, wedge, wedges, mirror, brow_shadow, glint, crown_shade, below
from locks_long import NAPE_BEHIND, tie

UP_CAP = (
	"M-150 -262 C-172 -376 -100 -424 0 -424 C100 -424 172 -376 150 -262 Q140 -206 104 -188 Q54 -172 0 -190 "
	"Q-54 -172 -104 -188 Q-140 -206 -150 -262 Z"
)
BUN_FRONT = (
	"M-128 -222 Q-156 -250 -156 -300 C-164 -380 -100 -424 0 -424 C100 -424 164 -380 156 -300 Q156 -250 128 -222 "
	"Q112 -232 112 -262 Q106 -298 84 -314 Q82 -282 60 -272 Q68 -300 56 -322 Q28 -300 6 -354 Q-18 -300 -52 -276 "
	"Q-44 -300 -54 -322 Q-68 -296 -96 -280 Q-94 -300 -98 -310 Q-112 -280 -112 -254 Q-112 -232 -128 -222 Z"
)
TENDRIL = "M132 -300 C158 -280 140 -240 154 -212 Q164 -190 150 -166 Q146 -186 134 -196 C118 -220 136 -252 120 -284 Z"


def bun(svg, x, y, rx, ry):
	d = ellipse_d(x, y, rx, ry)
	piece(svg, d, BASE, ((ellipse_d(x + rx * 0.7, y + ry * 0.7, rx, ry), SHADE),))
	wedge(svg, (x - rx * 0.62, y + ry * 0.3), (x - rx * 0.35, y - ry * 0.8), (x + rx * 0.45, y - ry * 0.3), 6.0)
	wedge(svg, (x + rx * 0.45, y - ry * 0.3), (x + rx * 0.5, y + ry * 0.55), (x - rx * 0.1, y + ry * 0.25), 6.0)


def tendrils(svg):
	piece(svg, TENDRIL, BASE, edge=4)
	piece(svg, "M-132 -300 C-158 -280 -140 -240 -154 -212 Q-164 -190 -150 -166 Q-146 -186 -134 -196 C-118 -220 -136 -252 -120 -284 Z", BASE, edge=4)


def bun_front(behind, front, top):
	piece(behind, NAPE_BEHIND, BACK, ((below(-224, 8), NAPE),))
	brow_shadow(front, BUN_FRONT)
	piece(front, BUN_FRONT, BASE, ((crown_shade(), SHADE),))
	tendrils(front)
	wedges(front, [((6, -352), (2, -390), (8, -422)), ((56, -320), (60, -372), (32, -412)), ((-54, -320), (-60, -372), (-30, -412)), ((140, -250), (136, -320), (100, -380)), ((-140, -250), (-136, -320), (-100, -380))])
	bun(top, 0, -438, 56, 38)
	tie(top, 0, -406)
	glint(front, -6, 12)


def bun_back(behind, front, top):
	piece(front, UP_CAP, BASE, ((below(-216, 12), NAPE), (crown_shade(), SHADE)))
	wedges(front, [((x, -200 if abs(x) < 60 else -220), (x * 0.9, -320), (x * 0.2, -416)) for x in (-120, -66, 0, 66, 120)])
	bun(top, 0, -426, 62, 48)
	tie(top, 0, -384)
	glint(front, 0, 14)


SPACE_FRONT = (
	"M-136 -228 Q-162 -256 -160 -300 C-168 -386 -104 -434 0 -434 C104 -434 168 -386 160 -300 Q162 -256 136 -228 "
	"Q114 -238 116 -266 Q112 -290 104 -302 Q96 -266 62 -262 Q70 -286 62 -310 Q46 -270 22 -264 Q20 -286 6 -310 "
	"Q-8 -272 -34 -262 Q-52 -286 -58 -310 Q-62 -270 -90 -262 Q-92 -284 -100 -298 Q-114 -270 -114 -256 Q-116 -238 -136 -228 Z"
)


def space_buns_front(behind, front, top):
	piece(behind, NAPE_BEHIND, BACK, ((below(-224, 8), NAPE),))
	brow_shadow(front, SPACE_FRONT)
	piece(front, SPACE_FRONT, BASE, ((crown_shade(), SHADE),))
	wedges(front, [((6, -310), (2, -370), (0, -430)), ((62, -310), (70, -356), (92, -386)), ((-58, -310), (-68, -356), (-92, -386))])
	for sign in (-1, 1):
		bun(top, 94 * sign, -430, 50, 44)
		tie(top, 76 * sign, -394)
	glint(front, 14, 4)


def space_buns_back(behind, front, top):
	piece(front, UP_CAP, BASE, ((below(-216, 12), NAPE), (crown_shade(), SHADE)))
	wedge(front, (0, -424), (-6, -310), (0, -192), 8)
	for sign in (-1, 1):
		wedges(front, mirror([((92, -204), (110, -310), (106, -390)), ((28, -194), (40, -310), (90, -396))], sign))
		bun(top, 94 * sign, -430, 50, 44)
		tie(top, 76 * sign, -394)
	glint(front, 14, 4)


PIXIE_FRONT = (
	"M-126 -234 Q-140 -262 -148 -296 C-162 -388 -98 -440 -8 -444 C40 -476 118 -478 160 -438 Q134 -448 112 -434 "
	"C160 -406 186 -348 178 -286 Q176 -246 188 -218 Q162 -220 146 -240 Q150 -216 138 -198 Q116 -222 112 -256 Q110 -276 104 -286 "
	"Q70 -262 24 -262 Q42 -276 46 -292 Q2 -260 -58 -256 Q-38 -270 -32 -286 Q-76 -250 -136 -220 Q-122 -244 -126 -234 Z"
)


def pixie_front(behind, front, top):
	back = "M-128 -310 C-146 -264 -132 -224 -104 -204 L104 -204 C138 -222 160 -264 140 -310 Z"
	piece(behind, back, BACK, ((below(-236, 8), NAPE),))
	brow_shadow(front, PIXIE_FRONT)
	piece(front, PIXIE_FRONT, BASE, ((crown_shade(), SHADE),))
	wedges(front, [
		((-34, -284), (30, -320), (90, -408)), ((44, -290), (100, -330), (122, -396)), ((-136, -224), (-60, -300), (20, -420)),
		((112, -270), (150, -330), (130, -390)), ((-6, -444), (40, -458), (100, -456)),
	])
	glint(front, -6, 2)


def pixie_back(behind, front, top):
	cap = (
		"M-178 -286 C-186 -348 -160 -406 -112 -434 Q-134 -448 -160 -438 C-118 -478 -40 -476 8 -444 C98 -440 162 -388 148 -296 "
		"Q146 -262 128 -236 Q136 -228 140 -214 Q116 -214 100 -228 Q94 -198 68 -192 Q66 -210 52 -220 Q38 -190 8 -184 "
		"Q8 -204 -6 -216 Q-22 -192 -48 -194 Q-44 -210 -56 -222 Q-76 -204 -104 -212 Q-96 -226 -108 -238 Q-124 -214 -138 -200 "
		"Q-150 -218 -146 -240 Q-162 -220 -188 -218 Q-176 -246 -178 -286 Z"
	)
	piece(front, cap, BASE, ((below(-232, 14), NAPE), (crown_shade(), SHADE)))
	wedges(front, [
		((-56, -222), (-70, -320), (20, -428)), ((8, -216), (0, -320), (50, -416)), ((76, -228), (84, -320), (70, -400)),
		((-112, -240), (-150, -340), (-80, -430)), ((6, -444), (-40, -458), (-100, -456)),
	])
	glint(front)


STYLES = {
	"bun": (bun_front, bun_back),
	"space_buns": (space_buns_front, space_buns_back),
	"pixie": (pixie_front, pixie_back),
}
