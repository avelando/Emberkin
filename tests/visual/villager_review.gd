extends Node2D

const VISUAL_SCENE: PackedScene = preload("res://src/presentation/villagers/villager_visual.tscn")
const DATA: VillagerAppearance = preload("res://src/presentation/villagers/villager_appearance.tres")
const PAPER := Color("#fbf1df")
const GRASS := Color("#a8d58a")
const INK := Color("#5b3b3a")
const PROFESSIONS: Array[Array] = [
	[&"farmer", &"hoe"], [&"lumberjack", &"axe"], [&"builder", &"hammer"], [&"tailor", &"scissors"],
	[&"fisher", &"rod"], [&"healer", &"herbs"], [&"entertainer", &"lute"], [&"carpenter", &"saw"], [&"miner", &"pickaxe"],
	[&"herder", &"crook"], [&"optometrist", &"lens"], [&"hairdresser", &"comb"], [&"stylist", &"hanger"],
]
const STARTERS: Array[Array] = [
	[1, 1, 5, 0, 0, 0, 0, 0],
	[5, 3, 0, 1, 1, 1, 2, 4],
	[8, 10, 2, 7, 6, 6, 8, 2],
	[0, 6, 6, 2, 3, 3, 1, 3],
	[3, 0, 3, 5, 2, 9, 4, 1],
	[7, 13, 2, 4, 5, 2, 0, 5],
]
const CROWD_SIZE := 24

var _output := ""
var _only: PackedStringArray = []


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			_output = argument.trim_prefix("--output=")
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",")
	if _output.is_empty():
		push_error("Pass --output=<directory> after --")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_output)
	for sheet: StringName in [&"starters", &"turnaround", &"faces", &"hair", &"accessories", &"professions", &"expressions", &"crowd", &"eyes_checkpoint", &"hair_detail", &"readability", &"clothes", &"styles", &"max_zoom", &"walk", &"idle", &"loads", &"work_front", &"work_back", &"rest", &"scale", &"far"]:
		if _only.is_empty() or _only.has(sheet):
			await call("_sheet_" + sheet)
	get_tree().quit()


func _look(values: Array) -> Dictionary[StringName, int]:
	var keys: Array[StringName] = [&"skin", &"hair", &"hair_color", &"eyes", &"eye_color", &"mouth", &"accessory", &"clothes"]
	var look: Dictionary[StringName, int] = {}
	for index in values.size():
		look[keys[index]] = values[index]
	return look


func _add(root: Node2D, values: Array, at: Vector2, zoom: float, outfit: StringName = &"") -> VillagerVisual:
	var visual := VISUAL_SCENE.instantiate() as VillagerVisual
	root.add_child(visual)
	var look := _look(values)
	visual.set_look(DATA.look_of(look))
	visual.set_outfit(outfit if outfit != &"" else DATA.clothes_of(look))
	visual.position = at
	visual.scale = Vector2.ONE * zoom
	visual.pose(&"idle", 0.0)
	return visual


func _label(root: Node2D, text: String, at: Vector2, size: int = 20) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", INK)
	root.add_child(label)


func _page(size: Vector2i, color: Color = PAPER) -> Node2D:
	var root := Node2D.new()
	var background := Polygon2D.new()
	background.polygon = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size), Vector2(0, size.y)])
	background.color = color
	root.add_child(background)
	return root


func _sheet_starters() -> void:
	var size := Vector2i(2040, 800)
	var root := _page(size)
	for index in STARTERS.size():
		_add(root, STARTERS[index], Vector2(180 + index * 336, 520), 4.0)
		_add(root, STARTERS[index], Vector2(820 + index * 80, 680), 1.0)
		_add(root, STARTERS[index], Vector2(180 + index * 80, 690), 0.75)
	_label(root, "4x, then game size at zoom 0.75 and 1.0", Vector2(20, 720))
	await _capture(root, size, "starters.png")


