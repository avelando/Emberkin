import re

from svg import ASSETS, fmt

CARD_WIDTH = 192
HEAD = re.compile(r'viewBox="([^"]+)"')


def layer(path, prefix):
	text = path.read_text(encoding="utf-8")
	x, y, width, height = (float(value) for value in HEAD.search(text).group(1).split())
	body = text[text.index("\n") + 1:text.rindex("</svg>")]
	body = re.sub(r'\bid="([^"]+)"', lambda match: f'id="{prefix}{match.group(1)}"', body)
	body = re.sub(r"url\(#([^)]+)\)", lambda match: f"url(#{prefix}{match.group(1)})", body)
	return body, (x, y, x + width, y + height)


def build_cards():
	for back in sorted((ASSETS / "buildings").glob("*/level_*_back.svg")):
		front = back.with_name(back.name.replace("_back", "_front"))
		if not front.exists():
			continue
		behind, a = layer(back, "b")
		ahead, b = layer(front, "f")
		left, top = min(a[0], b[0]), min(a[1], b[1])
		width, height = max(a[2], b[2]) - left, max(a[3], b[3]) - top
		head = (
			f'<svg xmlns="http://www.w3.org/2000/svg" width="{CARD_WIDTH}" height="{round(CARD_WIDTH * height / width)}" '
			f'viewBox="{fmt(left)} {fmt(top)} {fmt(width)} {fmt(height)}">'
		)
		target = back.with_name(back.name.replace("_back", "_card"))
		target.write_text(head + "\n" + behind + ahead + "</svg>\n", encoding="utf-8", newline="\n")
