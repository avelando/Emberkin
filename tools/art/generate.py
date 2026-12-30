import buildings
import characters
import homestead
import icons
import outfits
import terrain
import world


def build_characters():
	for view in characters.VIEWS:
		characters.body_parts(view)
		outfits.everyday(view)
		outfits.farmer(view)
		outfits.lumberjack(view)
		outfits.builder(view)
		outfits.tailor(view)
		outfits.winter(view)
	characters.faces()
	for style in ("short", "bob", "tails"):
		characters.hair_front_view(style)
		characters.hair_back_view(style)
	outfits.tools()


if __name__ == "__main__":
	build_characters()
	buildings.build_buildings()
	homestead.build_homestead()
	terrain.build_terrain()
	world.build_world()
	icons.build_icons()
