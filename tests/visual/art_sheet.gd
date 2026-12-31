extends Node2D

const VILLAGER_SCENE: PackedScene = preload("res://src/presentation/villagers/villager_visual.tscn")
const VILLAGE_SIZE: Vector2i = Vector2i(1600, 960)
const VILLAGE_OFFSET: Vector2 = Vector2(780.0, 70.0)
const SEASON_PANEL: Vector2i = Vector2i(1200, 720)
const CHARACTER_SIZE: Vector2i = Vector2i(1500, 2000)
const CHARACTER_ZOOM: float = 2.3
const OUTFITS: Array[StringName] = [&"everyday", &"farmer", &"lumberjack", &"builder", &"tailor"]
const TOOLS: Array[StringName] = [&"", &"hoe", &"axe", &"hammer", &"scissors"]
const HAIR_STYLES: Array[StringName] = [&"short", &"bob", &"tails", &"short", &"bob"]
const SKINS: Array[Color] = [Color("#ffd9bd"), Color("#f0bf97"), Color("#b9805c"), Color("#ffe3cc"), Color("#8f5e44")]
const HAIR_COLORS: Array[Color] = [Color("#a46e48"), Color("#ffc75c"), Color("#705684"), Color("#f4765c"), Color("#5a434a")]
const SEASONS: Array[Dictionary] = [
	{"id": "spring", "ground": "#a8d58a", "canopy": "#8cc56b", "bush": "#8cc56b", "winter": false},
	{"id": "summer", "ground": "#93c76a", "canopy": "#5fa05a", "bush": "#5fa05a", "winter": false},
	{"id": "autumn", "ground": "#d9b36a", "canopy": "#e8883f", "bush": "#c9a24a", "winter": false},
	{"id": "winter", "ground": "#e8f0fa", "canopy": "#b4cfc4", "bush": "#b4cfc4", "winter": true},
]
const BUILDINGS: Array[Array] = [
	["warehouse", 1, Vector2(0, 320)],
	["farm", 1, Vector2(448, 392)],
	["textile_workshop", 1, Vector2(-448, 416)],
	["campfire", 1, Vector2(0, 512)],
	["lumber_hut", 1, Vector2(-448, 672)],
	["builder_workshop", 1, Vector2(540, 716)],
	["house", 1, Vector2(-232, 856)],
	["house", 2, Vector2(12, 856)],
	["house", 3, Vector2(256, 856)],
]
const SNOW_ROOFS: Dictionary[int, String] = {
	2: "snow_house",
	3: "snow_house_level_3",
}
const TREES: Array[Vector2] = [
	Vector2(-700, 190), Vector2(-570, 140), Vector2(-440, 120), Vector2(-310, 130), Vector2(-240, 200),
	Vector2(230, 170), Vector2(330, 110), Vector2(610, 150), Vector2(730, 230), Vector2(-710, 470),
	Vector2(740, 450), Vector2(-690, 750), Vector2(-640, 862), Vector2(800, 885),
]
const PROPS: Array[Array] = [
	["stump", Vector2(-620, 560)], ["stump", Vector2(-700, 620)], ["sapling", Vector2(-640, 670)],
	["sapling", Vector2(690, 580)], ["bush", Vector2(-190, 340)], ["bush", Vector2(210, 330)],
	["bush", Vector2(420, 850)], ["rock", Vector2(-420, 830)], ["rock", Vector2(700, 340)],
	["bush", Vector2(-640, 300)],
]
const VILLAGERS: Array[Array] = [
	[1, Vector2(300, 420), false, false, &"work"],
	[1, Vector2(556, 424), true, true, &"idle"],
	[2, Vector2(-396, 706), false, true, &"work"],
	[2, Vector2(-532, 716), true, false, &"idle"],
	[3, Vector2(408, 744), false, false, &"work"],
	[3, Vector2(668, 748), true, true, &"walk"],
	[4, Vector2(-340, 440), false, false, &"work"],
	[4, Vector2(-540, 452), true, false, &"idle"],
	[0, Vector2(-105, 540), false, false, &"idle"],
	[0, Vector2(112, 548), true, true, &"idle"],
	[0, Vector2(-150, 390), false, false, &"walk"],
	[0, Vector2(130, 420), true, false, &"walk"],
]

var _output: String = ""


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		push_error("Pass the output directory after --")
		get_tree().quit(1)
		return
	_output = arguments[0]
	DirAccess.make_dir_recursive_absolute(_output)
	await _render_village_sheet()
	await _render_character_sheet()
	await _render_season_sheet()
	get_tree().quit()


func _render_village_sheet() -> void:
	var image: Image = await _capture(_build_village(SEASONS[1]), VILLAGE_SIZE)
	_save(image, "village.png")
	image.resize(1170, 688, Image.INTERPOLATE_LANCZOS)
	_save(image, "village_phone.png")


