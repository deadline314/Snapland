extends CheckButton
## A setting that is on or off, with both words written out: 「關」 and 「開」 side by
## side and the one that counts inked. The whole row is the button, as before.

const Paper = preload("res://game/ui/paper_ui.gd")
const ICONS := [&"checked", &"unchecked", &"checked_disabled", &"unchecked_disabled"]
## Empty pictures that keep the caption off the two words, one for each size in use.
static var _rooms: Dictionary = {}
var _room := Vector2.ZERO


func _init() -> void:
	resized.connect(_make_room)


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_THEME_CHANGED: _make_room.call_deferred()


func words() -> Array[String]:
	return [Localization.text("switch.off"), Localization.text("switch.on")]


## Both cells are as wide as the longer word, so the row never moves when it is thrown.
func cell() -> Vector2:
	var font := get_theme_font("font")
	var at := get_theme_font_size("font_size")
	var wide := 0.0
	for word in words(): wide = maxf(wide, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, at).x)
	return Vector2(ceilf(maxf(wide + at * 1.1, at * 2.4)), ceilf(at * 1.6))


func _make_room() -> void:
	if not is_inside_tree(): return
	var one := cell()
	var room := Vector2(one.x * 2.0 + 2.0, one.y)
	if room == _room: return
	_room = room
	var key := Vector2i(room)
	if not _rooms.has(key):
		var blank := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		var picture := ImageTexture.create_from_image(blank)
		picture.set_size_override(key)
		_rooms[key] = picture
	for icon_name: StringName in ICONS: add_theme_icon_override(icon_name, _rooms[key])
	queue_redraw()


func _draw() -> void:
	var one := cell()
	var box := get_theme_stylebox("normal")
	var from := Vector2(size.x - box.get_margin(SIDE_RIGHT) - one.x * 2.0 - 2.0, roundf((size.y - one.y) * 0.5))
	if is_layout_rtl(): from.x = box.get_margin(SIDE_LEFT)
	var font := get_theme_font("font")
	var at := get_theme_font_size("font_size")
	var line := roundf((one.y - font.get_height(at)) * 0.5 + font.get_ascent(at))
	for index in 2:
		var chosen := button_pressed == (index == 1)
		var place := Rect2(from + Vector2(index * (one.x + 2.0), 0.0), one)
		# On is the red of the open tab; off is only pencil, so a page reads at a glance.
		draw_rect(place, (Paper.GOLD if index == 1 else Paper.TEAL) if chosen else Paper.KEY)
		if not chosen: draw_rect(place.grow(-0.5), Paper.OUTLINE, false, 1.0)
		draw_string(font, place.position + Vector2(0.0, line), words()[index], HORIZONTAL_ALIGNMENT_CENTER, one.x, at, Paper.ON_ACCENT if chosen else Paper.DEAD_INK)
