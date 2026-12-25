extends Control
## What lies over a film: the bars, the lines under the picture, words on black,
## the flash, the photograph being developed, and the way to skip. It knows nothing
## about the park; the player tells it what to show and hears skip_requested.
##
## Skipping takes two presses (or one held down), so nobody loses the film to the
## button they had just pressed. Walking keys only bring the hint up.
signal skip_requested

const CameraFlash = preload("res://game/ui/camera_flash.gd")
const Paper := preload("res://game/ui/paper_ui.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const Print := preload("res://game/ui/film_print.gd")
const StaffPass := preload("res://game/ui/staff_pass.gd")
const PASS_IN := 0.42
const BAR := 0.085
const TYPE := 27
const SPEAKER := 20
const TITLE := 36
const ASK := 32
const REVEAL := 26.0
## Presses this soon belong to the menu that started the film.
const DEAF := 0.35
const ARMED := 3.0
const HOLD := 0.75
const HINT := 4.0
## After a photograph the same finger does not skip the film.
const REST := 1.2
const SHUTTERS := [&"photo", &"shutter", &"attack"]
const SKIP_ACTIONS := [&"interact", &"ui_accept", &"ui_cancel", &"pause"]
const SKIP_BUTTONS := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START]

var reduced := false
## A black (or white) cover over the picture, 0..1.
var dark := 0.0
var white := 0.0
var speaker := ""
var line := ""
var title := ""
var print_card: Print
## The player is to press the shutter: what the picture will hold (0..1 both ways),
## and what it says beside it. Until then nothing can be skipped.
var aiming := false
var finder := Rect2()
var asking := ""
var pass_card: StaffPass

var _clock := 0.0
var _bars := 0.0
var _pass_share := 0.0
var _pass_shown := false
var _line_age := 0.0
var _title_share := 0.0
var _armed := 0.0
var _held := 0.0
var _hint := HINT
var _pressing := false
var _by_mouse := false
var _finder_age := 0.0
var _rested := 0.0


func _init() -> void:
	name = "CutsceneView"
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _ready() -> void:
	grab_focus()


func advance(delta: float) -> void:
	_clock += delta
	_line_age += delta
	_hint = maxf(0.0, _hint - delta)
	_finder_age += delta
	_armed = maxf(0.0, _armed - delta)
	_bars = 1.0 if reduced else minf(1.0, _bars + delta * 2.5)
	_title_share = move_toward(_title_share, 0.0 if title.is_empty() else 1.0, delta * 2.5)
	_move_pass(delta)
	if _pressing:
		_held += delta
		if _held >= HOLD: _ask()
	queue_redraw()


func say(who: String, text: String) -> void:
	speaker = who
	line = text
	_line_age = 0.0


## Letters of the line that are out already, for the voice.
func spoken() -> int:
	return line.length() if reduced else mini(line.length(), int(_line_age * REVEAL))


# --- The photograph -----------------------------------------------------------------

func show_print(before: Texture2D) -> void:
	drop_print()
	print_card = Print.new()
	print_card.picture = before
	# What somebody says stays readable over the paper.
	print_card.show_behind_parent = true
	add_child(print_card)
	print_card.fit(size, 0.66, Vector2(0.5, 0.5))
	print_card.rotation = 0.0 if reduced else -0.035


func drop_print() -> void:
	if is_instance_valid(print_card): print_card.queue_free()
	print_card = null


## The staff pass comes up from below, and goes back there.
func show_pass(appearance: Dictionary, equipped: Dictionary) -> void:
	if not is_instance_valid(pass_card):
		pass_card = StaffPass.new()
		pass_card.open(appearance, equipped)
		add_child(pass_card)
	_pass_shown = true
	_move_pass(0.0)


func drop_pass() -> void:
	_pass_shown = false


func _move_pass(delta: float) -> void:
	if not is_instance_valid(pass_card): return
	_pass_share = (1.0 if _pass_shown else 0.0) if reduced else move_toward(_pass_share, 1.0 if _pass_shown else 0.0, delta / PASS_IN)
	pass_card.place(size, _pass_share)
	if _pass_shown or _pass_share > 0.0: return
	pass_card.queue_free()
	pass_card = null


