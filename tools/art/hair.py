import locks
import locks_curly
import locks_long
import locks_up
from characters import canvas

HAIR_SCALE = 0.625
ORDER = (
	"short", "bob", "tails", "long_wavy", "long", "ponytail", "bun", "space_buns",
	"braids", "plait", "afro", "curls", "puffs", "locs", "coils", "pixie",
)
BUILDERS = {**locks.STYLES, **locks_long.STYLES, **locks_up.STYLES, **locks_curly.STYLES}
STYLES = {name: BUILDERS[name] for name in ORDER}


def build_layers(view, style):
	build = STYLES[style][0 if view == "front" else 1]
	layers = {name: canvas(HAIR_SCALE) for name in ("behind", "front", "top")}
	for layer in layers.values():
		layer.silhouette = []
	build(layers["behind"], layers["front"], layers["top"])
	return layers


def hair(view, style):
	for name, layer in build_layers(view, style).items():
		if layer.items:
			layer.save(f"characters/{view}/hair/{style}_{name}.svg")


def build_hair(view):
	for style in STYLES:
		hair(view, style)
