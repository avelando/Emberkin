class_name VillagerPartLibrary
extends RefCounted

const PADDING := 6
const ALIGNMENT := 4
const LUMINANCE_PARTS: Array[String] = ["/hair/", "/brows/", "_iris.svg", "_accent.svg"]


class Part extends RefCounted:
	var texture: Texture2D
	var offset := Vector2.ZERO
	var full_size := Vector2i.ZERO
	var bytes := 0


static var _parts: Dictionary[String, Part] = {}


static func fetch(path: String) -> Part:
	var part: Part = _parts.get(path)
	if part == null:
		part = _load_part(path)
		_parts[path] = part
	return part


static func clear() -> void:
	_parts.clear()


static func cropped_bytes() -> int:
	var bytes := 0
	for path in _parts:
		bytes += _parts[path].bytes
	return bytes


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
	part.texture = source
	part.bytes = _mipmapped_bytes(part.full_size)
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
	var to := (used.end + Vector2i.ONE * (PADDING + ALIGNMENT)).snappedi(ALIGNMENT)
	var region := Rect2i(from, to - from).intersection(Rect2i(Vector2i.ZERO, part.full_size))
	var cropped := image.get_region(region)
	if _is_luminance_part(path):
		cropped.convert(Image.FORMAT_LA8)
	cropped.generate_mipmaps()
	part.bytes = cropped.get_data().size()
	part.texture = ImageTexture.create_from_image(cropped)
	part.offset = Vector2(region.position)
	return part


static func _is_luminance_part(path: String) -> bool:
	for marker in LUMINANCE_PARTS:
		if path.contains(marker):
			return true
	return false
