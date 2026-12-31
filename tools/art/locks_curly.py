from svg import ellipse_d
from characters import TINT_INK
from locks import BASE, SHADE, BACK, NAPE, COIL, piece, wedge, brow_shadow, crown_shade, below, bumps, ring, clumps, coil, coil_field, lit_coils

CURL_EDGE = [(128, -238), (116, -272), (92, -300), (60, -290), (30, -310), (-2, -292), (-32, -310), (-64, -290), (-94, -302), (-118, -272), (-128, -238)]
CURL_CLUMPS = [(-128, -350, 32), (-78, -396, 34), (-12, -416, 34), (58, -404, 34), (118, -366, 32), (140, -304, 30), (-142, -290, 30), (-90, -340, 28), (-24, -364, 30), (44, -358, 30), (96, -322, 28)]


def cloud(outer, edge):
	d = bumps(outer, 1.12) + "".join(f" A24 24 0 0 1 {x} {y}" for x, y in edge)
	return f"{d} A40 40 0 0 1 {outer[0][0]:.1f} {outer[0][1]:.1f} Z"


def spiral(svg, x, y, turn, color=TINT_INK, size=13.0, width=5.5):
	coil(svg, x, y, turn, color, size, width)


def ringlet(svg, x, y, radius, count, sign):
	beads = [(x + (9 if index % 2 else -5) * sign, y + index * radius * 1.12, radius * (1.0 - 0.1 * index)) for index in range(count)]
	for index in range(count - 1, -1, -1):
		bx, by, br = beads[index]
		piece(svg, ellipse_d(bx, by, br, br * 0.84), BASE, ((ellipse_d(bx, by + br * 0.9, br * 1.2, br * 0.7), SHADE),), 4)
		spiral(svg, bx, by - 2, sign if index % 2 else -sign, TINT_INK, br * 0.45, 5)


def curls_front(behind, front, top):
	back = bumps(ring(0, -300, 160, 138, -90, 270, 16), 1.12) + " Z"
	piece(behind, back, BACK, ((below(-222, 14), NAPE),))
	for sign in (-1, 1):
		ringlet(behind, 122 * sign, -214, 30, 3, sign)
	d = cloud(ring(0, -312, 162, 128, 150, 390, 12), CURL_EDGE)
	brow_shadow(front, d)
	piece(front, d, BASE, ((crown_shade(), SHADE),))
	clumps(front, CURL_CLUMPS)
	for index, (x, y, r) in enumerate(CURL_CLUMPS):
		spiral(front, x, y, 1 if index % 2 else -1)
	for sign in (-1, 1):
		ringlet(front, 150 * sign, -252, 28, 4, sign)
	lit_coils(front)


def curls_back(behind, front, top):
	for sign in (-1, 1):
		ringlet(front, 150 * sign, -252, 28, 4, sign)
	d = bumps(ring(0, -302, 162, 140, -90, 270, 18), 1.12) + " Z"
	piece(front, d, BASE, ((below(-226, 20), NAPE), (crown_shade(), SHADE)))
	low = [(-80, -240, 30), (0, -224, 32), (80, -240, 30), (-44, -188, 30), (44, -188, 30)]
	for x, y, r in low[3:]:
		piece(front, ellipse_d(x, y, r, r * 0.84), BASE, edge=4)
	clumps(front, CURL_CLUMPS + low)
	for index, (x, y, r) in enumerate(CURL_CLUMPS + low):
		spiral(front, x, y, 1 if index % 2 else -1)
	lit_coils(front)


PUFF_FRONT = (
	"M-132 -250 C-158 -370 -96 -428 0 -428 C96 -428 158 -370 132 -250 Q122 -262 116 -282 Q104 -320 68 -326 "
	"Q52 -316 36 -330 Q18 -320 0 -332 Q-18 -320 -36 -330 Q-52 -316 -68 -326 Q-104 -320 -116 -282 Q-122 -262 -132 -250 Z"
)
PUFF_CAP = (
	"M-148 -262 C-170 -376 -100 -428 0 -428 C100 -428 170 -376 148 -262 Q138 -208 104 -190 Q54 -174 0 -190 "
	"Q-54 -174 -104 -190 Q-138 -208 -148 -262 Z"
)


