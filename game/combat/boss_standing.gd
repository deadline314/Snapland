extends Control
## How close a lost boss fight was: his picture, what he says, and the same bar he
## had in the fight with a pin at every change of act. What was knocked off since
## the best try before is lighter. Drawn in units of a 720-line screen around its
## own middle.

const Paper = preload("res://game/ui/paper_ui.gd")
const Prints = preload("res://game/combat/combat_prints.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const BossWords = preload("res://game/combat/data/boss_words.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Arenas = preload("res://game/combat/data/arenas.gd")
const FACES := "res://assets/combat/portraits/%s.webp"
const ROOMS := "res://assets/combat/sets/%s.webp"
const WIDE := 500.0
const CREAM := Color("#e9e2cf")
const RED := Color("#ff4a36")
const PALE := Color("#ffcfa6")
const GOLD := Color("#ffd35a")
const FACE := Rect2(-88, -104, 176, 212)
const NOTE := Rect2(-34, -130, 292, 110)
const PLATE := Rect2(-250, 72, 508, 104)
const BAR := Vector2(-245, 34)

var boss := ""
## Shares of his health: what he has left, and what he had left after the best
## try before this one.
var left := 1.0
var before := 1.0
var phase := 0
## This try got clearly farther than any before.
var farther := false
var _face: Texture2D
var _room: Texture2D
var _shown := 1.0


func _init() -> void:
	name = "BossStanding"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func show_standing(row: Dictionary) -> void:
	boss = str(row.boss)
	left = clampf(float(row.left), 0.0, 1.0)
	# A single blow can carry him past a pin before he notices it himself.
	phase = maxi(int(row.phase), Enemies.body(boss).phases.filter(func(gate: float) -> bool: return left <= gate).size())
	farther = bool(row.get("farther", false))
	before = clampf(float(row.get("before", 1.0)), left, 1.0)
	_face = load(FACES % boss) as Texture2D
	_room = load(ROOMS % Arenas.row(str(Encounters.TABLE["boss_" + boss].arena)).backdrop) as Texture2D
	queue_redraw()


## 0 the bar is still full, 1 it stands where the fight ended.
func drain(share: float) -> void:
	var to := lerpf(1.0, left, share)
	if is_equal_approx(to, _shown): return
	_shown = to
	queue_redraw()


func health_line() -> String:
	var title: String = Enemies.body(boss).name
	if left <= 0.0: return "%s已經倒下來了，就差最後一下。" % title
	return "%s還剩 %d%% 的體力。" % [title, clampi(ceili(left * 100.0 - 0.001), 1, 100)]


func phase_line() -> String:
	return "他有 %d 個階段，你打到第 %d 個了。" % [Enemies.body(boss).phases.size() + 1, phase + 1]


func _draw() -> void:
	if boss.is_empty(): return
	draw_string(Paper.display_font(), Vector2(-30, -158), "斷線", HORIZONTAL_ALIGNMENT_LEFT, -1, 58, RED)
	draw_set_transform(Vector2(-146, -104), -0.06)
	Prints.card(self, "paper", FACE)
	var window := Rect2(FACE.position + Vector2(10, 10), Vector2.ONE * (FACE.size.x - 20))
	# He stands in his own room, lit like by a flash.
	if _room != null: draw_texture_rect_region(_room, window, Rect2(_room.get_width() * 0.36, 60, 290, 290), Color(1.9, 1.9, 1.9))
	if _face != null: draw_texture_rect_region(_face, window, Rect2(_face.get_size() * 0.08, _face.get_size() * 0.84))
	draw_string(Paper.font(), Vector2(FACE.position.x, FACE.end.y - 13), str(Enemies.body(boss).name), HORIZONTAL_ALIGNMENT_CENTER, FACE.size.x, 21, Paper.TICKET_INK)
	draw_set_transform(Vector2.ZERO)
	Prints.card(self, "paper", NOTE)
	_draw_words("「%s」" % BossWords.lost(boss, phase))
	var inner := Rect2(BAR + Vector2(5, 3.5), Vector2(WIDE - 23, 12))
	Prints.fill(self, "gauge", Rect2(BAR - Vector2(3, 4), Vector2(WIDE - 6, 30)))
	if farther: Prints.fill(self, "red", inner, maxf(_shown, before), PALE)
	Prints.fill(self, "red", inner, _shown, RED)
	for gate: float in Enemies.body(boss).phases: Prints.put(self, "pin", inner.position + Vector2(inner.size.x * gate - 5, -7))
	Prints.card(self, "board", Rect2(PLATE.position, Vector2(PLATE.size.x, PLATE.size.y if farther else 72.0)))
	_line(101, health_line(), 24, CREAM)
	_line(130, phase_line(), 19, CREAM)
	if farther: _line(161, "你這次比之前多打掉一截。", 22, GOLD)


## In the middle of the note, the lines about equally long.
func _draw_words(text: String) -> void:
	const EXTENT := 20
	var font := Paper.font()
	var wide := NOTE.size.x - 28.0
	var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, EXTENT).y
	while wide > 120.0 and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide - 10.0, EXTENT).y <= tall: wide -= 10.0
	draw_multiline_string(font, NOTE.get_center() + Vector2(-wide, -tall) * 0.5 + Vector2(0, font.get_ascent(EXTENT)), text, HORIZONTAL_ALIGNMENT_LEFT, wide, EXTENT, -1, Paper.TICKET_INK)


func _line(down: float, text: String, extent: int, tone: Color) -> void:
	draw_string(Paper.font(), Vector2(PLATE.position.x + 14, down), text, HORIZONTAL_ALIGNMENT_LEFT, -1, extent, tone)
