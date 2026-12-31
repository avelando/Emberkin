extends TestCase

const DATA: VillagerAppearance = preload("res://src/presentation/villagers/villager_appearance.tres")
const VISUAL_SCENE := preload("res://src/presentation/villagers/villager_visual.tscn")
const ART := "res://assets/characters/"
const VIEWS: Array[String] = ["front", "back"]
const BODY_PARTS: Array[String] = ["arm_near", "arm_far", "leg_near", "leg_far", "torso"]
const PROFESSION_OUTFITS: Array[StringName] = [&"farmer", &"lumberjack", &"builder", &"tailor", &"fisher", &"healer", &"entertainer", &"carpenter", &"miner", &"herder", &"optometrist", &"hairdresser", &"stylist"]
const PROFESSION_TOOLS: Array[StringName] = [&"hoe", &"axe", &"hammer", &"needle", &"rod", &"herbs", &"lute", &"saw", &"pickaxe", &"crook", &"lens", &"comb", &"hanger"]
const MOODS: Array[StringName] = [&"neutral", &"closed", &"happy", &"sad", &"tired", &"hungry", &"cold", &"surprised", &"sleeping", &"effort"]
const UNBOUNDED_KEYS: Array[StringName] = [&"body", &"skin", &"hair", &"hair_color", &"eyes", &"eye_color", &"mouth", &"accessory", &"clothes"]

var _visual: VillagerVisual


func after_each() -> void:
	if _visual != null:
		_visual.free()
		_visual = null


func test_every_feature_offers_enough_variety() -> void:
	assert_true(DATA.skin_tones.size() >= 8, "skin tones")
	assert_true(DATA.eye_styles.size() >= 8, "eye shapes")
	assert_true(DATA.mouth_styles.size() >= 8, "mouths")
	assert_true(DATA.hair_styles.size() >= 12, "hair styles")
	assert_true(DATA.accessories.size() >= 10, "accessories")
	assert_true(DATA.hair_colors.size() >= 8, "hair colours")
	assert_true(DATA.clothes.size() >= 4, "everyday clothes")


func test_every_variant_has_art() -> void:
	var missing: PackedStringArray = []
	for view in VIEWS:
		for style in DATA.hair_styles:
			_expect(missing, "%s/hair/%s_front" % [view, style])
		for outfit: StringName in DATA.clothes + PROFESSION_OUTFITS + [&"winter"]:
			for part in BODY_PARTS:
				if outfit == &"winter" and part.begins_with("leg"):
					continue
				_expect(missing, "outfits/%s/%s/%s" % [outfit, view, part])
	for eyes in DATA.eye_styles:
		_expect(missing, "faces/eyes/%s_iris" % eyes)
		_expect(missing, "faces/eyes/%s_lines" % eyes)
		_expect(missing, "faces/eyes/%s_accent" % eyes)
	for mouth in DATA.mouth_styles:
		_expect(missing, "faces/mouths/%s" % mouth)
		_expect(missing, "faces/mouths/%s_accent" % mouth)
	for accessory in DATA.accessories:
		_expect(missing, "front/accessories/%s" % accessory.id)
	for expression in DATA.expressions:
		if expression.eyes != &"":
			_expect(missing, "faces/eyes/%s_lines" % expression.eyes)
		if expression.mouth != &"":
			_expect(missing, "faces/mouths/%s" % expression.mouth)
		if expression.brows != &"":
			_expect(missing, "faces/brows/%s" % expression.brows)
		if expression.effect != &"":
			_expect(missing, "faces/effects/%s" % expression.effect)
		_expect(missing, "faces/blush/%s" % expression.blush)
	for tool_id in PROFESSION_TOOLS:
		_expect(missing, "tools/%s" % DATA.tool_art_of(tool_id))
	assert_equal(missing, PackedStringArray(), "art files")


func test_every_mood_is_defined() -> void:
	for mood in MOODS:
		assert_true(DATA.expression_of(mood) != null, "expression %s" % mood)


func test_any_index_resolves_to_a_variant() -> void:
	for index: int in [-999, -1, 0, 7, 100000]:
		var appearance: Dictionary[StringName, int] = {}
		for key in UNBOUNDED_KEYS:
			appearance[key] = index
		var look := DATA.look_of(appearance)
		assert_true(DATA.skin_tones.has(look.skin), "skin %d" % index)
		assert_true(DATA.hair_styles.has(look.hair_style), "hair %d" % index)
		assert_true(DATA.hair_colors.has(look.hair_color), "hair colour %d" % index)
		assert_true(DATA.eye_styles.has(look.eyes), "eyes %d" % index)
		assert_true(DATA.eye_colors.has(look.eye_color), "eye colour %d" % index)
		assert_true(DATA.mouth_styles.has(look.mouth), "mouth %d" % index)
		assert_true(DATA.clothes.has(DATA.clothes_of(appearance)), "clothes %d" % index)
		assert_true(DATA.body_scale_of(appearance) > 0.0, "body %d" % index)