func _sheet_turnaround() -> void:
	var size := Vector2i(1800, 1140)
	var root := _page(size)
	var views := [["front right", false, false], ["front left", false, true], ["back right", true, false], ["back left", true, true]]
	for row in 2:
		for column in views.size():
			var visual := _add(root, STARTERS[row * 2], Vector2(240 + column * 440, 500 + row * 560), 4.2)
			visual.set_facing(VillagerVisual.Facing.BACK if views[column][1] else VillagerVisual.Facing.FRONT, views[column][2])
			if row == 0:
				_label(root, views[column][0], Vector2(170 + column * 440, 1100), 24)
	await _capture(root, size, "turnaround.png")


func _sheet_faces() -> void:
	var cell := Vector2(170, 176)
	var size := Vector2i(int(cell.x) * DATA.mouth_styles.size() + 190, int(cell.y) * DATA.eye_styles.size() + 420)
	var root := _page(size)
	for row in DATA.eye_styles.size():
		_label(root, DATA.eye_styles[row], Vector2(12, 90 + row * cell.y))
		for column in DATA.mouth_styles.size():
			var skin := (row + column) % DATA.skin_tones.size()
			_head(root, [skin, 0, column % DATA.hair_colors.size(), row, (row + column) % DATA.eye_colors.size(), column], Vector2(270 + column * cell.x, 150 + row * cell.y), 1.7)
	for column in DATA.mouth_styles.size():
		_label(root, DATA.mouth_styles[column], Vector2(235 + column * cell.x, 8))
	var base := cell.y * DATA.eye_styles.size() + 40
	_label(root, "skin tones", Vector2(12, base))
	for index in DATA.skin_tones.size():
		_head(root, [index, 0, 2, 0, 0, 0], Vector2(120 + index * 170, base + 150), 1.7)
	_label(root, "eye colours", Vector2(12, base + 190))
	for index in DATA.eye_colors.size():
		_head(root, [index, 0, index, 1, index, 0], Vector2(120 + index * 170, base + 340), 1.7)
	await _capture(root, size, "face_sheet.png")


func _head(root: Node2D, values: Array, at: Vector2, zoom: float) -> VillagerVisual:
	var holder := Control.new()
	holder.clip_contents = true
	holder.position = at - Vector2(48, 70) * zoom
	holder.size = Vector2(96, 98) * zoom
	root.add_child(holder)
	var inner := Node2D.new()
	holder.add_child(inner)
	return _add(inner, values, Vector2(48, 135) * zoom, zoom)


func _sheet_hair() -> void:
	var columns := 4
	var cell := Vector2(560, 300)
	var rows := ceili(float(DATA.hair_styles.size()) / columns)
	var size := Vector2i(int(cell.x) * columns, int(cell.y) * rows + 200)
	var root := _page(size)
	for index in DATA.hair_styles.size():
		var origin := Vector2((index % columns) * cell.x, (index / columns) * cell.y)
		var values := [index % DATA.skin_tones.size(), index, index % DATA.hair_colors.size(), 0, index % 8, 0]
		_add(root, values, origin + Vector2(100, 265), 2.2)
		var back := _add(root, values, origin + Vector2(285, 265), 2.2)
		back.set_facing(VillagerVisual.Facing.BACK)
		var hatted := _add(root, values, origin + Vector2(470, 265), 2.2, [&"farmer", &"fisher", &"healer", &"entertainer"][index % 4])
		hatted.set_winter_layer(index % 3 == 0)
		_label(root, DATA.hair_styles[index], origin + Vector2(16, 6))
	for index in DATA.hair_colors.size():
		_add(root, [2, 1, index, 0, 0, 0], Vector2(100 + index * 185, size.y - 20), 1.5)
	await _capture(root, size, "hair_sheet.png")


