import accessories
import buildings
import characters
import faces
import hair
import icons
import loads
import outfits
import world


def build_characters():
	for view in characters.VIEWS:
		characters.body_parts(view)
		hair.build_hair(view)
		accessories.build_accessories(view)
		outfits.build_outfits(view)
	faces.faces()
	outfits.tools()
	loads.build_loads()


if __name__ == "__main__":
	build_characters()
	buildings.build_buildings()
	world.build_world()
	icons.build_icons()
