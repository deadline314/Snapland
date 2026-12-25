extends Button
## One piece of clothing, shown as the sticker it makes: the player wearing it in
## front of the district it suits. The whole card is the button.

const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const Stamps = preload("res://game/photo/stamp_book.gd")
const Poses = preload("res://game/photo/pose_book.gd")
const POSE := "wave"
## The part of the doll that a sticker shows, down to the hem of a long coat.
const BUST := Rect2(25, 0, 230, 272)
const UNKNOWN := "還沒去過的地方"

var item: Dictionary = {}
## "80 幣", "已經有了" or "穿著中".
var state := ""
var for_sale := false
var picked := false
## What is worn with it has changed; the old picture stays until the new one is there.
var stale := true
var _backdrop: Texture2D
var _doll: Texture2D


func setup(entry: Dictionary) -> void:
	item = entry
	name = "WardrobeItem_" + str(entry.id)
	clip_contents = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


## The districts this piece suits, those the player has been to first.
static func places(id: String, visited: Dictionary) -> Array[String]:
	var known: Array[String] = []
	var others: Array[String] = []
	for zone: String in Stamps.ZONES:
		if Stamps.ZONES[zone].dress != id: continue
		if zone == "welcome" or bool(visited.get(zone, false)): known.append(zone)
		else: others.append(zone)
	known.append_array(others)
	return known


## What it is good for. A district nobody has told the player about keeps its name.
static func suits_line(id: String, visited: Dictionary) -> String:
	var names: Array[String] = []
	for zone in places(id, visited):
		var known := zone == "welcome" or bool(visited.get(zone, false))
		var words := str(Stamps.ZONES[zone].name) if known else UNKNOWN
		if known or names.is_empty(): names.append(words)
	return "" if names.is_empty() else "適合：" + "、".join(names)


func price(coins_line: String, sale: bool) -> void:
	state = coins_line
	for_sale = sale
	tooltip_text = "%s　%s" % [suits_line(str(item.id), Progress.visited), state]
	queue_redraw()


func filled() -> bool:
	return _doll != null and not stale


## Dressing the doll and reading the backdrop takes a moment: one card a frame.
func fill(renderer: RefCounted, appearance: Dictionary, worn: Dictionary) -> void:
	var zones := places(str(item.id), Progress.visited)
	_backdrop = Stamps.art("bg_" + zones[0]) if not zones.is_empty() else null
	_doll = Poses.texture(POSE, appearance, worn, renderer)
	stale = false
	queue_redraw()


## The rows of writing for a card this big: [words, size, colour].
func lines(room: Vector2) -> Array:
	var factor := Paper.text_scale() / maxf(Paper.physical_scale(self), 0.01)
	var ink := get_theme_color("font_color")
	var quiet := ink if picked else Paper.DEEP_TEAL
	var big := roundi(17.0 * factor)
	var small := roundi(14.0 * factor)
	var rows: Array = []
	var title := str(item.name).split("・")
	# The family over the colour, unless there is only room for one line of it.
	var suits := suits_line(str(item.id), Progress.visited)
	var folded: Array = []
	if not suits.is_empty():
		for part in _fold(suits, small, room.x): folded.append([part, small, quiet])
	var tail := [state, small, ink if quiet == ink else (Paper.PRICE_INK if for_sale else Paper.TEAL)]
	rows.append([title[-1], big, ink])
	if title.size() > 1: rows.push_front([title[0], small, quiet])
	rows.append_array(folded)
	rows.append(tail)
	if _height(rows) <= room.y: return rows
	# Too low for everything: what it suits is also said under the page.
	rows = rows.filter(func(row: Array) -> bool: return not folded.has(row))
	if _height(rows) <= room.y: return rows
	return [[title[-1], big, ink], tail]


static func _height(rows: Array) -> float:
	var sum := 0.0
	for row: Array in rows: sum += row[1] * 1.32
	return sum


static func _fold(words: String, type: int, wide: float) -> Array[String]:
	var font := Paper.font()
	var found: Array[String] = [""]
	for letter in words:
		if font.get_string_size(found[-1] + letter, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x > wide and found[-1] != "": found.append("")
		found[-1] += letter
	return found


func _draw() -> void:
	if item.is_empty(): return
	var hair := 1.0 / maxf(Paper.physical_scale(self), 0.01)
	var inset := 7.0 * hair
	var high := size.y - inset * 2.0
	var print_area := Rect2(inset, inset, minf(high * 0.8, size.x * 0.42), high)
	print_area.size.y = print_area.size.x / 0.8
	print_area.position.y = (size.y - print_area.size.y) * 0.5
	draw_rect(Rect2(print_area.position + Vector2(1, 2) * hair, print_area.size), Paper.SHADOW)
	draw_rect(print_area, Color.WHITE)
	var window := print_area.grow(-maxf(3.0 * hair, print_area.size.x * 0.03))
	if _backdrop != null: draw_texture_rect(_backdrop, window, false)
	else: draw_rect(window, Paper.DEEP)
	if _doll != null:
		var fit := window.size.x / BUST.size.x
		var tall := minf(BUST.size.y * fit, window.size.y)
		draw_texture_rect_region(_doll, Rect2(window.position.x, window.end.y - tall, window.size.x, tall), Rect2(BUST.position.x, BUST.end.y - tall / fit, BUST.size.x, tall / fit))
	else: Collage.glyph(self, "clock", window.get_center(), Paper.DEEP_TEAL, hair)
	var left := print_area.end.x + 8.0 * hair
	var room := Vector2(size.x - left - 5.0 * hair, high)
	var rows := lines(room)
	var y := (size.y - _height(rows)) * 0.5
	for row: Array in rows:
		var type: int = row[1]
		# A long name gives way a little rather than losing its end.
		while type > 8 and Paper.font().get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, type).x > room.x: type -= 1
		draw_string(Paper.font(), Vector2(left, y + row[1] * 1.02), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, type, row[2])
		y += row[1] * 1.32