func _sheet_accessories() -> void:
	var cell := Vector2(150, 190)
	var size := Vector2i(int(cell.x) * (DATA.accessories.size() + 1) + 110, int(cell.y) * DATA.hair_styles.size() + 40)
	var root := _page(size)
	for column in DATA.accessories.size() + 1:
		_label(root, DATA.accessories[column - 1].id if column > 0 else &"none", Vector2(column * cell.x + 130, 6), 14)
		for row in DATA.hair_styles.size():
			_add(root, [(row * 3 + 1) % 10, row, (row + 1) % 12, row % 9, row % 8, 0, column], Vector2(column * cell.x + 190, 200 + row * cell.y), 1.55)
	for row in DATA.hair_styles.size():
		_label(root, DATA.hair_styles[row], Vector2(8, 110 + row * cell.y), 18)
	await _capture(root, size, "accessories.png")


func _sheet_professions() -> void:
	var size := Vector2i(250 * PROFESSIONS.size() + 40, 1860)
	var root := _page(size)
	for column in PROFESSIONS.size():
		_label(root, PROFESSIONS[column][0], Vector2(70 + column * 250, 8))
		for row in 5:
			var values := [column % DATA.skin_tones.size(), [0, 1, 8, 5, 3, 12, 6, 13, 9, 4, 2, 11, 14][column], column + 2, column % 9, column % 8, column % 10]
			var visual := _add(root, values, Vector2(140 + column * 250, 300 + row * 280), 2.3, PROFESSIONS[column][0])
			visual.set_winter_layer(row >= 2)
			visual.set_facing(VillagerVisual.Facing.BACK if row == 1 or row == 3 else VillagerVisual.Facing.FRONT)
			if row == 4:
				visual.set_winter_layer(false)
				visual.set_tool(PROFESSIONS[column][1])
				visual.pose(&"work", VillagerAnimator.period_of(DATA.work_style_of(PROFESSIONS[column][1])) * 0.65)
		for zoomed in 2:
			var small := _add(root, [3, 0, 0, 0, 0, 0], Vector2(100 + column * 250 + zoomed * 90, 1710), [0.75, 1.0][zoomed], PROFESSIONS[column][0])
			small.set_winter_layer(true)
			_add(root, [3, 0, 0, 0, 0, 0], Vector2(100 + column * 250 + zoomed * 90, 1820), [0.75, 1.0][zoomed], PROFESSIONS[column][0])
	await _capture(root, size, "professions.png")


func _sheet_clothes() -> void:
	var size := Vector2i(250 * DATA.clothes.size() + 40, 620)
	var root := _page(size)
	for index in DATA.clothes.size():
		for row in 2:
			var visual := _add(root, [index, index, index, index, index, index], Vector2(140 + index * 250, 290 + row * 280), 2.3, DATA.clothes[index])
			visual.set_winter_layer(row == 1)
		_label(root, DATA.clothes[index], Vector2(90 + index * 250, 8))
	await _capture(root, size, "clothes.png")


func _sheet_expressions() -> void:
	var cell := Vector2(250, 290)
	var size := Vector2i(int(cell.x) * 6, int(cell.y) * 4 + 40)
	var root := _page(size)
	var names: Array[StringName] = []
	for expression in DATA.expressions:
		if expression.id != &"closed":
			names.append(expression.id)
	names.insert(1, &"blink")
	for index in names.size():
		for row in 2:
			var origin := Vector2((index % 6) * cell.x, ((index / 6) + row * 2) * cell.y)
			var values: Array = STARTERS[0] if row == 0 else STARTERS[2]
			var visual := _add(root, values, origin + Vector2(125, 280), 2.3)
			if names[index] == &"blink":
				visual.set_expression(&"closed")
			else:
				visual.set_expression(names[index])
			_label(root, names[index], origin + Vector2(14, 6))
	await _capture(root, size, "expressions.png")


func _sheet_crowd() -> void:
	var size := Vector2i(1280, 720)
	var root := _page(size, GRASS)
	root.y_sort_enabled = false
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for index in CROWD_SIZE:
		var values := [random.randi() % 10, random.randi() % DATA.hair_styles.size(), random.randi() % 12, random.randi() % 9, random.randi() % 8, random.randi() % 10, random.randi() % 15, random.randi() % 7]
		var at := Vector2(100 + (index % 8) * 154 + random.randf_range(-24, 24), 170 + (index / 8) * 190 + random.randf_range(-20, 20))
		var outfit: StringName = PROFESSIONS[index % 9][0] if index % 3 == 0 else &""
		var visual := _add(root, values, at, 1.0, outfit)
		if index % 7 == 3:
			visual.set_facing(VillagerVisual.Facing.BACK)
		visual.scale = Vector2.ONE * DATA.body_scales[index % DATA.body_scales.size()]
	await _capture(root, size, "crowd_ingame.png")


