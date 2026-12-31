class_name VillagerPartLibrary
extends RefCounted

enum Mode { COLOR, FROST, LUMA, HAIR, CAPPED_HAIR }

const TINT_SLOTS := 256
const PADDING := 0
const ALIGNMENT := 4
const LUMINANCE_PARTS: Array[String] = ["/hair/", "/brows/", "_iris.svg", "_accent.svg"]
const SHADER: Shader = preload("res://src/presentation/villagers/villager.gdshader")


class Part extends RefCounted:
	var offset := Vector2.ZERO
	var full_size := Vector2i.ZERO
	var region := Rect2()
	var is_luminance := false
	var view: AtlasTexture


static var _parts: Dictionary[String, Part] = {}
static var _color := VillagerAtlas.new(Image.FORMAT_RGBA8)
static var _luma := VillagerAtlas.new(Image.FORMAT_LA8)
static var _material: ShaderMaterial
static var _tints: Dictionary[Color, int] = {}
static var _tint_image := Image.create_empty(TINT_SLOTS, 1, false, Image.FORMAT_RGBA8)
static var _tint_texture: ImageTexture
static var _is_tint_stale := false


static func fetch(path: String) -> Part:
	var part: Part = _parts.get(path)
	if part == null:
		part = _load_part(path)
		_parts[path] = part
	return part


static func sheet() -> Texture2D:
	return _color.texture


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		tint_of(Color.WHITE)
		_tint_texture = ImageTexture.create_from_image(_tint_image)
		_material.set_shader_parameter(&"tints", _tint_texture)
		if not RenderingServer.frame_pre_draw.is_connected(flush):
			RenderingServer.frame_pre_draw.connect(flush)
	return _material


static func tint_of(color: Color) -> int:
	if _tints.has(color):
		return _tints[color]
	if _tints.size() >= TINT_SLOTS:
		push_warning("Villager tint slots are full")
		return 0
	var slot := _tints.size()
	_tints[color] = slot
	_tint_image.set_pixel(slot, 0, color)
	_is_tint_stale = true
	return slot


static func region_of(part: Part, mode: Mode, tint: Color = Color.WHITE) -> Rect2:
	var page := mode + Mode.size() * tint_of(tint)
	return Rect2(part.region.position + Vector2(page * VillagerAtlas.WIDTH, 0.0), part.region.size)


static func flush() -> void:
	if _is_tint_stale and _tint_texture != null:
		_is_tint_stale = false
		_tint_texture.update(_tint_image)
	var color_changed := _color.upload()
	var luma_changed := _luma.upload()
	if not color_changed and not luma_changed:
		return
	material().set_shader_parameter(&"luma_page", _luma.texture)
	material().set_shader_parameter(&"luma_ratio", _color.size() / _luma.size())


static func clear() -> void:
	_parts.clear()
	_color = VillagerAtlas.new(Image.FORMAT_RGBA8)
	_luma = VillagerAtlas.new(Image.FORMAT_LA8)


static func cropped_bytes() -> int:
	return _color.bytes() + _luma.bytes()


static func uncropped_bytes() -> int:
	var bytes := 0
	for path in _parts:
		bytes += _mipmapped_bytes(_parts[path].full_size)
	return bytes


static func _mipmapped_bytes(size: Vector2i) -> int:
	return size.x * size.y * 16 / 3


static func _load_part(path: String) -> Part:
	var part := Part.new()
	if not ResourceLoader.exists(path):
		return part
	var source := ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if source == null:
		return part
	part.full_size = Vector2i(source.get_size())
	var image := source.get_image()
	if image == null or image.is_empty():
		return part
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	var used := image.get_used_rect()
	if not used.has_area():
		return part
	var from := (used.position - Vector2i.ONE * PADDING).snappedi(ALIGNMENT)
	if from.x > used.position.x - PADDING:
		from.x -= ALIGNMENT
	if from.y > used.position.y - PADDING:
		from.y -= ALIGNMENT
	var to := (used.end + Vector2i.ONE * (PADDING + ALIGNMENT / 2)).snappedi(ALIGNMENT)
	var region := Rect2i(from, to - from).intersection(Rect2i(Vector2i.ZERO, part.full_size))
	var cropped := image.get_region(region)
	part.is_luminance = _is_luminance_part(path)
	cropped.convert(Image.FORMAT_LA8 if part.is_luminance else Image.FORMAT_RGBA8)
	cropped.generate_mipmaps()
	var page := _luma if part.is_luminance else _color
	var position := page.add(cropped)
	part.offset = Vector2(region.position)
	part.region = Rect2(position, region.size)
	part.view = AtlasTexture.new()
	part.view.atlas = page.texture
	part.view.region = part.region
	return part


static func _is_luminance_part(path: String) -> bool:
	for marker in LUMINANCE_PARTS:
		if path.contains(marker):
			return true
	return false
