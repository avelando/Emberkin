class_name VillagerAtlas
extends RefCounted

const WIDTH := 1024
const CELL := 4
const GUTTER := 4
const UNBOUNDED := 1 << 20
const HEIGHT_STEP := 16

var texture := ImageTexture.new()

var _format: Image.Format
var _levels: Array[Image] = []
var _height := 0
var _free: Array[Rect2i] = [Rect2i(0, 0, WIDTH, UNBOUNDED)]
var _placed: Dictionary[int, Vector2i] = {}
var _is_stale := false


func _init(format: Image.Format) -> void:
	_format = format


func add(image: Image) -> Vector2i:
	var data := image.get_data()
	var key := hash([image.get_size(), data])
	if _placed.has(key):
		return _placed[key]
	var position := _reserve((image.get_size() + Vector2i.ONE * (GUTTER + CELL - 1)) / CELL * CELL)
	_placed[key] = position
	_grow(position.y + image.get_height())
	for level in mini(_levels.size(), image.get_mipmap_count() + 1):
		var size := Vector2i(maxi(image.get_width() >> level, 1), maxi(image.get_height() >> level, 1))
		var from := image.get_mipmap_offset(level)
		var to := image.get_mipmap_offset(level + 1) if level < image.get_mipmap_count() else data.size()
		var part := Image.create_from_data(size.x, size.y, false, _format, data.slice(from, to))
		_levels[level].blit_rect(part, Rect2i(Vector2i.ZERO, size), Vector2i(position.x >> level, position.y >> level))
	_is_stale = true
	return position


func upload() -> bool:
	if not _is_stale:
		return false
	_is_stale = false
	var data := PackedByteArray()
	for level in _levels:
		data.append_array(level.get_data())
	var page := Image.create_from_data(WIDTH, _height, true, _format, data)
	if texture.get_height() == _height:
		texture.update(page)
	else:
		texture.set_image(page)
	return true


func size() -> Vector2:
	return Vector2(WIDTH, maxi(_height, 1))


func bytes() -> int:
	var total := 0
	for level in _levels:
		total += level.get_data_size()
	return total


func _reserve(needed: Vector2i) -> Vector2i:
	var used := Rect2i(0, UNBOUNDED, needed.x, needed.y)
	var best_fit := UNBOUNDED
	for space in _free:
		if space.size.x < needed.x or space.size.y < needed.y:
			continue
		var fit := mini(space.size.x - needed.x, space.size.y - needed.y)
		var is_higher := space.position.y < used.position.y
		var is_level := space.position.y == used.position.y
		if is_higher or (is_level and (fit < best_fit or (fit == best_fit and space.position.x < used.position.x))):
			used.position = space.position
			best_fit = fit
	_occupy(used)
	return used.position


func _occupy(used: Rect2i) -> void:
	var kept: Array[Rect2i] = []
	var pieces: Array[Rect2i] = []
	for space in _free:
		if not space.intersects(used):
			kept.append(space)
			continue
		if used.position.x > space.position.x:
			pieces.append(Rect2i(space.position, Vector2i(used.position.x - space.position.x, space.size.y)))
		if used.end.x < space.end.x:
			pieces.append(Rect2i(used.end.x, space.position.y, space.end.x - used.end.x, space.size.y))
		if used.position.y > space.position.y:
			pieces.append(Rect2i(space.position, Vector2i(space.size.x, used.position.y - space.position.y)))
		if used.end.y < space.end.y:
			pieces.append(Rect2i(space.position.x, used.end.y, space.size.x, space.end.y - used.end.y))
	var others := kept.size()
	for piece in pieces:
		var is_covered := false
		for index in kept.size():
			if kept[index].encloses(piece):
				is_covered = true
				break
		if is_covered:
			continue
		for index in range(kept.size() - 1, others - 1, -1):
			if piece.encloses(kept[index]):
				kept.remove_at(index)
		kept.append(piece)
	_free = kept


func _grow(needed: int) -> void:
	var height := ceili(float(needed) / HEIGHT_STEP) * HEIGHT_STEP
	if height <= _height:
		return
	_height = height
	var size := Vector2i(WIDTH, height)
	var level := 0
	while true:
		var grown := Image.create_empty(size.x, size.y, false, _format)
		if level < _levels.size():
			grown.blit_rect(_levels[level], Rect2i(Vector2i.ZERO, _levels[level].get_size()), Vector2i.ZERO)
			_levels[level] = grown
		else:
			_levels.append(grown)
		if size == Vector2i.ONE:
			break
		size = Vector2i(maxi(size.x >> 1, 1), maxi(size.y >> 1, 1))
		level += 1