func _capture(content: Node2D, size: Vector2i, file_name: String) -> void:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.add_child(content)
	add_child(viewport)
	for frame in 4:
		await RenderingServer.frame_post_draw
	var error := viewport.get_texture().get_image().save_png(_output.path_join(file_name))
	print("saved %s (%s)" % [file_name, error_string(error)])
	viewport.queue_free()
	await get_tree().process_frame


func _sheet_eyes_checkpoint() -> void:
	var cell := Vector2(330, 250)
	var tones: Array[int] = [1, 4, 9]
	var eyes := DATA.eye_styles.size()
	var size := Vector2i(int(cell.x) * tones.size() + 900, int(cell.y) * eyes + 420)
	var root := _page(size)
	for column in tones.size():
		_label(root, ["light skin", "medium skin", "darkest skin"][column], Vector2(150 + column * cell.x, 8), 24)
		for row in eyes:
			var values := [tones[column], 0, 2 if column < 2 else 1, row, row % DATA.eye_colors.size(), 0]
			_head(root, values, Vector2(200 + column * cell.x, 190 + row * cell.y), 2.5)
			var at := Vector2(cell.x * tones.size() + 70 + column * 90, 190 + row * cell.y)
			_add(root, values, at, 1.0)
			_add(root, values, at + Vector2(380, 0), 0.75)
	for row in eyes:
		_label(root, DATA.eye_styles[row], Vector2(12, 90 + row * cell.y), 22)
	_label(root, "game size, zoom 1.0 and 0.75", Vector2(cell.x * tones.size() + 40, 8), 24)
	var moods: Array[StringName] = [&"surprised", &"tired", &"sad"]
	for index in moods.size():
		_label(root, moods[index], Vector2(cell.x * tones.size() + 40 + index * 270, size.y - 36), 22)
		var visual := _add(root, [1, 0, 2, 0, index * 2, 0], Vector2(cell.x * tones.size() + 140 + index * 270, size.y - 60), 2.5)
		visual.set_expression(moods[index])
	await _capture(root, size, "eyes_checkpoint.png")


const DETAIL_ROWS := 8
const DETAIL_ROW := 330


func _sheet_hair_detail() -> void:
	for page in ceili(float(DATA.hair_styles.size()) / DETAIL_ROWS):
		var styles := DATA.hair_styles.slice(page * DETAIL_ROWS, (page + 1) * DETAIL_ROWS)
		var size := Vector2i(1700, DETAIL_ROW * styles.size() + 40)
		var root := _page(size)
		var titles := ["front", "back", "hat", "game 1.0 / 0.75", "silhouette front", "silhouette back"]
		var columns: Array[float] = [160, 450, 740, 990, 1230, 1520]
		for column in titles.size():
			_label(root, titles[column], Vector2(columns[column] - 80, 6), 22)
		for row in styles.size():
			var index := DATA.hair_styles.find(styles[row])
			var y := 340.0 + row * DETAIL_ROW
			var values := [(index * 3 + 1) % 10, index, (index * 5 + 3) % 12, index % 9, (index * 3) % 8, 0]
			_add(root, values, Vector2(columns[0], y), 2.6)
			_add(root, values, Vector2(columns[1], y), 2.6).set_facing(VillagerVisual.Facing.BACK)
			_add(root, values, Vector2(columns[2], y), 2.6, PROFESSIONS[index % PROFESSIONS.size()][0])
			_add(root, values, Vector2(columns[3] - 55, y), 1.0)
			_add(root, values, Vector2(columns[3] + 55, y), 0.75)
			for side in 2:
				var shadow := _add(root, values, Vector2(columns[4 + side], y), 2.6)
				if side == 1:
					shadow.set_facing(VillagerVisual.Facing.BACK)
				shadow.modulate = Color.BLACK
			_label(root, styles[row], Vector2(10, y - 30), 24)
		await _capture(root, size, "hair_detail_%d.png" % (page + 1))