func test_missing_keys_are_filled_the_same_way_every_time() -> void:
	var appearance: Dictionary[StringName, int] = {}
	var eyes := {}
	for seed_value in range(1, 60):
		var first := DATA.look_of(appearance, seed_value)
		assert_true(first.matches(DATA.look_of(appearance, seed_value)), "stable for %d" % seed_value)
		assert_true(first.accessory == null, "no accessory unless chosen")
		eyes[first.eyes] = true
	assert_true(eyes.size() > 4, "old villagers still differ from each other")


func test_accessory_zero_means_none_and_rules_exclude_hair() -> void:
	assert_true(DATA.accessory_of({&"accessory": 0}) == null, "index zero")
	for index in DATA.accessories.size():
		var accessory := DATA.accessories[index]
		for hair in DATA.hair_styles.size():
			var picked := DATA.accessory_of({&"accessory": index + 1, &"hair": hair})
			assert_equal(picked == null, accessory.excluded_hair.has(DATA.hair_styles[hair]), "%s with %s" % [accessory.id, DATA.hair_styles[hair]])


func test_hats_hide_head_accessories_and_tall_hair() -> void:
	_visual = VISUAL_SCENE.instantiate()
	for style in DATA.hair_styles.size():
		for index in DATA.accessories.size():
			var accessory := DATA.accessories[index]
			if accessory.slot != &"head":
				continue
			_visual.set_look(DATA.look_of({&"hair": style, &"accessory": index + 1}))
			_visual.set_outfit(&"farmer")
			assert_true(_visual.is_hat_shown(), "farmer hat")
			assert_true(_visual.get_part_texture(&"accessory") == null, "%s under a hat" % accessory.id)
			assert_true(_visual.get_part_texture(&"hair_top") == null, "%s pokes through" % DATA.hair_styles[style])


func test_carpenter_and_miner_keep_their_headgear_in_winter() -> void:
	_visual = VISUAL_SCENE.instantiate()
	_visual.set_winter_layer(true)
	_visual.set_outfit(&"everyday")
	var shared := _visual.get_part_texture(&"hat")
	for outfit: StringName in [&"carpenter", &"miner"]:
		_visual.set_outfit(outfit)
		var winter := _visual.get_part_texture(&"hat")
		assert_true(winter != null and winter != shared, "%s winter headgear" % outfit)


func test_neck_accessories_give_way_to_the_scarf() -> void:
	_visual = VISUAL_SCENE.instantiate()
	var index := 0
	while DATA.accessories[index].slot != &"neck":
		index += 1
	_visual.set_look(DATA.look_of({&"accessory": index + 1}))
	_visual.set_outfit(&"everyday")
	assert_true(_visual.get_part_texture(&"neck_accessory") != null, "shown")
	_visual.set_winter_layer(true)
	assert_true(_visual.get_part_texture(&"neck_accessory") == null, "hidden by the scarf")


func test_blinking_closes_only_the_villagers_own_eyes() -> void:
	_visual = VISUAL_SCENE.instantiate()
	_visual.set_look(DATA.look_of({&"eyes": 1}))
	_visual.playing = true
	_visual.set_phase(0.1)
	var open := _visual.get_part_texture(&"eye_iris")
	_visual.set_phase(VillagerVisual.BLINK_PERIOD - VillagerVisual.BLINK_LENGTH * 0.5)
	assert_true(open != null, "open eyes have an iris")
	assert_true(_visual.get_part_texture(&"eye_iris") == null, "blink")


func test_face_accents_appear_only_where_the_skin_needs_them() -> void:
	var lightest := DATA.skin_tones[0]
	var darkest := DATA.skin_tones[DATA.skin_tones.size() - 1]
	assert_equal(DATA.lip_accent_of(lightest).a, 0.0, "lightest skin")
	assert_equal(DATA.lip_accent_of(darkest).a, 1.0, "darkest lips")
	assert_equal(DATA.lid_accent_of(darkest).a, 1.0, "darkest lids")
	assert_true(DATA.lid_accent_of(darkest).get_luminance() > darkest.get_luminance(), "lid accent is lighter")