func aim(words: String, area: Rect2) -> void:
	aiming = true
	asking = words
	finder = area
	_finder_age = 0.0
	_pressing = false
	_held = 0.0
	_armed = 0.0


func lower() -> void:
	aiming = false
	_hint = 0.0
	_rested = _clock + REST


func _shoots(event: InputEvent) -> bool:
	return _skips(event) or SHUTTERS.any(func(action: StringName) -> bool: return InputMap.has_action(action) and event.is_action(action))


# --- Skipping -----------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible: return
	Prompts.note(event)
	if event is InputEventMouseMotion:
		if event.relative.length() > 4.0: _hint = maxf(_hint, 1.5)
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton): return
	get_viewport().set_input_as_handled()
	if event.is_echo(): return
	if not event.is_pressed():
		_pressing = false
		_held = 0.0
		return
	if aiming:
		if _finder_age >= DEAF and _shoots(event): lower()
		return
	if _clock < _rested: return
	_hint = HINT
	if not _skips(event) or _clock < DEAF: return
	_by_mouse = event is InputEventMouseButton
	_pressing = true
	_held = 0.0
	if _armed > 0.0: _ask()
	else: _armed = ARMED


func _skips(event: InputEvent) -> bool:
	if event is InputEventMouseButton: return event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	if event is InputEventJoypadButton: return event.button_index in SKIP_BUTTONS
	return SKIP_ACTIONS.any(func(action: StringName) -> bool: return InputMap.has_action(action) and event.is_action(action))


func _notification(what: int) -> void:
	# The release of a held key goes to the other window.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_pressing = false
		_held = 0.0


func _ask() -> void:
	_pressing = false
	_armed = 0.0
	skip_requested.emit()


func hint_text() -> String:
	if aiming: return ""
	if _armed > 0.0: return "再點一下就跳過" if _by_mouse else "再按一次 %s 就跳過" % Prompts.cap("interact")
	return "按 %s 可以跳過" % Prompts.cap("interact") if _hint > 0.0 else ""


# --- Drawing ------------------------------------------------------------------------

func _draw() -> void:
	var factor := Paper.physical_scale(self)
	var scale_up := Paper.text_scale() / factor
	CameraFlash.draw(self, Rect2(Vector2.ZERO, size), white)
	if dark > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.02, 0.03, dark))
	var bar := size.y * BAR * smoothstep(0.0, 1.0, _bars)
	draw_rect(Rect2(0, 0, size.x, bar), Color("#05070a"))
	draw_rect(Rect2(0, size.y - bar, size.x, bar), Color("#05070a"))
	if not title.is_empty() or _title_share > 0.0: _draw_title(scale_up)
	if aiming: _draw_finder(scale_up)
	if not line.is_empty(): _draw_line(scale_up, bar)
	var hint := hint_text()
	if not hint.is_empty(): _draw_hint(hint, scale_up, bar)


