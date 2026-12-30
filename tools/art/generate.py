import accessories
import buildings
import characters
import faces
import hair
import homestead
import icons
import outfits
import terrain
import world


def build_characters():
	for view in characters.VIEWS:
		characters.body_parts(view)
		hair.build_hair(view)
		accessories.build_accessories(view)
		outfits.build_outfits(view)
	faces.faces()
	outfits.tools()


if __name__ == "__main__":
	build_characters()
	buildings.build_buildings()
	homestead.build_homestead()
	terrain.build_terrain()
	world.build_world()
	icons.build_icons()