func test_each_profession_wears_its_own_winter_colours_and_summer_headwear() -> void:
	var seen: Array[Color] = []
	for outfit in PROFESSION_OUTFITS:
		assert_true(DATA.winter_coats.has(outfit) and DATA.winter_scarves.has(outfit) and DATA.winter_hats.has(outfit), "winter %s" % outfit)
		assert_true(not seen.has(DATA.winter_coat_of(outfit)), "coat of %s is unique" % outfit)
		seen.append(DATA.winter_coat_of(outfit))
		if outfit != &"tailor":
			assert_true(ResourceLoader.exists(ART + "outfits/%s/front/hat.svg" % outfit), "hat %s" % outfit)


func test_hats_cut_the_hair_instead_of_loading_more_art() -> void:
	_visual = VISUAL_SCENE.instantiate() as VillagerVisual
	_visual.set_look(DATA.look_of({&"hair": 3}))
	var bare := _visual.get_part_texture(&"hair_front")
	_visual.set_outfit(&"farmer")
	assert_true(_visual.is_hat_shown(), "hat")
	assert_equal(_visual.get_part_texture(&"hair_front"), bare, "one hair texture")
	assert_equal(bare.get_image().get_format(), Image.FORMAT_LA8, "hair is stored as luminance")


func test_no_character_art_reaches_the_canvas_edge() -> void:
	var paths := _art_paths(ART)
	var clipped: PackedStringArray = []
	for path in paths:
		var image := (load(path) as Texture2D).get_image()
		var used := image.get_used_rect()
		if used.position.x <= 0 or used.position.y <= 0 or used.end.x >= image.get_width() or used.end.y >= image.get_height():
			clipped.append(path)
	assert_true(paths.size() > BODY_PARTS.size(), "art files were found")
	assert_equal(clipped, PackedStringArray(), "clipped art")


func test_every_variant_is_either_basic_or_earned_once() -> void:
	var counts := {
		&"clothes": DATA.clothes.size(),
		&"hair": DATA.hair_styles.size(),
		&"hair_color": DATA.hair_colors.size(),
		&"accessory": DATA.accessories.size() + 1,
	}
	var owners := {}
	var ids := {}
	for item in DATA.styles.earned:
		assert_true(counts.has(item.key) and item.index >= 0 and item.index < counts[item.key], "range %s" % item.id)
		assert_true([&"vision", &"grooming", &"fashion"].has(item.service), "service %s" % item.id)
		assert_true(item.rarity >= 1 and item.rarity <= 3, "rarity %s" % item.id)
		assert_true(not ids.has(item.id), "unique %s" % item.id)
		ids[item.id] = true
		owners["%s:%d" % [item.key, item.index]] = owners.get("%s:%d" % [item.key, item.index], 0) + 1
	for key: StringName in counts:
		for index: int in counts[key]:
			var earned: int = owners.get("%s:%d" % [key, index], 0)
			assert_equal(earned, 0 if DATA.styles.basic_of(key).has(index) else 1, "%s %d" % [key, index])
	assert_equal(DATA.styles.basic_of(&"clothes").size(), 3, "three simple outfits")
	assert_equal(DATA.styles.basic_of(&"accessory"), PackedInt32Array([0]), "no accessory")


func test_villagers_without_choices_wear_only_basic_items() -> void:
	for seed_value in range(1, 200):
		var empty: Dictionary[StringName, int] = {}
		var look := DATA.look_of(empty, seed_value)
		assert_true(DATA.styles.is_basic(&"hair", DATA.hair_styles.find(look.hair_style)), "hair %d" % seed_value)
		assert_true(DATA.styles.is_basic(&"hair_color", DATA.hair_colors.find(look.hair_color)), "colour %d" % seed_value)
		assert_true(DATA.styles.is_basic(&"clothes", DATA.clothes.find(DATA.clothes_of(empty, seed_value))), "clothes %d" % seed_value)


func test_profession_headwear_follows_the_flag() -> void:
	_visual = VISUAL_SCENE.instantiate() as VillagerVisual
	_visual.set_outfit(&"farmer")
	_visual.set_profession_headwear(false)
	assert_true(not _visual.is_hat_shown(), "no hat before the workplace grows")
	_visual.set_profession_headwear(true)
	assert_true(_visual.is_hat_shown(), "hat")
	_visual.set_winter_layer(true)
	_visual.set_outfit(&"miner")
	var helmet := _visual.get_part_texture(&"hat")
	_visual.set_profession_headwear(false)
	assert_true(_visual.is_hat_shown() and _visual.get_part_texture(&"hat") != helmet, "plain warm hat")


func test_every_everyday_outfit_has_its_own_winter_coat() -> void:
	var seen: Array[Color] = []
	for outfit in DATA.clothes:
		assert_true(not seen.has(DATA.winter_coat_of(outfit)), "coat of %s is unique" % outfit)
		seen.append(DATA.winter_coat_of(outfit))


