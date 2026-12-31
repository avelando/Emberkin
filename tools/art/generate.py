import accessories
import buildings
import cards
import characters
import faces
import hair
import decorations
import holdings
import homestead
import icons
import imports
import roads
import services
import interiors
import trees
import loads
import outfits
import spots
import stages
import svg
import terrain
import tree_atlas
import trades
import workshops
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
	homestead.build_homestead()
	workshops.build_workshops()
	for level in (2, 3):
		buildings.house(level)
	terrain.build_terrain()
	roads.build_roads()
	world.build_world()
	spots.build_spots()
	interiors.build_interiors()
	holdings.build_holdings()
	services.build_services()
	trades.build_trades()
	decorations.build_decorations()
	interiors.write_data()
	stages.build_stages()
	trees.build_trees()
	icons.build_icons()
	svg.write_crops()
	cards.build_cards()
	tree_atlas.build_tree_atlas()
	imports.enable_mipmaps()