func _sheet_readability() -> void:
	var rows: Array[Array] = [
		[&"neutral", 0, 0], [&"neutral", 2, 0], [&"neutral", 4, 0], [&"closed", 1, 0], [&"happy", 0, 0],
		[&"sleeping", 0, 0], [&"cold", 0, 0], [&"surprised", 0, 0], [&"neutral", 0, 1], [&"neutral", 3, 10],
	]
	var cell := Vector2(190, 200)
	var size := Vector2i(int(cell.x) * DATA.skin_tones.size() + 120, int(cell.y) * rows.size() + 520)
	var root := _page(size)
	for column in DATA.skin_tones.size():
		_label(root, str(column), Vector2(200 + column * cell.x, 4))
		for row in rows.size():
			var values := [column, 0, 0, 0, 0, rows[row][1], rows[row][2]]
			_head(root, values, Vector2(215 + column * cell.x, 170 + row * cell.y), 2.0).set_expression(rows[row][0])
		for row in 3:
			var values := [column, 0, 0, 0, 0, row * 2, [0, 1, 10][row]]
			var at := Vector2(180 + column * cell.x, int(cell.y) * rows.size() + 200 + row * 130)
			_add(root, values, at, 1.0)
			_add(root, values, at + Vector2(80, 0), 0.75).set_expression([&"neutral", &"closed", &"happy"][row])
	for row in rows.size():
		_label(root, rows[row][0], Vector2(8, 120 + row * cell.y), 16)
	await _capture(root, size, "readability.png")


func _sheet_styles() -> void:
	var services: Array[StringName] = [&"vision", &"grooming", &"fashion"]
	var cell := Vector2(150, 250)
	var columns := 17
	var size := Vector2i(int(cell.x) * columns + 140, int(cell.y) * (services.size() + 2) + 40)
	var root := _page(size)
	for row in 2:
		_label(root, "new", Vector2(10, 110 + row * cell.y), 22)
		for column in columns:
			var empty: Dictionary[StringName, int] = {}
			var seed_value := row * columns + column + 1
			var visual := _add(root, [], Vector2(200 + column * cell.x, 220 + row * cell.y), 1.8)
			visual.set_look(DATA.look_of(empty, seed_value))
			visual.set_outfit(DATA.clothes_of(empty, seed_value))
	for row in services.size():
		_label(root, services[row], Vector2(10, 110 + (row + 2) * cell.y), 22)
		var items := DATA.styles.items_of(services[row], 3)
		for column in items.size():
			var item := items[column]
			var values := [3, 1, 0, 0, 0, 0, 0, 0]
			var slot: int = {&"hair": 1, &"hair_color": 2, &"accessory": 6, &"clothes": 7}[item.key]
			values[slot] = item.index
			var at := Vector2(200 + column * cell.x, 220 + (row + 2) * cell.y)
			_add(root, values, at, 1.8)
			_label(root, "%s %d" % [item.id, item.rarity], at + Vector2(-70, 6), 12)
	await _capture(root, size, "styles.png")


func _sheet_max_zoom() -> void:
	var size := Vector2i(1500, 480)
	var root := _page(size, GRASS)
	for index in 5:
		var values := [index * 2, [1, 5, 8, 11, 13][index], index + 3, index, index, index, [0, 1, 6, 10, 0][index]]
		var visual := _add(root, values, Vector2(150 + index * 300, 440), 3.0, PROFESSIONS[index + 1][0] if index % 2 == 1 else &"")
		visual.set_winter_layer(index == 3)
	await _capture(root, size, "max_zoom.png")