## The corners of the player's own camera, so the one they get later is known already.
func _draw_finder(scale_up: float) -> void:
	var ink := 1.0 if reduced else smoothstep(0.0, 0.3, _finder_age)
	var frame := Rect2(finder.position * size, finder.size * size).grow(12.0 * scale_up * (1.0 - ink))
	var shade := Color(0.03, 0.03, 0.06, 0.5 * ink)
	draw_rect(Rect2(0, 0, size.x, frame.position.y), shade)
	draw_rect(Rect2(0, frame.end.y, size.x, size.y - frame.end.y), shade)
	draw_rect(Rect2(0, frame.position.y, frame.position.x, frame.size.y), shade)
	draw_rect(Rect2(frame.end.x, frame.position.y, size.x - frame.end.x, frame.size.y), shade)
	var arm := 34.0 * scale_up
	for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE]:
		var at := frame.position + frame.size * corner
		var inward := Vector2.ONE - corner * 2.0
		for stroke: Array in [[Color(0, 0, 0, 0.45 * ink), 7.0], [Color(1.0, 0.96, 0.88, ink), 3.5]]:
			draw_polyline(PackedVector2Array([at + Vector2(arm * inward.x, 0), at, at + Vector2(0, arm * inward.y)]), stroke[0], stroke[1] * scale_up, true)
	var words := Prompts.words(asking)
	var type := int(ASK * scale_up)
	var wide := Paper.display_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
	var glow := 1.0 if reduced else 0.82 + 0.18 * cos(_finder_age * 5.0)
	var base := Vector2(clampf(frame.get_center().x - wide * 0.5, 12.0, maxf(12.0, size.x - wide - 12.0)), frame.position.y + type * 1.45)
	draw_string_outline(Paper.display_font(), base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, type, int(9 * scale_up), Color(0.02, 0.03, 0.05, 0.92 * ink))
	draw_string(Paper.display_font(), base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Color(1.0, 0.9, 0.55, ink * glow))


func _draw_title(scale_up: float) -> void:
	if title.is_empty(): return
	var type := int(TITLE * scale_up)
	var font := Paper.display_font()
	var room := size.x * 0.84
	var tall := font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, room, type).y
	draw_multiline_string(font, Vector2(size.x * 0.08, (size.y - tall) * 0.5 + font.get_ascent(type)), title, HORIZONTAL_ALIGNMENT_CENTER, room, type, -1, Color(0.96, 0.93, 0.86, _title_share))


## A line too long for one row turns at the comma nearest its middle.
func _set_line(font: Font, type: int, room: float) -> String:
	if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x <= room: return line
	var turn := -1
	for place in range(3, line.length() - 3):
		if "，。！？：".contains(line[place]) and absi(place * 2 - line.length()) < absi(turn * 2 - line.length()): turn = place
	return line if turn < 0 else line.left(turn + 1) + "\n" + line.substr(turn + 1)


func _draw_line(scale_up: float, bar: float) -> void:
	var type := int(TYPE * scale_up)
	var font := Paper.font()
	var room := size.x * 0.78
	var words := _set_line(font, type, room)
	var tall := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, room, type).y
	var base := size.y - bar - tall - 12.0 * scale_up
	var left := (size.x - room) * 0.5
	if not speaker.is_empty():
		var small := int(SPEAKER * scale_up)
		var wide := Paper.display_font().get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
		var tag := Rect2((size.x - wide) * 0.5 - 10.0 * scale_up, base - small * 1.62, wide + 20.0 * scale_up, small * 1.4)
		draw_rect(tag, Paper.GOLD)
		draw_string(Paper.display_font(), Vector2((size.x - wide) * 0.5, tag.position.y + small * 1.05), speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Paper.ON_ACCENT)
	var at := Vector2(left, base + font.get_ascent(type))
	# The whole line is set at once, so nothing jumps while it comes out.
	draw_multiline_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, room, type, -1, int(9.0 * scale_up), Color(0.02, 0.03, 0.05, 0.92 * _line_ink()))
	draw_multiline_string(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, room, type, -1, Color(1.0, 0.98, 0.93, _line_ink()))


func _line_ink() -> float:
	return clampf(_line_age * 6.0, 0.0, 1.0)


func _draw_hint(hint: String, scale_up: float, bar: float) -> void:
	var type := int(17 * scale_up)
	var font := Paper.font()
	var wide := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
	var at := Vector2(size.x - wide - 26.0 * scale_up, size.y - bar * 0.5 + type * 0.36)
	var ink := 1.0 if _armed > 0.0 else clampf(_hint, 0.0, 1.0) * 0.75
	draw_string_outline(font, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, type, int(5 * scale_up), Color(0, 0, 0, 0.8 * ink))
	draw_string(font, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Color(1.0, 0.95, 0.84, ink))
	if _pressing: draw_rect(Rect2(at.x, at.y + type * 0.32, wide * clampf(_held / HOLD, 0.0, 1.0), 3.0 * scale_up), Paper.GOLD)