def puff(svg, x, y):
	d = bumps(ring(x, y, 46, 50, -90, 270, 11), 1.12) + " Z"
	piece(svg, d, BASE, ((ellipse_d(x + 34, y + 34, 50, 46), SHADE),))
	marks = [(x - 24, y - 12, 20), (x + 14, y - 20, 20), (x + 22, y + 16, 20), (x - 12, y + 18, 20)]
	clumps(svg, marks)
	coil_field(svg, marks)


def puff_tie(svg, x, y):
	piece(svg, f"M{x - 26} {y - 4} Q{x} {y - 18} {x + 26} {y - 4} Q{x + 30} {y + 8} {x + 22} {y + 14} Q{x} {y + 2} {x - 22} {y + 14} Q{x - 30} {y + 8} {x - 26} {y - 4} Z", "#FFFFFF", edge=4)


def puffs_front(behind, front, top):
	back = "M-130 -320 C-150 -266 -138 -220 -104 -200 L104 -200 C138 -220 150 -266 130 -320 Z"
	piece(behind, back, BACK, ((below(-236, 8), NAPE),))
	brow_shadow(front, PUFF_FRONT)
	piece(front, PUFF_FRONT, BASE, ((crown_shade(), SHADE),))
	wedge(front, (0, -428), (4, -380), (0, -334), 8)
	for sign in (-1, 1):
		for start, control, end in (((36, -332), (50, -372), (88, -396)), ((68, -326), (96, -350), (116, -382)), ((116, -284), (138, -340), (124, -372))):
			wedge(front, (start[0] * sign, start[1]), (control[0] * sign, control[1]), (end[0] * sign, end[1]), 5)
		puff(top, 134 * sign, -370)
		puff_tie(front, 104 * sign, -360)


def puffs_back(behind, front, top):
	piece(front, PUFF_CAP, BASE, ((below(-216, 12), NAPE), (crown_shade(), SHADE)))
	wedge(front, (0, -428), (-6, -310), (0, -192), 8)
	for sign in (-1, 1):
		for x, y in ((100, -206), (60, -190), (138, -260)):
			wedge(front, (x * sign, y), (x * sign * 1.04, -320), (100 * sign, -386), 5)
		puff(top, 134 * sign, -370)
		puff_tie(front, 104 * sign, -360)


COIL_EDGE = [(120, -276), (112, -308), (86, -326), (56, -330), (28, -338), (0, -332), (-28, -338), (-56, -330), (-86, -326), (-112, -308), (-120, -276)]
COIL_MARKS = [
	(-118, -326), (-102, -362), (-72, -388), (-38, -404), (0, -410), (40, -404), (74, -388), (104, -362), (120, -326),
	(-84, -348), (-50, -368), (-14, -378), (24, -376), (58, -362), (90, -342), (-62, -342), (-28, -350), (6, -354), (40, -346),
]


def coil_cap(svg, d, marks):
	piece(svg, d, BASE, ((crown_shade(), SHADE),), 4)
	for index, (x, y) in enumerate(marks):
		spiral(svg, x, y, 1 if index % 2 else -1, COIL, 9, 6)


def coils_front(behind, front, top):
	outer = ring(0, -312, 146, 118, 166, 374, 24)
	d = bumps(outer, 1.2) + "".join(f" A16 16 0 0 1 {x} {y}" for x, y in COIL_EDGE) + f" A24 24 0 0 1 {outer[0][0]:.1f} {outer[0][1]:.1f} Z"
	brow_shadow(front, d)
	coil_cap(front, d, COIL_MARKS)
	lit_coils(front)


def coils_back(behind, front, top):
	d = bumps(ring(0, -302, 146, 124, -90, 270, 34), 1.2) + " Z"
	low = [(x, y) for x, y in ((-110, -262), (-76, -234), (-40, -214), (0, -206), (40, -214), (76, -234), (110, -262), (-70, -288), (-24, -262), (24, -262), (70, -288), (0, -310), (-44, -318), (44, -318))]
	coil_cap(front, d, COIL_MARKS + low)
	lit_coils(front)


STYLES = {
	"curls": (curls_front, curls_back),
	"puffs": (puffs_front, puffs_back),
	"coils": (coils_front, coils_back),
}