const FRAMES := 6
const LOADS: Array[StringName] = [&"crate", &"sack", &"basket", &"log", &"fish", &"planks", &"stone"]
const BED_HALF_WIDTH := 16.0


func _sheet_walk() -> void:
	var size := Vector2i(190 * 8 + 120, 1180)
	var root := _page(size)
	var styles: Array[int] = [5, 2, 3, 6]
	for row in 4:
		_label(root, DATA.hair_styles[styles[row]], Vector2(8, 120 + row * 280), 18)
		for column in 8:
			var visual := _add(root, [row * 2 + 1, styles[row], row + 3, row, row, 0], Vector2(180 + column * 190, 280 + row * 280), 2.0)
			if row == 3:
				visual.set_facing(VillagerVisual.Facing.BACK)
			visual.pose(&"walk", VillagerAnimator.WALK_PERIOD * column / 8.0)
	await _capture(root, size, "walk.png")


func _sheet_idle() -> void:
	var size := Vector2i(190 * FRAMES + 120, 280 * VillagerAnimator.IDLE_VARIANTS + 40)
	var root := _page(size)
	for row in VillagerAnimator.IDLE_VARIANTS:
		_label(root, "variant %d" % row, Vector2(8, 120 + row * 280), 18)
		for column in FRAMES:
			var visual := _add(root, [2, 1, 3, 0, 0, 0], Vector2(200 + column * 190, 280 + row * 280), 2.0)
			var cycle := 0
			while posmod(cycle * 7 + visual._variety, VillagerAnimator.IDLE_VARIANTS) != row:
				cycle += 1
			visual.pose(&"idle", cycle * VillagerAnimator.IDLE_CYCLE + VillagerAnimator.IDLE_START + VillagerAnimator.IDLE_LENGTH * (column + 0.5) / FRAMES)
	await _capture(root, size, "idle.png")


func _sheet_loads() -> void:
	var size := Vector2i(220 * LOADS.size() + 40, 1180)
	var root := _page(size)
	for column in LOADS.size():
		_label(root, LOADS[column], Vector2(90 + column * 220, 8))
		for row in 3:
			var visual := _add(root, [column, 1, column, 0, 0, 0], Vector2(140 + column * 220, 300 + row * 280), 2.3)
			visual.set_load(LOADS[column])
			if row == 1:
				visual.set_facing(VillagerVisual.Facing.BACK)
			visual.pose(&"carry", VillagerAnimator.WALK_PERIOD * [0.0, 0.25, 0.25][row])
			if row == 2:
				visual.set_winter_layer(true)
		for zoomed in 2:
			var small := _add(root, [column, 1, column, 0, 0, 0], Vector2(110 + column * 220 + zoomed * 80, 1140), [0.75, 1.0][zoomed])
			small.set_load(LOADS[column])
	await _capture(root, size, "loads.png")


func _sheet_work(facing: VillagerVisual.Facing, file_name: String) -> void:
	var size := Vector2i(200 * FRAMES + 180, 250 * PROFESSIONS.size() + 40)
	var root := _page(size)
	for row in PROFESSIONS.size():
		var style := DATA.work_style_of(PROFESSIONS[row][1])
		_label(root, "%s\n%s" % [PROFESSIONS[row][0], style], Vector2(8, 110 + row * 250), 18)
		for column in FRAMES:
			var visual := _add(root, [row % 10, 1, (row + 2) % 7, 0, 0, 0], Vector2(260 + column * 200, 250 + row * 250), 1.9, PROFESSIONS[row][0])
			visual.set_facing(facing)
			visual.set_tool(PROFESSIONS[row][1])
			visual.pose(&"work", VillagerAnimator.period_of(style) * (column + 0.4) / FRAMES)
	await _capture(root, size, file_name)


func _sheet_work_front() -> void:
	await _sheet_work(VillagerVisual.Facing.FRONT, "work_front.png")


func _sheet_work_back() -> void:
	await _sheet_work(VillagerVisual.Facing.BACK, "work_back.png")


