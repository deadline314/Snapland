extends RefCounted
## Painted faces for the funhouse photo booth, cut from one sheet (tools/art/pack_cast.py).
##
## A face is a static head plus three horizontal bands: hair, eyes and mouth.
## Each band has six parts with distinct silhouettes and colours. Ids 6..11 are
## decoys: the same shape as id - 6 in a clearly wrong colour.

const OPTIONS := 6
const TILE_WIDTH := 32
const FACE_SIZE := Vector2i(32, 36)
## Per band: first face row it covers, and its height in art pixels.
const BAND_ROWS: Array[Vector2i] = [Vector2i(0, 24), Vector2i(15, 8), Vector2i(23, 9)]
const SHEET := preload("res://assets/minigames/cast/funhouse-faces.webp")
## Sheet pixels per art pixel.
const DETAIL := 3
const PARTS: Array = [
	["妹妹頭", "爆炸頭", "雙丸子", "龐克頭", "捲捲毛", "高禮帽"],
	["大圓眼", "瞇瞇眼", "墨鏡", "星星眼", "圓眼鏡", "愛心眼"],
	["大笑", "吐舌", "翹鬍子", "親親", "小虎牙", "奶嘴"],
]


static func part_name(reel: int, id: int) -> String:
	var label: String = PARTS[reel][id % OPTIONS]
	return label + "（變色）" if id >= OPTIONS else label


static func atlas() -> Texture2D:
	return SHEET


## Atlas region of one part (ids 0..11) of one band.
static func region(reel: int, id: int) -> Rect2:
	var top := 0
	for earlier in reel:
		top += BAND_ROWS[earlier].y
	return Rect2(id * TILE_WIDTH * DETAIL, top * DETAIL, TILE_WIDTH * DETAIL, BAND_ROWS[reel].y * DETAIL)


static func head_region() -> Rect2:
	return Rect2(0, _head_top() * DETAIL, FACE_SIZE.x * DETAIL, FACE_SIZE.y * DETAIL)


## Draw a whole face whose top-left art pixel sits at `origin`.
static func draw_face(canvas: CanvasItem, origin: Vector2, unit: float, parts: Array, tint := Color.WHITE) -> void:
	var sheet := atlas()
	canvas.draw_texture_rect_region(sheet, Rect2(origin, Vector2(FACE_SIZE) * unit), head_region(), tint)
	for reel in parts.size():
		var id := int(parts[reel])
		if id < 0:
			continue
		var rows := BAND_ROWS[reel]
		canvas.draw_texture_rect_region(sheet, Rect2(origin + Vector2(0, rows.x) * unit, Vector2(TILE_WIDTH, rows.y) * unit), region(reel, id), tint)


static func _head_top() -> int:
	var top := 1
	for rows in BAND_ROWS:
		top += rows.y
	return top
