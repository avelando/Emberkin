class_name UiPalette
extends RefCounted

const EMBER := Color("f2703d")
const EMBER_LIGHT := Color("ffb347")
const EMBER_PALE := Color("ffe3a3")
const WOOD_LIGHT := Color("c98b5b")
const WOOD := Color("a56a43")
const WOOD_DARK := Color("7a4a33")
const CREAM := Color("fff3dc")
const CREAM_SHADE := Color("e9d5b5")
const STONE := Color("b9afa8")
const STONE_DARK := Color("8d8490")
const ROOF := Color("b14a45")
const OUTLINE := Color("5b3b3a")
const SHADE := Color(0.24, 0.14, 0.12, 0.55)
const BADGE_COLORS: Array[Color] = [
	Color("b14a45"),
	Color("a56a43"),
	Color("c4542a"),
	Color("3f7a55"),
	Color("4b7ba3"),
	Color("6d5a8c"),
	Color("8a6a2f"),
]


static func badge_color(index: int) -> Color:
	return BADGE_COLORS[posmod(index, BADGE_COLORS.size())]
