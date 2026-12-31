extends SimulationTestCase

const RESOURCES: Array[StringName] = [
	&"food", &"grain", &"fish", &"fruit", &"meat", &"hide", &"wood", &"firewood", &"plank", &"stone", &"iron",
	&"fiber", &"cloth", &"winter_clothes",
]
const INTERFACE: Array[StringName] = [
	&"villagers", &"villager", &"idle", &"housing", &"happiness", &"health", &"comfort", &"hunger", &"cold", &"fun",
	&"spring", &"summer", &"autumn", &"winter", &"cat_housing", &"cat_food", &"cat_materials", &"cat_storage",
	&"cat_services", &"cat_beauty", &"cat_roads", &"build", &"roads", &"campfire", &"settings", &"close", &"back",
	&"confirm", &"cancel", &"upgrade", &"demolish", &"pause", &"resume", &"automatic", &"locate", &"info", &"lock",
	&"time", &"worker", &"reach", &"speed", &"sound", &"music", &"language", &"warning", &"critical", &"footprint",
	&"plus", &"minus", &"full", &"bed", &"chart",
]
const PROFESSIONS: Array[StringName] = [
	&"farmer", &"lumberjack", &"builder", &"tailor", &"fisher", &"healer", &"entertainer", &"carpenter", &"miner",
	&"herder", &"optometrist", &"hairdresser", &"stylist", &"",
]


func test_every_interface_icon_exists() -> void:
	for id in RESOURCES:
		assert_true(UiIcons.resource(id) != null, "resource %s" % id)
	for name in INTERFACE:
		assert_true(UiIcons.interface(name) != null, "interface %s" % name)
	for id in PROFESSIONS:
		assert_true(UiIcons.profession(id) != null, "profession %s" % id)


func test_the_catalog_is_covered() -> void:
	for definition in catalog.resources:
		assert_true(definition.icon != null, "%s has an icon" % definition.id)
	for definition in catalog.professions:
		assert_true(UiIcons.profession(definition.id) != null, "%s has an icon" % definition.id)
	for season in catalog.seasons:
		assert_true(UiIcons.interface(season.id) != null, "%s has an icon" % season.id)
