extends RefCounted
## Three accessories on the same turntable. The drawing faces image left;
## mirror the three off-centre views to complete the eight travel headings.
const PATH := "res://assets/characters/tide-hats.webp"
const SIZE := Vector2i(1536, 1024)
const TYPES := ["hat-straw", "hat-sailor", "hat-flower"]
const DIRECTIONS := ["front", "front_left", "left", "back_left", "back", "back_right", "right", "front_right"]
const WIDTH := [1.40, 0.98, 1.09]
const HEIGHT := [0.46, 0.67, 0.44]
const BRIM := [44, 47, 51]
const LIMIT := 24
const CROPS := [
	[Rect2i(45,129,265,132), Rect2i(343,129,262,132), Rect2i(639,133,260,124), Rect2i(938,129,247,137), Rect2i(1227,129,267,140)],
	[Rect2i(57,404,237,181), Rect2i(358,410,231,175), Rect2i(647,412,235,180), Rect2i(953,409,224,187), Rect2i(1247,406,226,195)],
	[Rect2i(44,728,264,176), Rect2i(343,730,251,167), Rect2i(644,733,248,158), Rect2i(940,730,244,168), Rect2i(1233,724,257,181)],
]

static var _shared: Image
var _sheet: Image
var _failed := false
var _path: String
var _cuts: Dictionary = {}


func _init(path := PATH) -> void:
	_path = path


func _open() -> bool:
	if _sheet != null: return true
	if _path == PATH and _shared != null:
		_sheet = _shared
		return true
	if _failed: return false
	_failed = true
	if not ResourceLoader.exists(_path): return false
	var texture := load(_path) as Texture2D
	if texture == null or texture.get_size() != Vector2(SIZE): return false
	var sheet := texture.get_image()
	if sheet == null or sheet.is_empty() or (sheet.is_compressed() and sheet.decompress() != OK): return false
	sheet.convert(Image.FORMAT_RGBA8)
	_sheet = sheet
	if _path == PATH: _shared = sheet
	_failed = false
	return true


func _piece(row: int, angle: int, size: Vector2i) -> Image:
	var key := Vector3i(row * 8 + angle, size.x, size.y)
	if _cuts.has(key): return _cuts[key]
	var piece := _sheet.get_region(CROPS[row][mini(angle, 8 - angle)])
	piece.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
	if angle > 4: piece.flip_x()
	# Snap the outer coverage, preserving the open center of the wreath.
	var data := piece.get_data()
	var filled := 0
	for p in range(3, data.size(), 4):
		if data[p] >= 138:
			data[p] = 255
			filled += 1
		else:
			data[p] = 0
	if filled < size.x * size.y / 5 or filled == size.x * size.y: return null
	piece.set_data(size.x, size.y, false, Image.FORMAT_RGBA8, data)
	if _cuts.size() >= LIMIT: _cuts.erase(_cuts.keys()[0])
	_cuts[key] = piece
	return piece


func apply(canvas: Image, item: String, view: String, head: Dictionary) -> Rect2i:
	var row := TYPES.find(item)
	var angle := DIRECTIONS.find(view)
	var bounds: Rect2i = head.get("source_bounds", Rect2i())
	if canvas == null or canvas.is_empty() or canvas.get_width() < 24: return Rect2i()
	if row < 0 or angle < 0 or bounds.size.x < 68 or bounds.size.x > 232 or bounds.size.y < 40 or not _open(): return Rect2i()
	# A cheek centroid travels towards the visible eye and can even follow
	# an exposed hand in a rear view. Keep the band centred on the crown.
	var width := mini(canvas.get_width() - 6, roundi(bounds.size.x * WIDTH[row]))
	var eyes: Rect2i = head.get("eyes_bounds", Rect2i())
	var base := bounds.position.y + roundi(BRIM[row] * (bounds.size.x / 146.0))
	if eyes.has_area(): base = mini(base, eyes.position.y - 10)
	base = mini(base, canvas.get_height() - 2)
	var height := mini(roundi(width * HEIGHT[row]), base - 3)
	if height < 14: return Rect2i()
	var center := bounds.get_center().x
	var x := clampi(center - width / 2, 3, canvas.get_width() - width - 3)
	var size := Vector2i(width, height)
	var piece := _piece(row, angle, size)
	if piece == null: return Rect2i()
	var at := Vector2i(x, base - height)
	canvas.blend_rect(piece, Rect2i(Vector2i.ZERO, size), at)
	return Rect2i(at, size)
