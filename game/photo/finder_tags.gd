extends RefCounted
## The little stickers beside the raised camera's finder: a picture of what a key
## does, the word for it and the key itself. They lie on the screen, never in the
## picture, and always show the keys of whatever the player last held.

const Paper := preload("res://game/ui/paper_ui.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const Icons := preload("res://game/ui/pixel_props.gd")
const BUBBLE := preload("res://assets/world/photo/bubble_camera.webp")
## Where the painted red camera is inside its speech bubble.
const CAMERA := Rect2(19, 20, 27, 20)
## [id, icons, word, keys, keys on a pad]
const ROWS := [
	["snap", [], "拍照", ["空白鍵"], ["A", "RT"]],
	["turn", ["swap"], "轉方向", ["WASD"], ["左搖桿"]],
	["zoom", ["more", "less"], "調遠近", ["Q", "E"], ["右搖桿"]],
	["lower", ["down"], "收起來", ["Esc"], ["B"]],
]
const TONES := {"snap": Color("#c93b4a"), "turn": Color("#2f6f8f"), "zoom": Color("#8a5a14"), "lower": Color("#5a5560")}
const LEANS := [-0.028, 0.016, -0.012, 0.022]
const PAPER := Color("#f9f3e4")
const INK := Color("#1b1a1d")
const TALL := 54.0
const STEP := 66.0
const TYPE := 21
const KEY_TYPE := 18
## The picture's column at the left of a sticker.
const PICTURE := 54.0
## Smallest letters on the player's own screen, in its pixels.
const LEAST := 15.0


static func keys(row: Array) -> Array:
	return row[4] if Prompts.pad else row[3]


## How much larger than drawn the stickers have to be, as far as `room` allows.
static func scale_for(room: Rect2, font: Font, physical: float) -> float:
	var widest := 0.0
	for row: Array in ROWS: widest = maxf(widest, _wide(row, font))
	var wish := maxf(Paper.text_scale(), LEAST / (KEY_TYPE * physical))
	return minf(wish, minf(room.size.x / widest, room.size.y / (STEP * ROWS.size())))


## One sticker's place, against the right edge of `room`.
static func place(index: int, room: Rect2, font: Font, unit: float) -> Rect2:
	var wide := _wide(ROWS[index], font) * unit
	return Rect2(room.end.x - wide, room.position.y + index * STEP * unit, wide, TALL * unit)


## `enter` 0..1 slides them in from the left; the one for `pressed` gives way.
static func draw(canvas: CanvasItem, room: Rect2, font: Font, physical: float, enter: float, pressed := "") -> void:
	var unit := scale_for(room, font, physical)
	var sheet := StyleBoxFlat.new()
	sheet.set_corner_radius_all(12)
	var cap := StyleBoxFlat.new()
	cap.bg_color = Color.WHITE
	cap.border_color = Color("#b8ad98")
	cap.set_border_width_all(2)
	cap.border_width_bottom = 5
	cap.set_corner_radius_all(6)
	for index in ROWS.size():
		var row: Array = ROWS[index]
		var area := place(index, room, font, unit)
		var down := 0.93 if row[0] == pressed else 1.0
		var slide := (1.0 - clampf(enter * 1.6 - index * 0.2, 0.0, 1.0)) * (area.end.x + 40.0)
		canvas.draw_set_transform(area.get_center() - Vector2(slide, 0), LEANS[index], Vector2.ONE * unit * down)
		_sticker(canvas, row, font, Rect2(area.size / unit * -0.5, area.size / unit), sheet, cap)
	canvas.draw_set_transform(Vector2.ZERO)


static func _sticker(canvas: CanvasItem, row: Array, font: Font, area: Rect2, sheet: StyleBoxFlat, cap: StyleBoxFlat) -> void:
	sheet.bg_color = Color(0, 0, 0, 0.36)
	canvas.draw_style_box(sheet, Rect2(area.position + Vector2(3, 5), area.size))
	sheet.bg_color = PAPER
	canvas.draw_style_box(sheet, area)
	var middle := area.position.y + area.size.y * 0.5
	var spot := Vector2(area.position.x + 8.0 + PICTURE * 0.5, middle)
	var icons: Array = row[1]
	if icons.is_empty():
		canvas.draw_texture_rect_region(BUBBLE, Rect2(spot - CAMERA.size * 0.85, CAMERA.size * 1.7), CAMERA)
	for index in icons.size():
		var dot := 3.0 if icons.size() == 1 else 2.0
		Icons.icon(canvas, icons[index], spot + Vector2((index - (icons.size() - 1) * 0.5) * 24.0, 0), TONES[row[0]], dot)
	_write(canvas, font, Vector2(area.position.x + 8.0 + PICTURE + 6.0, middle), row[2], TYPE)
	var right := area.end.x - 12.0
	var caps := keys(row).duplicate()
	caps.reverse()
	for key: String in caps:
		var wide := _cap_wide(key, font)
		var face := Rect2(right - wide, middle - 16.0, wide, 34.0)
		canvas.draw_style_box(cap, face)
		_write(canvas, font, Vector2(face.position.x + (wide - font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_TYPE).x) * 0.5, middle - 1.0), key, KEY_TYPE)
		right -= wide + 6.0


static func _write(canvas: CanvasItem, font: Font, at: Vector2, words: String, points: int) -> void:
	canvas.draw_string(font, at + Vector2(0, (font.get_ascent(points) - font.get_descent(points)) * 0.5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, INK)


static func _cap_wide(key: String, font: Font) -> float:
	return maxf(34.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_TYPE).x + 18.0)


static func _wide(row: Array, font: Font) -> float:
	var wide := 8.0 + PICTURE + 6.0 + font.get_string_size(row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, TYPE).x + 14.0 + 12.0
	for key: String in keys(row): wide += _cap_wide(key, font) + 6.0
	return wide - 6.0