func _render_season_sheet() -> void:
	var sheet := Image.create_empty(SEASON_PANEL.x * 2, SEASON_PANEL.y * 2, false, Image.FORMAT_RGBA8)
	for index: int in SEASONS.size():
		var image: Image = await _capture(_build_village(SEASONS[index]), VILLAGE_SIZE)
		image.resize(SEASON_PANEL.x, SEASON_PANEL.y, Image.INTERPOLATE_LANCZOS)
		image.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, SEASON_PANEL), Vector2i(index % 2, index / 2) * SEASON_PANEL)
	_save(sheet, "seasons.png")


func _render_character_sheet() -> void:
	var root := Node2D.new()
	var background := Polygon2D.new()
	background.polygon = PackedVector2Array([Vector2.ZERO, Vector2(CHARACTER_SIZE.x, 0), Vector2(CHARACTER_SIZE), Vector2(0, CHARACTER_SIZE.y)])
	background.color = Color("#e9d5b5")
	root.add_child(background)
	var rows: Array[Dictionary] = [
		{"label": "front", "back": false, "winter": false},
		{"label": "back", "back": true, "winter": false},
		{"label": "winter front", "back": false, "winter": true},
		{"label": "winter back", "back": true, "winter": true},
	]
	for row: int in rows.size():
		var y := 260.0 + row * 260.0
		_add_label(root, rows[row]["label"], Vector2(20, y - 240))
		for column: int in OUTFITS.size():
			var villager := _add_villager(root, column, Vector2(300.0 + column * 265.0, y), rows[row]["back"], rows[row]["winter"])
			villager.pose(&"idle", 0.0)
	_add_label(root, "walk front / back, three frames each", Vector2(20, 1062))
	for index: int in 6:
		var walker := _add_villager(root, 1, Vector2(150.0 + index * 240.0, 1345.0), index >= 3, false)
		walker.set_tool(&"")
		walker.pose(&"walk", [0.15, 0.3, 0.45][index % 3])
	_add_label(root, "work: wind up, hit (front, back), sewing", Vector2(20, 1372))
	var work_frames: Array[Array] = [[2, false, 0.45], [2, false, 0.7], [1, false, 0.7], [2, true, 0.45], [2, true, 0.7], [4, false, 0.1]]
	for index: int in work_frames.size():
		var worker := _add_villager(root, work_frames[index][0], Vector2(130.0 + index * 250.0, 1660.0), work_frames[index][1], false)
		worker.pose(&"work", work_frames[index][2] * VillagerVisual.WORK_PERIOD)
	_add_label(root, "expressions, mirrored, phone size", Vector2(20, 1690))
	var expressions: Array[StringName] = [&"neutral", &"happy", &"closed", &"cold"]
	for index: int in expressions.size():
		var face := _add_villager(root, 0, Vector2(150.0 + index * 240.0, 1960.0), false, false)
		face.set_appearance(SKINS[0], &"tails", HAIR_COLORS[0])
		face.set_expression(expressions[index])
		face.pose(&"idle", 0.0)
	var mirrored := _add_villager(root, 2, Vector2(1110.0, 1960.0), false, false)
	mirrored.set_facing(VillagerVisual.Facing.FRONT, true)
	mirrored.pose(&"idle", 0.0)
	for index: int in OUTFITS.size():
		var small := _add_villager(root, index, Vector2(1230.0 + index * 55.0, 1950.0), false, false)
		small.scale = Vector2.ONE * 0.75
		small.pose(&"idle", 0.0)
	var image: Image = await _capture(root, CHARACTER_SIZE)
	_save(image, "characters.png")


func _add_villager(parent: Node, profession: int, at: Vector2, back: bool, winter: bool) -> VillagerVisual:
	var villager := VILLAGER_SCENE.instantiate() as VillagerVisual
	villager.position = at
	villager.scale = Vector2.ONE * CHARACTER_ZOOM
	parent.add_child(villager)
	villager.set_appearance(SKINS[profession], HAIR_STYLES[profession], HAIR_COLORS[profession])
	villager.set_outfit(OUTFITS[profession])
	villager.set_tool(TOOLS[profession])
	villager.set_winter_layer(winter)
	villager.set_facing(VillagerVisual.Facing.BACK if back else VillagerVisual.Facing.FRONT)
	return villager


func _add_label(parent: Node, text: String, at: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color("#5b3b3a"))
	parent.add_child(label)