func test_both_atlas_pages_keep_mipmaps_for_the_island_view() -> void:
	var hair := VillagerPartLibrary.fetch(ART + "front/hair/bob_front.svg")
	var torso := VillagerPartLibrary.fetch(ART + "front/torso.svg")
	VillagerPartLibrary.flush()
	for part: VillagerPartLibrary.Part in [hair, torso]:
		assert_true(part.view.atlas.get_image().has_mipmaps(), "atlas mipmaps")


func test_every_sprite_shares_one_texture_and_material_so_crowds_batch() -> void:
	_visual = VISUAL_SCENE.instantiate() as VillagerVisual
	_visual.set_look(DATA.look_of({&"hair": 3, &"accessory": 1, &"skin": 9}))
	_visual.set_outfit(&"miner")
	_visual.set_winter_layer(true)
	_visual.set_tool(&"pickaxe")
	_visual.set_load(&"crate")
	for sprite: Sprite2D in _visual.find_children("*", "Sprite2D", true, false):
		if sprite.texture == null:
			continue
		assert_equal(sprite.texture, VillagerPartLibrary.sheet(), "one atlas")
		assert_equal(sprite.material, VillagerPartLibrary.material(), "one material")
		assert_equal(sprite.self_modulate, Color.WHITE, "tint travels in the region")


func test_each_tool_has_its_own_work_loop() -> void:
	var styles := {}
	for tool_id in PROFESSION_TOOLS:
		var style := DATA.work_style_of(DATA.tool_art_of(tool_id))
		assert_true(VillagerAnimator.WORK_PERIODS.has(style), "loop for %s" % tool_id)
		styles[style] = true
	assert_equal(styles.size(), PROFESSION_TOOLS.size(), "distinct loops")


func test_work_loops_move_seen_from_front_and_back() -> void:
	var first := VillagerPose.new()
	var other := VillagerPose.new()
	for style: StringName in VillagerAnimator.WORK_PERIODS:
		for direction: float in [1.0, -1.0]:
			var moved := 0.0
			first.reset(0.0)
			VillagerAnimator.work(first, style, 0.0, direction)
			for step in range(1, 12):
				other.reset(0.0)
				VillagerAnimator.work(other, style, VillagerAnimator.period_of(style) * step / 12.0, direction)
				moved = maxf(moved, absf(other.arm_near - first.arm_near) + absf(other.arm_far - first.arm_far))
			assert_true(moved > 8.0, "%s moves" % style)


func test_every_load_is_held_with_both_hands_in_front_of_the_body() -> void:
	_visual = VISUAL_SCENE.instantiate() as VillagerVisual
	for load_id: StringName in [&"crate", &"sack", &"basket", &"log", &"fish", &"planks", &"stone"]:
		_visual.set_load(load_id)
		_visual.pose(&"carry", 0.1)
		assert_true(_visual.get_carried() != null, "%s art" % load_id)
		var carry: int = _visual._carry_joint.get_index()
		assert_true(carry > _visual._torso_joint.get_index(), "%s over the body" % load_id)
		assert_true(carry < _visual._arm_near_joint.get_index() and carry < _visual._arm_far_joint.get_index(), "%s under both hands" % load_id)
	_visual.set_load(&"")
	assert_true(_visual.get_carried() == null, "put down")


func test_lying_down_shows_a_covered_sleeper_and_getting_up_restores_the_body() -> void:
	_visual = VISUAL_SCENE.instantiate() as VillagerVisual
	_visual.set_outfit(&"farmer")
	_visual.lie_down(Vector2(1, 0))
	assert_true(_visual.get_part_texture(&"blanket") != null, "blanket")
	assert_true(not _visual.is_hat_shown(), "hat off in bed")
	assert_true(not _visual._torso_joint.visible, "body under the blanket")
	_visual.pose(&"walk", 0.1)
	assert_true(_visual._torso_joint.visible and _visual.is_hat_shown(), "up again")
	assert_equal(_visual._rig.scale.abs(), Vector2.ONE, "full size again")
	assert_true(not _visual._joints[&"bed"].visible, "no blanket")


func _art_paths(folder: String) -> PackedStringArray:
	var paths: PackedStringArray = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".svg"):
			paths.append(folder.path_join(file))
	for child in DirAccess.get_directories_at(folder):
		paths.append_array(_art_paths(folder.path_join(child)))
	return paths


func _expect(missing: PackedStringArray, path: String) -> void:
	if not ResourceLoader.exists(ART + path + ".svg"):
		missing.append(path)
