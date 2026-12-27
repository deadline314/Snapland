extends Control
## What the pictures of all party games share: the backdrop, a card for each
## player along the top, the words, and the count-in. A game draws its own scene
## in `_scene`. Everything is drawn from the round's state on a 1280 x 720 sheet.

const CameraFlash = preload("res://game/ui/camera_flash.gd")
const Cast = preload("res://game/minigames/party/party_cast.gd")
const Crew = preload("res://game/minigames/party/party_crew.gd")
const Hands = preload("res://game/minigames/party/party_hands.gd")
const Round = preload("res://game/minigames/party/party_round.gd")
const Caption = preload("res://game/ui/caption_style.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Kit = preload("res://game/ui/collage_kit.gd")
const Props = preload("res://game/ui/pixel_props.gd")
const DESIGN := Vector2(1280, 720)
const CARD := Vector2(290, 66)
const INK := Color("#2b2125")

var round_state: Round
var crew: Crew
var cast: Cast
var still := false
## Which game of the evening this is, for the count-in.
var number := 1
## Moves on even while the round waits, for things that only breathe.
var age := 0.0
## Text in the middle under the cards, "" for none.
var progress := ""
## Who came or went, on a strip along the bottom for a moment.
var news := "":
	set(value):
		news = value
		_news_at = age
var _news_at := -9.0
## seat -> 0..1 how long somebody has been holding the key for leaving.
var leaving: Dictionary = {}


func _init() -> void:
	size = DESIGN
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR


func bind(state: Round, who: Crew, figures: Cast, calm: bool) -> void:
	round_state = state
	crew = who
	cast = figures
	still = calm
	_bound()


func _process(delta: float) -> void:
	age += delta
	queue_redraw()


func _draw() -> void:
	if round_state == null: return
	_scene()
	_cards()
	if not progress.is_empty() and round_state.phase == "play": _progress_tape()
	if not news.is_empty() and age - _news_at < 2.6: _news_strip()
	var said := round_state.clock - float(round_state.word.at)
	if said < 1.3 and round_state.phase == "play":
		Caption.draw(self, Vector2(640, 196), str(round_state.word.text), 62, bool(round_state.word.good), said, still, clampf((1.3 - said) * 4.0, 0.0, 1.0))
	match round_state.phase:
		"ready": _count_in()
		"play":
			if round_state.play_time < 0.8: Caption.draw(self, Vector2(640, 330), "開始！", 104, true, round_state.play_time, still, clampf((0.8 - round_state.play_time) * 5.0, 0.0, 1.0))
		"closing", "over": Caption.draw(self, Vector2(640, 330), round_state.ending, 96, true, round_state.phase_time if round_state.phase == "closing" else 9.0, still)


func _bound() -> void: pass
func _scene() -> void: pass


func hop(seat: int) -> float:
	return 0.0 if still or not (round_state.held(seat, &"act") and round_state.phase == "ready") else -14.0 * absf(sin(age * 11.0))


## The colour under somebody's boots and the mark over their head.
## Flat: mark
func tag(seat: int, feet: Vector2, scale := 1.0, over := 224.0) -> void:
	_mark_over(seat, feet + Vector2(0, -over * scale + (0.0 if still else 3.0 * sin(age * 3.0 + seat))), 46.0)


## Flat: glow
func ring(seat: int, feet: Vector2, wide := 62.0) -> void:
	draw_set_transform(feet, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, wide, Color(Cast.tint(seat), 0.34))
	draw_arc(Vector2.ZERO, wide, 0.0, TAU, 40, Color(Cast.tint(seat), 0.95), 5.0, true)
	draw_set_transform(Vector2.ZERO)


## Flat: mark
func _mark_over(seat: int, at: Vector2, extent: float) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(-9, extent * 0.42), at + Vector2(9, extent * 0.42), at + Vector2(0, extent * 0.72)]), Cast.tint(seat))
	Cast.mark(self, seat, at, extent)


func card_at(index: int) -> Rect2:
	var count := round_state.seats.size()
	var gap := 16.0
	var wide := count * CARD.x + (count - 1) * gap
	return Rect2(Vector2((DESIGN.x - wide) * 0.5 + index * (CARD.x + gap), 12), CARD)


func _cards() -> void:
	for index in round_state.seats.size(): _card(round_state.seats[index], card_at(index))


