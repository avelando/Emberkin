extends TestCase


func test_level_lookup_is_bounded() -> void:
	var definition := BuildingDefinition.new()
	definition.levels = [BuildingLevelDefinition.new(), BuildingLevelDefinition.new()]
	assert_equal(definition.get_level(0), null, "level zero has no definition")
	assert_equal(definition.get_level(2), definition.levels[1], "level two is the second entry")
	assert_equal(definition.get_level(3), null, "levels above the maximum have no definition")


func test_catalog_finds_definitions_by_id() -> void:
	var food := ResourceDefinition.new()
	food.id = &"food"
	var catalog := GameCatalog.new()
	catalog.resources = [food]
	assert_equal(catalog.get_resource(&"food"), food, "food is found")
	assert_equal(catalog.get_resource(&"gold"), null, "unknown resources return null")
