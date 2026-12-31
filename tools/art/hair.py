import locks
import locks_curly
import locks_long
import locks_up
from characters import canvas, LINE, TINT_INK

HAIR_SCALE = 0.625
CAP_EDGE = "M-192 -286 Q-150 -346 2 -350 Q154 -346 192 -286"
CAP_REGION = f"{CAP_EDGE} L192 40 L-192 40 Z"
ORDER = (
	"short", "bob", "tails", "long_wavy", "long", "ponytail", "bun", "space_buns",
	"braids", "plait", "afro", "curls", "puffs", "locs", "coils", "pixie",
)
BUILDERS = {**locks.STYLES, **locks_long.STYLES, **locks_up.STYLES, **locks_curly.STYLES}
STYLES = {name: BUILDERS[name] for name in ORDER}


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
		layer.silhouette = []
	behind, front = layers["behind"], layers["front"]
	if capped:
		behind.clip(CAP_REGION)
		front.clip(CAP_REGION)
	opened = {name: len(layer.items) for name, layer in layers.items()}
	build(behind, front, layers["top"])
	for name in ("behind", "front"):
		if capped and len(layers[name].items) > opened[name]:
			cut_line(layers[name])
			layers[name].end()
		elif capped:
			layers[name].items.clear()
	return layers


def hair(view, style):
	for name, layer in build_layers(view, style).items():
		if layer.items:
			layer.save(f"characters/{view}/hair/{style}_{name}.svg")
	layers = build_layers(view, style, True)
	for name in ("behind", "front"):
		if layers[name].items:
			layers[name].save(f"characters/{view}/hair/{style}_{name}_capped.svg")


def build_hair(view):
	for style in STYLES:
		hair(view, style)
