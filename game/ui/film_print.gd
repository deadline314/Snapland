extends Control
## A photograph out of the camera, big on the screen: white stock, the picture,
## and what is written under it. A film uses it twice: for the person who shows up
## while the picture develops, and for the photograph a district's film ends on.
## The caller moves `share` or lets keep() play the ending by itself.
const Paper := preload("res://game/ui/paper_ui.gd")
const STOCK := Color("#fffaf2")
const BORDER := 0.028
const FOOT := 0.15

var picture: Texture2D
## What the print turns into while it develops; null when it is finished already.
var after: Texture2D:
	set(value):
		after = value
		queue_redraw()
## 0: the first picture, 1: the second.
var share := 0.0:
	set(value):
		share = value
		queue_redraw()
var heading := ""
var number := ""
var _play: Tween


func _init() -> void:
	name = "FilmPrint"
	mouse_filter = MOUSE_FILTER_IGNORE


## Lay the print out for a screen: `part` of its height, centred on `at` (0..1).
func fit(screen: Vector2, part: float, at: Vector2) -> void:
	var tall := screen.y * part
	size = Vector2(tall * 1.5, tall)
	pivot_offset = size * 0.5
	position = screen * at - size * 0.5
	queue_redraw()


func _draw() -> void:
	var edge := size.y * BORDER
	var foot := size.y * (FOOT if not heading.is_empty() else BORDER * 2.4)
	var frame := Rect2(edge, edge, size.x - edge * 2.0, size.y - edge - foot)
	draw_rect(Rect2(Vector2(edge * 0.4, edge * 0.7), size), Color(0.05, 0.03, 0.02, 0.34))
	draw_rect(Rect2(Vector2.ZERO, size), STOCK)
	draw_rect(frame, Color("#20242a"))
	_lay(picture, frame, 1.0)
	_lay(after, frame, share)
	draw_rect(frame, Color(0.1, 0.06, 0.03, 0.35), false, maxf(1.0, size.y * 0.003))
	if heading.is_empty(): return
	var display := Paper.display_font()
	var type := int(foot * 0.62)
	var base := size.y - foot * 0.28
	draw_string(display, Vector2(edge * 1.6, base), heading, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.INK)
	var small := int(foot * 0.34)
	var wide := Paper.numeral_font().get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	draw_string(Paper.numeral_font(), Vector2(size.x - edge * 1.6 - wide, base), number, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Paper.GOLD)


## Fill `frame`, cutting off what does not fit.
func _lay(art: Texture2D, frame: Rect2, strength: float) -> void:
	if art == null or strength <= 0.0: return
	var whole := art.get_size()
	var part := whole
	if whole.x / whole.y > frame.size.x / frame.size.y: part.x = whole.y * frame.size.x / frame.size.y
	else: part.y = whole.x * frame.size.y / frame.size.x
	draw_texture_rect_region(art, frame, Rect2((whole - part) * 0.5, part), Color(1, 1, 1, clampf(strength, 0.0, 1.0)))


## Out of the whole screen into the hand, a moment to look at it, and away into
## the album. The player may already walk; it frees itself.
func keep(screen: Vector2, seconds: float, still: bool) -> void:
	# Under the numbers, over the keys, and beside the walker.
	fit(screen, 0.42, Vector2(0.25, 0.46))
	_play = create_tween()
	if still:
		modulate.a = 0.0
		_play.tween_property(self, "modulate:a", 1.0, 0.25)
		_play.tween_interval(seconds)
		_play.tween_property(self, "modulate:a", 0.0, 0.3)
	else:
		var rest := position
		scale = Vector2.ONE * (screen.y / size.y)
		position = screen * 0.5 - size * 0.5
		_play.tween_property(self, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_play.parallel().tween_property(self, "position", rest, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_play.parallel().tween_property(self, "rotation", -0.06, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_play.tween_interval(seconds)
		_play.tween_property(self, "position:y", screen.y * 1.2, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_play.parallel().tween_property(self, "rotation", 0.16, 0.45)
	_play.tween_callback(queue_free)