func _bed(root: Node2D, pillow: Vector2, feet: Vector2, zoom: float) -> void:
	var axis := GridProjection.grid_to_screen(feet).normalized()
	var across := Vector2(-axis.x, axis.y)
	var parts: Array = [[-15.0, 56.0, 1.0, Color("#8e5d3e")], [-13.0, 54.0, 0.85, Color("#fff3dc")], [-11.0, 9.0, 0.65, Color.WHITE]]
	for part: Array in parts:
		var polygon := Polygon2D.new()
		polygon.color = part[3]
		var width: float = BED_HALF_WIDTH * part[2]
		polygon.polygon = PackedVector2Array([
			pillow + (axis * part[0] - across * width) * zoom, pillow + (axis * part[1] - across * width) * zoom,
			pillow + (axis * part[1] + across * width) * zoom, pillow + (axis * part[0] + across * width) * zoom,
		])
		root.add_child(polygon)


func _sheet_rest() -> void:
	var size := Vector2i(1800, 1000)
	var root := _page(size)
	var styles: Array[int] = [0, 3, 10, 5]
	for column in 4:
		var feet := Vector2(0, 1) if column % 2 == 0 else Vector2(1, 0)
		for row in 2:
			var zoom: float = [3.6, 1.4][row]
			var at := Vector2(260 + column * 420, [220.0, 500.0][row])
			_bed(root, at, feet, zoom)
			var visual := _add(root, [column * 3, styles[column], column + 1, column, 0, 0, [0, 1, 0, 3][column]], at, zoom * 0.7)
			visual.lie_down(feet, [Color("#8fb8d8"), Color("#e8a0a8"), Color("#a8cf8e"), Color("#c3a6e0")][column])
			visual.pose(&"sleep", 0.5)
	for column in 6:
		var visual := _add(root, [column, column * 2, column, 0, 0, 0], Vector2(180 + column * 280, 900), 2.3, PROFESSIONS[column][0] if column > 2 else &"")
		visual.set_winter_layer(column == 5)
		visual.pose(&"sit", column * 0.7)
	await _capture(root, size, "rest.png")


func _sheet_scale() -> void:
	var size := Vector2i(1280, 520)
	var root := _page(size, GRASS)
	for row in 2:
		var scale_value: float = [1.0, 0.7][row]
		var y := 210.0 + row * 240
		_label(root, "villager_scale %.1f, door 98 px" % scale_value, Vector2(10, y - 190), 18)
		var door := Polygon2D.new()
		door.color = Color("#80503a")
		door.polygon = PackedVector2Array([Vector2(40, y), Vector2(40, y - 98), Vector2(96, y - 98), Vector2(96, y)])
		root.add_child(door)
		for index in 11:
			var outfit: StringName = PROFESSIONS[index][0] if index % 2 == 0 else &""
			var values := [index % 10, (index * 5) % 16, index % 12, index % 9, index % 8, index % 10, [0, 1, 0, 10, 3][index % 5]]
			var visual := _add(root, values, Vector2(150 + index * 100, y), scale_value, outfit)
			visual.set_winter_layer(index > 8)
	await _capture(root, size, "scale.png")


const FAR_ZOOMS: Array[float] = [0.156, 0.3, 0.5]
const FAR_SCALE := 0.7


func _sheet_far() -> void:
	var size := Vector2i(720, 300)
	var root := _page(size, GRASS)
	for row in FAR_ZOOMS.size():
		var zoom := FAR_ZOOMS[row]
		_label(root, str(zoom), Vector2(4, 40 + row * 90), 14)
		for index in 24:
			var values := [index % 10, (index * 5) % 16, (index * 7) % 12, index % 9, index % 8, index % 10, [0, 0, 1, 10][index % 4], index % 7]
			var outfit: StringName = PROFESSIONS[index % PROFESSIONS.size()][0] if index % 3 == 0 else &""
			var visual := _add(root, values, Vector2(70 + index * 27, 80 + row * 95), FAR_SCALE * zoom, outfit)
			visual.set_winter_layer(index >= 18)
	await _capture(root, size, "far_zoom.png")
