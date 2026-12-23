extends Control
## Drawn plates behind one group of the minigame HUD: the round's title with its
## medal, the score and time readouts, the feedback line.
##
## The host keeps its labels, layout, hints and hit areas; this piece hides the
## labels' ink and prints the same words on its plates. It only redraws when its
## text, geometry or one of its short animations changes.

const Kit = preload("res://game/ui/collage_kit.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const Medal = preload("res://game/ui/arcade_medal.gd")

const ENTER_SECONDS := 0.12
const STAMP_SECONDS := 0.16
const SHAKE_SECONDS := 0.16
const BUMP_SECONDS := 0.14
const PULSE_SECONDS := 0.16
## Room the lit edge takes at the title plate's left end.
const TAG_BAND := 6.0
## Room the medal takes at the title plate's right end.
const MEDAL_ROOM := 44.0
## The clock's last seconds: black digits on the alarm colour (7:1).
const ALARM_PAPER := Paper.GOLD
const ALARM_BAND := Color("#8c241f")
const BAND := Color("#e6d3ab")
const ALARM_CAPTION := Paper.ON_ACCENT
const ALARM_INK := Paper.ON_ACCENT
## Ink per print role; every pair reads at 4.5:1 or better on its plate.
const CAPTION_INK := Paper.TEAL
const DIGIT_INK := Paper.PAPER
const STAMP_INK := Paper.GOLD
const PLATE := Paper.FRAME

var kind := "title"
## Labels this piece prints, keyed by role (title, progress, score_caption,
## score, time_caption, time, badge).
var prints: Dictionary = {}
## For a ticket: the score and time groups the plates wrap.
var score_group: Control
var time_group: Control
## -1 hides the medal pin; 0 is an empty slot; 1..3 bronze, silver, gold.
var medal := -1
var alarm := false
var enter := 1.0:
	set(value):
		enter = value
		modulate.a = clampf(value * 2.0, 0.0, 1.0)
		queue_redraw()
var bump := 0.0:
	set(value):
		bump = value
		queue_redraw()
var shake := 0.0:
	set(value):
		shake = value
		queue_redraw()
var stamp := 0.0:
	set(value):
		stamp = value
		queue_redraw()
## 1 -> 0 each new second of the alarm: the clock plate blinks.
var pulse := 0.0:
	set(value):
		pulse = value
		queue_redraw()
var _fitted: Dictionary = {}


## Put a piece of `kind` art behind `host`, printing `labels` (role -> Label).
static func attach(host: Control, art_kind: String, _angle: float, labels: Dictionary = {}, delay := 0.0) -> Control:
	var piece: Control = (load("res://game/ui/hud_collage.gd") as GDScript).new()
	piece.name = "CollageArt"
	piece.kind = art_kind
	piece.prints = labels
	for label: Label in labels.values():
		label.add_theme_color_override("font_color", Color(0, 0, 0, 0))
	host.add_child(piece)
	host.move_child(piece, 0)
	if host is Container:
		(host as Container).sort_children.connect(piece.queue_redraw)
	host.resized.connect(piece.queue_redraw)
	PaperMotion.ease_property(piece, &"enter", 1.0, ENTER_SECONDS, delay, Tween.TRANS_QUAD, 0.0)
	return piece


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## The score went up: the readout lights for an instant.
func bump_score() -> void:
	PaperMotion.swing(self, &"bump", 1.0, BUMP_SECONDS)


## Last seconds of the round: the clock plate turns red; each new second knocks it.
func set_alarm(value: bool, new_second: bool) -> void:
	if alarm != value:
		alarm = value
		queue_redraw()
	if alarm and new_second:
		PaperMotion.swing(self, &"shake", 1.0, SHAKE_SECONDS)
		PaperMotion.ease_property(self, &"pulse", 0.0, PULSE_SECONDS, 0.0, Tween.TRANS_LINEAR, 1.0)


## A newly earned medal is stamped onto the plate.
func set_medal(value: int) -> void:
	if value == medal:
		return
	var earned := value > medal and value > 0 and medal >= 0
	medal = value
	queue_redraw()
	if earned:
		PaperMotion.ease_property(self, &"stamp", 0.0, STAMP_SECONDS, 0.0, Tween.TRANS_QUAD, 1.0)


func _draw() -> void:
	var host := get_parent_control()
	if host == null:
		return
	# Draw in host space: a container fits this piece to its content box only.
	var body := Rect2(-position, host.size)
	match kind:
		"title":
			_draw_title(body)
		"ticket":
			_draw_ticket()
		"note":
			_draw_note(body)


## Plates slide the last few pixels into place as they appear.
func _slide() -> Vector2:
	return Vector2(0.0, roundf(-10.0 * (1.0 - enter)))


# --- title plate ------------------------------------------------------------

func _draw_title(host_rect: Rect2) -> void:
	# The plate is cut to its words, so a short title leaves more of the play area.
	var words := maxf(_text_width("title"), _text_width("progress"))
	var reach := position.x + words + 18.0 + (MEDAL_ROOM if medal >= 0 else 0.0)
	var body := Rect2(host_rect.position + _slide(), Vector2(minf(host_rect.size.x, maxf(180.0, ceilf(reach / 4.0) * 4.0)), host_rect.size.y))
	_plate(body, PLATE, Paper.WOOD)
	draw_rect(Rect2(body.position, Vector2(4.0, body.size.y)), Paper.GOLD)
	_print("title", DIGIT_INK)
	_print("progress", CAPTION_INK)
	if medal >= 0:
		_draw_medal(Vector2(body.end.x - MEDAL_ROOM * 0.5 - 2.0, body.get_center().y + 4.0))


func _draw_medal(centre: Vector2) -> void:
	if medal == 0:
		# An empty slot waiting for the first medal.
		draw_rect(Rect2(centre - Vector2(13, 17), Vector2(26, 26)), Paper.WOOD, false, 2.0)
		return
	var grow := 1.0 + 0.5 * stamp
	draw_set_transform(centre, 0.0, Vector2(grow, grow))
	Medal.paint(self, Vector2(0, 6), 2.0, medal)
	draw_set_transform(Vector2.ZERO)
	if stamp > 0.02:
		draw_rect(Rect2(centre - Vector2(18, 20), Vector2(36, 40)), Color(Paper.PAPER, stamp * 0.8))


# --- score and time readouts ---------------------------------------------------

func _draw_ticket() -> void:
	var score_rect := _union(["score_caption", "score"]).grow_individual(10, 6, 10, 6)
	var time_rect := _union(["time_caption", "time"]).grow_individual(10, 6, 8, 6)
	if score_rect.size.x > 20.0:
		score_rect.position += _slide()
		_plate(score_rect, PLATE, Paper.GOLD if bump > 0.05 else Paper.WOOD)
		_caption_band("score_caption", score_rect, BAND)
		_print("score_caption", CAPTION_INK)
		_print("score", Paper.GOLD if bump > 0.05 else DIGIT_INK)
	if time_rect.size.x > 20.0:
		time_rect.position += _slide() + Vector2(roundf(3.0 * shake), 0.0)
		_plate(time_rect, (Paper.PAPER if pulse > 0.6 else ALARM_PAPER) if alarm else PLATE, ALARM_PAPER if alarm else Paper.WOOD)
		_caption_band("time_caption", time_rect, ALARM_BAND if alarm else BAND)
		_print("time_caption", ALARM_CAPTION if alarm else CAPTION_INK)
		_print("time", ALARM_INK if alarm else DIGIT_INK)
	var badge: Label = prints.get("badge")
	if badge != null and badge.is_visible_in_tree() and not badge.text.is_empty():
		# The practice/assist mark: a strip of label tape.
		var line := _rect_of(badge)
		var words := _text_width("badge")
		var rect := Rect2(line.position.x + (line.size.x - words) * 0.5, line.position.y, words, line.size.y).grow_individual(10, 2, 10, 3)
		_plate(rect, Paper.KEY_LIT, STAMP_INK)
		_print("badge", STAMP_INK)


## The caption end of a readout on its own darker field (left of the digits).
func _caption_band(role: String, plate: Rect2, tone: Color) -> void:
	var caption: Label = prints.get(role)
	if caption == null or not caption.is_visible_in_tree():
		return
	var reach := _rect_of(caption).end.x - plate.position.x + 3.0
	draw_rect(Rect2(plate.position + Vector2.ONE, Vector2(reach, plate.size.y - 2.0)), tone)


# --- feedback line -------------------------------------------------------

func _draw_note(body: Rect2) -> void:
	_plate(body, Color(PLATE, 0.94), Paper.WOOD)
	draw_rect(Rect2(body.position, Vector2(4.0, body.size.y)), Paper.GOLD)


# --- shared --------------------------------------------------------------

func _plate(area: Rect2, tone: Color, edge: Color) -> void:
	Paper.Board.lift(get_canvas_item(), area, 4.0)
	draw_rect(area, tone)
	Paper.Board.outline(get_canvas_item(), Rect2(area.position.round(), area.size.round()), edge)


## Print a label's text where its layout put it.
func _print(role: String, ink: Color) -> void:
	var label: Label = prints.get(role)
	if label == null or not label.is_visible_in_tree() or label.text.is_empty():
		return
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var rect := _rect_of(label)
	rect.position += _slide()
	var shown := _fit_text(label.text, font, font_size, rect.size.x)
	var width := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var align := 0.5 if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else (1.0 if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)
	var baseline := rect.position.y + (rect.size.y - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
	draw_string(font, Vector2(rect.position.x + (rect.size.x - width) * align, baseline), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)


## How wide a label's text prints (never wider than the label).
func _text_width(role: String) -> float:
	var label: Label = prints.get(role)
	if label == null or not label.is_visible_in_tree():
		return 0.0
	return minf(label.size.x, label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x)


## The text a trimmed label shows (with an ellipsis), remembered per width.
func _fit_text(text: String, font: Font, font_size: int, room: float) -> String:
	var key := "%s|%d|%d" % [text, font_size, int(room)]
	if _fitted.has(key):
		return _fitted[key]
	var shown := text
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room + 0.5:
		var keep := text.length()
		while keep > 0 and font.get_string_size(text.left(keep) + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
			keep -= 1
		shown = text.left(keep) + "…"
	if _fitted.size() > 16:
		_fitted.clear()
	_fitted[key] = shown
	return shown


## A label's (or group's) rectangle in this piece's space.
func _rect_of(node: Control) -> Rect2:
	var at := Vector2.ZERO
	var walk := node
	var host := get_parent_control()
	while walk != null and walk != host:
		at += walk.position
		walk = walk.get_parent_control()
	return Rect2(at - position, node.size)


func _union(roles: Array) -> Rect2:
	var merged := Rect2()
	for role: String in roles:
		var label: Label = prints.get(role)
		if label == null or not label.is_visible_in_tree():
			continue
		var rect := _rect_of(label)
		merged = rect if merged.size == Vector2.ZERO else merged.merge(rect)
	return merged
