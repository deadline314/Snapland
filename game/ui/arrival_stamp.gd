extends Control
## First arrival in a district (ART-66): the terminal prints the district's name
## large across the left of the screen, with its register number, holds it a
## moment and cuts it. Each district gets it once; on later visits its own gate
## names the place. Reduced motion shows the finished card and fades it.

const Paper = preload("res://game/ui/paper_ui.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const RegionRoutes = preload("res://game/core/region_routes.gd")

const SIZE := Vector2(640, 150)
const WIPE_SECONDS := 0.16
const HOLD_SECONDS := 2.2
const CUT_SECONDS := 0.12
const TITLE_SIZE := 60

var region := ""
var _title := ""
var _number := 0
## 0 nothing printed, 1 the whole card.
var _wipe := 0.0:
	set(value):
		_wipe = value
		queue_redraw()
var _tween: Tween


func _init() -> void:
	name = "ArrivalStamp"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_top = 0.4
	anchor_bottom = 0.4
	offset_left = 0.0
	offset_right = SIZE.x
	offset_top = -SIZE.y * 0.5
	offset_bottom = SIZE.y * 0.5
	visible = false


## Print the card for `region` after `delay` seconds (a fast-travel cover is
## still opening). Replaces a card that is still showing.
func show_region(target: String, delay := 0.0) -> void:
	_stop()
	region = target
	_title = RegionRoutes.title(target)
	_number = maxi(RegionRoutes.ORDER.find(target), 0)
	visible = true
	modulate.a = 1.0
	_tween = create_tween()
	if PaperMotion.enabled():
		_wipe = 0.0
		if delay > 0.0: _tween.tween_interval(delay)
		_tween.tween_property(self, "_wipe", 1.0, WIPE_SECONDS)
		_tween.tween_interval(HOLD_SECONDS)
		_tween.tween_property(self, "modulate:a", 0.0, CUT_SECONDS)
	else:
		_wipe = 1.0
		if delay > 0.0: _tween.tween_interval(delay)
		_tween.tween_interval(HOLD_SECONDS)
		_tween.tween_property(self, "modulate:a", 0.0, CUT_SECONDS * 2.0)
	_tween.tween_callback(_finish)


func showing() -> bool:
	return visible


## Take the card away at once (a menu, a game or a new trip took over).
func dismiss() -> void:
	_stop()
	_finish()


func _finish() -> void:
	visible = false
	region = ""


func _stop() -> void:
	if _tween != null and _tween.is_valid(): _tween.kill()
	_tween = null


func _draw() -> void:
	if _title.is_empty() or _wipe <= 0.0: return
	var display := Paper.display_font()
	var numerals := Paper.numeral_font()
	var wide := maxf(display.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x + 96.0, 420.0)
	var reach := roundf(wide * _wipe)
	draw_rect(Rect2(0, 24, reach, 100), Color(Paper.DEEP, 0.9))
	draw_rect(Rect2(0, 24, 8, 100), Paper.GOLD)
	draw_rect(Rect2(0, 124, reach, 2), Paper.WOOD)
	if _wipe < 1.0:
		draw_rect(Rect2(reach - 3.0, 24, 3, 100), Paper.PAPER)
		return
	draw_string(numerals, Vector2(30, 46), "第 %02d 區" % _number, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Paper.GOLD)
	var serial := Paper.serial(region)
	draw_string(numerals, Vector2(wide - 20.0 - numerals.get_string_size(serial, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 46), serial, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Paper.TEAL)
	draw_string(display, Vector2(28, 108), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, Paper.PAPER)
