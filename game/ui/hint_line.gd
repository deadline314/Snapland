extends Control
## What the control under the pointer or the focus does. In a menu it is one
## fixed line along the bottom of the screen with the confirm and back keys; over
## the park or a minigame it is a small plate beside the control. It replaces
## Godot's own tooltips, which only answer to a mouse and arrive late.
##
## It polls (two lookups a frame, a redraw only when the answer changes) because
## focus and hover also change when a panel is rebuilt under a still pointer.

const Paper = preload("res://game/ui/paper_ui.gd")
const Prompts = preload("res://game/ui/input_prompts.gd")
const Hints = preload("res://game/ui/ui_hints.gd")
## Height of the menu line in real pixels; menus keep clear of it.
const BAR := 30.0
const TYPE := 16

## True while a menu covers the screen: draws the bar with the key legend.
var menu := false:
	set(value):
		if menu == value: return
		menu = value
		queue_redraw()
## False while the back key does nothing (the title screen).
var can_go_back := true:
	set(value):
		if can_go_back == value: return
		can_go_back = value
		queue_redraw()
## True while the menu has more than one page, and while it has kinds of pages.
var pages := false:
	set(value):
		if pages == value: return
		pages = value
		queue_redraw()
var shelves := false:
	set(value):
		if shelves == value: return
		shelves = value
		queue_redraw()
## A box of words the plate must not cover; it goes above the whole box.
var keep_clear: Control
var text := ""
var _target: Control
var _place := Rect2()
var _pointer_last := false
var _pad := false


func _init() -> void:
	name = "HintLine"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Real-pixel room a menu must leave free at the bottom of the screen.
static func reserve() -> float:
	return BAR + 6.0


func _input(event: InputEvent) -> void:
	Prompts.note(event)
	if event is InputEventMouseMotion: _pointer_last = true
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed(): _pointer_last = false


func _process(_delta: float) -> void:
	var viewport := get_viewport()
	var hovered := viewport.gui_get_hovered_control()
	var focused := viewport.gui_get_focus_owner()
	var target := hovered if _pointer_last and hovered is BaseButton else focused
	if target == null and hovered is BaseButton: target = hovered
	if target != null and (not target.is_visible_in_tree() or (not menu and target == focused and not (target is BaseButton))): target = null
	if target != null and not menu and target != hovered and target.has_meta(&"hint_on_hover"): target = null
	var words := Prompts.words(Hints.of(target))
	var place := target.get_global_rect() if target != null and not menu else Rect2()
	if target == _target and words == text and place == _place and _pad == Prompts.pad: return
	_target = target
	text = words
	_place = place
	_pad = Prompts.pad
	queue_redraw()


func _draw() -> void:
	var factor := Paper.physical_scale(self)
	var type := ceili(TYPE * Paper.text_scale() / factor)
	var font := Paper.font()
	if menu: _draw_bar(font, type, factor)
	elif not text.is_empty(): _draw_plate(font, type, factor)


func _draw_bar(font: Font, type: int, factor: float) -> void:
	var tall := maxf(BAR / factor, font.get_height(type) + 4.0)
	var top := size.y - tall
	draw_rect(Rect2(0, top, size.x, tall), Color(Paper.SHADE, 0.86))
	var baseline := roundf(top + (tall + font.get_ascent(type) - font.get_descent(type)) * 0.5)
	var margin := roundf(24.0 / factor)
	if not text.is_empty():
		draw_rect(Rect2(margin, top + tall * 0.3, 4.0, tall * 0.4), Paper.GOLD)
		draw_string(font, Vector2(margin + 14.0, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.ON_ACCENT)
	var x := size.x - margin
	var legend: Array = [["back", "返回"]] if can_go_back else []
	legend.append(["confirm", "確定"])
	if pages: legend.append(["page", "翻頁"])
	if shelves and Prompts.pad: legend.append(["shelf", "換分類"])
	for pair: Array in legend:
		var word := str(pair[1])
		var key := Prompts.cap(str(pair[0]))
		x -= font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
		draw_string(font, Vector2(roundf(x), baseline), word, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.ON_ACCENT)
		var wide := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x + 12.0
		x -= wide + 8.0
		var box := Rect2(roundf(x), roundf(top + tall * 0.12), roundf(wide), roundf(tall * 0.76))
		draw_rect(Rect2(box.position + Vector2(0, 2), box.size), Paper.WOOD)
		draw_rect(box, Paper.TICKET)
		draw_string(font, Vector2(roundf(x + 6.0), baseline), key, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.PAPER)
		x -= 22.0


func _draw_plate(font: Font, type: int, factor: float) -> void:
	var extent := Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x + 22.0, font.get_height(type) + 8.0).round()
	var at := Vector2(_place.get_center().x - extent.x * 0.5, _place.end.y + 8.0 / factor)
	if at.y + extent.y > size.y - 4.0: at.y = _place.position.y - extent.y - 8.0 / factor
	if is_instance_valid(keep_clear) and keep_clear.is_visible_in_tree(): at.y = keep_clear.get_global_rect().position.y - extent.y - 8.0 / factor
	at = at.clamp(Vector2(8, 4), (size - extent - Vector2(8, 4)).max(Vector2(8, 4))).round()
	var plate := Rect2(at, extent)
	Paper.Board.lift(get_canvas_item(), plate, 5.0)
	draw_rect(plate, Paper.FRAME)
	Paper.Board.outline(get_canvas_item(), plate, Paper.WOOD)
	draw_string(font, Vector2(at.x + 11.0, at.y + 4.0 + font.get_ascent(type)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.PAPER)
