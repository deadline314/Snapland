extends Control
## One paper page of the register: five of the people a camera brought back in a
## fight, with a small photograph of where they work. Whoever is still missing is
## a blank print and a number. Only the page that is open is ever drawn.

const Paper := preload("res://game/ui/paper_ui.gd")
const Names := preload("res://game/combat/data/missing_names.gd")
const PLACES := preload("res://assets/ui/photo/workplaces.webp")
const ROWS := 5
const CELL := 132.0
const INK := Color("#2b2620")
const FAINT := Color("#5d5346")
const EMPTY := Color("#8d8271")
const PRINT := Color("#fffdf6")
const BLANK := Color("#d9cfba")

var first := 0
var known := 0


static func count() -> int:
	return ceili(float(Names.TOTAL) / ROWS)


func setup(sheet: int, back: int) -> void:
	first = sheet * ROWS
	known = back
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR
	var said := PackedStringArray()
	for index in range(first, mini(first + ROWS, Names.TOTAL)):
		var row := person(index)
		said.append("第 %d 個還沒回來" % (index + 1) if row.is_empty() else "%s，%s" % [row.name, row.line])
	accessibility_name = "。".join(said)


## Nobody is named before they are back.
func person(index: int) -> Dictionary:
	return Names.person(index) if index < known else {}


## [size of a name, size of the line under it] in a row this tall.
func type(tall: float) -> Vector2i:
	var scale_factor := Paper.physical_scale(self)
	var large := Paper.text_scale()
	return Vector2i(ceili(clampf(tall * 0.33, 17.0 / scale_factor, 25.0) * large), ceili(clampf(tall * 0.24, 14.0 / scale_factor, 18.0) * large))


func _draw() -> void:
	var tall := size.y / ROWS
	var letters := type(tall)
	for place in ROWS:
		var index := first + place
		if index >= Names.TOTAL: return
		var area := Rect2(0, place * tall, size.x, tall)
		var row := person(index)
		var side := minf(tall - 10.0, 84.0)
		_photo(Vector2(side * 0.5 + 6.0, area.get_center().y), side, index, row)
		var left := side + 24.0
		var room := size.x - left - 6.0
		var middle := area.get_center().y
		if row.is_empty():
			_words(Vector2(left, middle + letters.y * 0.36), "%d　還沒回來" % (index + 1), letters.y, EMPTY, room)
		elif letters.x + letters.y * 1.45 > tall:
			# A small window has room for one line only.
			var wide := Paper.font().get_string_size(row.name, HORIZONTAL_ALIGNMENT_LEFT, -1, letters.x).x + letters.x * 0.6
			_words(Vector2(left, middle + letters.x * 0.36), row.name, letters.x, INK, room)
			_words(Vector2(left + wide, middle + letters.x * 0.36), row.line, letters.y, FAINT, room - wide)
		else:
			_words(Vector2(left, middle - letters.x * 0.1), row.name, letters.x, INK, room)
			_words(Vector2(left, middle + letters.y * 1.22), row.line, letters.y, FAINT, room)
		if place < ROWS - 1: draw_dashed_line(Vector2(left, area.end.y), Vector2(size.x - 6.0, area.end.y), Color(FAINT, 0.34), 1.5, 5.0)


## A small print, stuck on by hand: each one leans its own way, always the same.
func _photo(middle: Vector2, side: float, index: int, row: Dictionary) -> void:
	draw_set_transform(middle, deg_to_rad(float((index * 37) % 9 - 4) * 0.7), Vector2.ONE)
	var sheet := Rect2(Vector2.ONE * side * -0.5, Vector2.ONE * side)
	var picture := sheet.grow(-maxf(3.0, side * 0.06))
	draw_rect(Rect2(sheet.position + Vector2(2, 3), sheet.size), Color(0.18, 0.12, 0.06, 0.28))
	draw_rect(sheet, PRINT if not row.is_empty() else Color("#efe6d2"))
	if row.is_empty(): draw_rect(picture, BLANK)
	else:
		var place := Names.POST.find(row.post)
		draw_texture_rect_region(PLACES, picture, Rect2(Vector2(place % 4, place >> 2) * CELL, Vector2.ONE * CELL).grow(-0.5))
	draw_set_transform(Vector2.ZERO)


## A line that is too long for the page is written a little smaller.
func _words(at: Vector2, text: String, points: int, tone: Color, room: float) -> void:
	var font := Paper.font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points if wide <= room else floori(points * room / wide), tone)