func _build_village(season: Dictionary) -> Node2D:
	var root := Node2D.new()
	var ground := Node2D.new()
	ground.position = VILLAGE_OFFSET
	root.add_child(ground)
	_build_ground(ground, season)
	var objects := Node2D.new()
	objects.position = VILLAGE_OFFSET
	objects.y_sort_enabled = true
	root.add_child(objects)
	var winter: bool = season["winter"]
	for entry: Array in BUILDINGS:
		var holder := _add_holder(objects, entry[2])
		var art := "res://assets/buildings/%s/level_%d.svg" % [entry[0], entry[1]]
		var winter_art := art.get_basename() + "_winter.svg"
		_add_building(holder, winter_art if winter and ResourceLoader.exists(winter_art) else art)
		if winter and entry[0] == "house" and SNOW_ROOFS.has(entry[1]):
			_add_building(holder, "res://assets/world/%s.svg" % SNOW_ROOFS[entry[1]])
	for index: int in TREES.size():
		var tree := _add_holder(objects, TREES[index])
		var size := 0.86 + 0.07 * (index * 3 % 5)
		tree.scale = Vector2(-size if index % 2 == 1 else size, size)
		_add_plant(tree, "tree_trunk", Color.WHITE)
		_add_plant(tree, "tree_canopy", Color(season["canopy"]))
		if winter:
			_add_plant(tree, "snow_tree", Color.WHITE)
	for entry: Array in PROPS:
		var tint := Color(season["bush"]) if entry[0] == "bush" else Color.WHITE
		_add_plant(_add_holder(objects, entry[1]), entry[0], tint)
	for index: int in VILLAGERS.size():
		var entry := VILLAGERS[index]
		var profession: int = entry[0]
		var villager := _add_villager(objects, profession, entry[1], entry[2], winter)
		villager.scale = Vector2.ONE
		villager.set_facing(VillagerVisual.Facing.BACK if entry[2] else VillagerVisual.Facing.FRONT, entry[3])
		if profession == 0:
			var look := (index - 7) % SKINS.size()
			villager.set_appearance(SKINS[look], HAIR_STYLES[look], HAIR_COLORS[look])
		if winter and index == 8:
			villager.set_expression(&"cold")
		villager.pose(entry[4], 0.17 if entry[4] != &"work" else 0.7 * VillagerVisual.WORK_PERIOD)
	return root


func _build_ground(parent: Node2D, season: Dictionary) -> void:
	var grass: Texture2D = load("res://assets/world/ground.svg")
	var path: Texture2D = load("res://assets/world/path.svg")
	var water: Texture2D = load("res://assets/world/water.svg")
	var winter: bool = season["winter"]
	for x: int in range(-14, 32):
		for y: int in range(-14, 32):
			var center := Vector2((x - y) * 64, (x + y) * 32 + 32)
			if center.x < -860 or center.x > 900 or center.y < -110 or center.y > 920:
				continue
			var cell := Vector2i(x, y)
			var sprite := Sprite2D.new()
			sprite.scale = Vector2.ONE * 0.5
			sprite.position = center
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			if x - y >= 11 and x + y >= 17 and x + y <= 21:
				sprite.texture = water
				sprite.modulate = Color("#cfe6f5") if winter else Color.WHITE
			elif _is_path(cell):
				sprite.texture = path
				sprite.modulate = Color("#e4ecf8") if winter else Color.WHITE
			else:
				sprite.texture = grass
				sprite.modulate = Color(season["ground"])
			parent.add_child(sprite)


func _is_path(cell: Vector2i) -> bool:
	var inside := cell.x >= 5 and cell.x <= 14 and cell.y >= 5 and cell.y <= 14
	return inside and (cell.x == 5 or cell.y == 5 or cell.x == 14 or cell.y == 14)


func _add_holder(parent: Node2D, at: Vector2) -> Node2D:
	var holder := Node2D.new()
	holder.position = at
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(holder)
	return holder


func _add_building(parent: Node2D, path: String) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load(path)
	sprite.centered = false
	sprite.scale = Vector2.ONE * 0.5
	sprite.position = Vector2(-sprite.texture.get_width() / 4.0, 8.0 - sprite.texture.get_height() / 2.0)
	parent.add_child(sprite)


func _add_plant(parent: Node2D, id: String, tint: Color) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/world/%s.svg" % id)
	sprite.centered = false
	sprite.scale = Vector2.ONE * 176.0 / sprite.texture.get_width()
	sprite.position = Vector2(-88.0, -200.0)
	sprite.modulate = tint
	parent.add_child(sprite)


func _capture(content: Node2D, size: Vector2i) -> Image:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.add_child(content)
	add_child(viewport)
	for frame: int in 3:
		await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	await get_tree().process_frame
	return image


func _save(image: Image, file_name: String) -> void:
	var error := image.save_png(_output.path_join(file_name))
	if error != OK:
		push_error("Could not save %s: %s" % [file_name, error_string(error)])