## Flat: mark
func _card(seat: int, area: Rect2) -> void:
	draw_rect(Rect2(area.position + Vector2(3, 5), area.size), Color(0.1, 0.04, 0.08, 0.35))
	draw_rect(area, Paper.TICKET)
	draw_rect(Rect2(area.position, Vector2(66, area.size.y)), Cast.tint(seat))
	draw_rect(area, Cast.deep(seat), false, 3.0)
	Cast.mark(self, seat, area.position + Vector2(33, 33), 54, -0.08)
	words(Cast.title(seat), area.position + Vector2(76, 29), 22, INK)
	var what := "電腦" if crew.is_cpu(seat) else Hands.device_name(crew.device(seat))
	words(what, area.position + Vector2(76, 53), 15, Color("#7a6a5c"))
	words(round_state.score_text(seat), area.position + Vector2(126, 45), 27, Cast.deep(seat), area.size.x - 136, HORIZONTAL_ALIGNMENT_RIGHT)
	var hold := float(leaving.get(seat, 0.0))
	if hold > 0.0:
		draw_rect(Rect2(area.position + Vector2(0, area.size.y + 4), Vector2(area.size.x * hold, 7)), Color("#ff6a5c"))
		words("一直按住就會離開", area.position + Vector2(0, area.size.y + 30), 16, Color.WHITE, area.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)


## Flat: mark
func _progress_tape() -> void:
	var wide := Paper.font().get_string_size(progress, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 36.0
	Kit.tape(self, Vector2(640, 102), wide, -0.01, Color("#ea8a55"))
	words(progress, Vector2(640 - wide * 0.5, 109), 20, Color.WHITE, wide, HORIZONTAL_ALIGNMENT_CENTER)


## Flat: mark
func _news_strip() -> void:
	var wide := Paper.font().get_string_size(news, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 60.0
	var area := Rect2((DESIGN.x - wide) * 0.5, 664, wide, 44)
	draw_rect(area, Paper.TICKET)
	draw_rect(area, INK, false, 3.0)
	words(news, area.position + Vector2(0, 31), 24, INK, wide, HORIZONTAL_ALIGNMENT_CENTER)


## Title, one line about what to do, and a big key for everybody. Pressing it
## makes your own figure jump, so people find themselves before it starts.
## Flat: mark
func _count_in() -> void:
	var at := round_state.phase_time
	var plate := Rect2(140, 128, 1000, 196)
	draw_rect(Rect2(plate.position + Vector2(5, 8), plate.size), Color(0.1, 0.04, 0.08, 0.4))
	draw_rect(plate, Paper.TICKET)
	draw_rect(plate.grow(-8), Color("#e7a3b8"), false, 3.0)
	Kit.tape(self, Vector2(640, plate.position.y), 190, -0.02, Color("#4fa79d"))
	words("第 %d 局" % number, Vector2(545, plate.position.y + 8), 22, Color.WHITE, 190, HORIZONTAL_ALIGNMENT_CENTER)
	Caption.draw(self, Vector2(640, plate.position.y + 80), round_state.title, 74, true, at, still)
	words(round_state.hint, Vector2(plate.position.x, plate.position.y + 160), 24, INK, plate.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	for index in round_state.seats.size():
		var seat := round_state.seats[index]
		if crew.is_human(seat): key(Hands.cap(crew.device(seat)), card_at(index).get_center() + Vector2(0, 58), round_state.held(seat, &"act"), Cast.tint(seat))
	var left := ceili(Round.READY - at)
	if left <= 2: Caption.draw(self, Vector2(640, 408), str(maxi(1, left)), 110, true, fposmod(at, 1.0), still)


## Flat: mark
func key(letter: String, at: Vector2, pressed: bool, tone: Color) -> void:
	var wide := maxf(40.0, Paper.font().get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 24.0)
	var sink := 4.0 if pressed else 0.0
	draw_rect(Rect2(at.x - wide * 0.5, at.y - 12, wide, 38), INK)
	draw_rect(Rect2(at.x - wide * 0.5, at.y - 18 + sink, wide, 38), INK)
	draw_rect(Rect2(at.x - wide * 0.5 + 3, at.y - 15 + sink, wide - 6, 32), tone if pressed else Paper.TICKET)
	words(letter, Vector2(at.x - wide * 0.5, at.y + 9 + sink), 22, INK, wide, HORIZONTAL_ALIGNMENT_CENTER)


func words(text: String, at: Vector2, points: int, tone: Color, wide := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, outline := 0) -> void:
	if outline > 0: draw_string_outline(Paper.font(), at, text, align, wide, points, outline, Color("#1a0f16"))
	draw_string(Paper.font(), at, text, align, wide, points, tone)


## A camera flash over the whole picture, 1 to 0.
func flash(strength: float) -> void:
	CameraFlash.draw(self, Rect2(Vector2.ZERO, DESIGN), 0.92 * clampf(strength, 0.0, 1.0), still)
