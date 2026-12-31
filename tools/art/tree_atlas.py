from cards import layer
from svg import ASSETS, fmt

COLUMN_WIDTH = 1360
GAP = 8
ATLAS = "world/tree_atlas.svg"
RESOURCES = "world/atlas"
MEMBERS = (
	"tree_trunk", "tree_trunk_birch", "tree_trunk_palm",
	"tree_canopy", "tree_canopy_birch", "tree_canopy_c", "tree_canopy_maple", "tree_canopy_palm", "tree_canopy_willow",
	"snow_tree", "snow_tree_birch", "snow_tree_c", "snow_tree_maple", "snow_tree_palm", "snow_tree_willow",
	"sapling", "sapling_birch", "sapling_maple", "sapling_oak", "sapling_palm", "sapling_pine", "sapling_willow",
	"stump", "bush",
)


def build_tree_atlas():
	x, y, row_height = 0, 0, 0
	drawings, regions = [], {}
	for index, name in enumerate(MEMBERS):
		source = ASSETS / "world" / f"{name}.svg"
		head = source.read_text(encoding="utf-8").split("\n", 1)[0]
		width, height = (round(float(head.split(f'{key}="')[1].split('"')[0])) for key in ("width", "height"))
		if x + width > COLUMN_WIDTH:
			x, y, row_height = 0, y + row_height + GAP, 0
		body, (left, top, right, _) = layer(source, f"t{index}_")
		scale = width / (right - left)
		drawings.append(f'<g transform="translate({fmt(x - left * scale)} {fmt(y - top * scale)}) scale({fmt(scale)})">\n{body}</g>')
		regions[name] = (x, y, width, height)
		x, row_height = x + width + GAP, max(row_height, height)
	total = y + row_height
	head = f'<svg xmlns="http://www.w3.org/2000/svg" width="{COLUMN_WIDTH}" height="{total}" viewBox="0 0 {COLUMN_WIDTH} {total}">'
	(ASSETS / ATLAS).write_text("\n".join([head, *drawings, "</svg>"]) + "\n", encoding="utf-8", newline="\n")
	folder = ASSETS / RESOURCES
	folder.mkdir(parents=True, exist_ok=True)
	for name, (left, top, width, height) in regions.items():
		lines = [
			'[gd_resource type="AtlasTexture" load_steps=2 format=3]',
			"",
			f'[ext_resource type="Texture2D" path="res://assets/{ATLAS}" id="atlas"]',
			"",
			"[resource]",
			'atlas = ExtResource("atlas")',
			f"region = Rect2({left}, {top}, {width}, {height})",
			"filter_clip = true",
		]
		(folder / f"{name}.tres").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
