extends Control
## The fight's readouts, drawn as things a photographer carries: health is a
## strip of film that burns frame by frame, exposures are the counter window
## under it, the combo is a stamped number whose ring runs out. Drawn in one
## pass; nothing here allocates per frame.

const Paper = preload("res://game/ui/paper_ui.gd")
const Pad = preload("res://game/combat/combat_input.gd")
const FACES := "res://assets/combat/portraits/%s.webp"
const Enemies = preload("res://game/combat/data/enemies.gd")
const Actor = preload("res://game/combat/combat_actor.gd")
const State = Actor.State
const INK := Color("#e9e2cf")
const DIM := Color("#e9e2cf", 0.45)
const BACK := Color("#05090c", 0.72)
const RED := Color("#ff4a36")
const COLD := Color("#6fdcff")
const FRAMES := 10
const CARD_SECONDS := 1.6

var model: Object
var stage: Object
var accent := Color("#ffb262")
var calm := false
var _shown_hp := 100.0
var _burn := 0.0
var _combo_pop := 0.0
var _combo_shown := 0
var _combo_flash := 0.0
var _last_combo := 0
var _last_combo_life := 0.0
var _clock := 0.0
var _cards: Array[Dictionary] = []
var _intro := ""
var _intro_age := 0.0
var _intro_face: Texture2D
var _cue := ""
var _cue_life := 0.0
var _boss: Actor
var _boss_hp := 1.0
var _hint := ""
var _hint_life := 0.0
var _exposure_pop := 0.0
var _seen_exposures := -1
var _found: Array[Dictionary] = []
var _odds := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func begin(simulation: Object, picture: Object) -> void:
	model = simulation
	stage = picture
	_shown_hp = model.hero.hp
	_burn = 0.0
	_combo_shown = 0
	_last_combo_life = 0.0
	_cards.clear()
	_found.clear()
	_cue_life = 0.0
	_hint_life = 0.0
	_boss = null
	_seen_exposures = model.exposures
	if not model.rule.lesson().is_empty(): hint(model.rule.lesson(), 5.0)


## A name slapped onto the screen: who just walked in.
func name_plate(kind: String, title: String, line: String, boss := false) -> void:
	_cards.append({"title": title, "line": line, "age": 0.0, "boss": boss, "face": _face(kind)})
	if _cards.size() > 3: _cards.pop_front()


## The painted face of a machine, or null when there is none.
func _face(kind: String) -> Texture2D:
	var path := FACES % kind
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Fills the screen with one name; "" puts the readouts back.
func boss_intro(kind: String) -> void:
	_intro = kind
	_intro_face = _face(kind) if not kind.is_empty() else null
	_intro_age = 0.0


func hint(text: String, seconds := 3.0) -> void:
	_hint = text
	_hint_life = seconds


func name_found(person: Dictionary) -> void:
	_found.append({"name": person.name, "line": person.line, "age": 0.0})
	if _found.size() > 2: _found.pop_front()


func take(events: Array[Dictionary]) -> void:
	for event in events:
		match str(event.kind):
			"cue":
				_cue = str(event.text)
				_cue_life = 2.6
			"cue_done":
				_cue = "卡，這個過了。"
				_cue_life = 1.0
			"cue_missed":
				_cue = "再來一次"
				_cue_life = 0.9
			"rule": hint(str(event.text), 1.8)
			"grabbed": hint("你被抓住了，連續按攻擊就能掙脫。", 1.1)
			"read": hint("同一招他已經看穿了，換一招試試看。", 1.8)
			"combo_end":
				_last_combo = int(event.count)
				_last_combo_life = 1.0


func advance(real: float) -> void:
	if model == null: return
	_clock += real
	_intro_age += real
	var hp: float = model.hero.hp
	if hp < _shown_hp - 0.01: _burn = 1.0
	_burn = maxf(0.0, _burn - real * 1.6)
	if _burn <= 0.35: _shown_hp = move_toward(_shown_hp, hp, real * 90.0)
	if hp > _shown_hp: _shown_hp = hp
	if model.combo != _combo_shown:
		if model.combo > _combo_shown: _combo_pop = 1.0
		_combo_shown = model.combo
	_combo_pop = maxf(0.0, _combo_pop - real * 7.0)
	_last_combo_life = maxf(0.0, _last_combo_life - real * 1.4)
	if model.exposures != _seen_exposures:
		_seen_exposures = model.exposures
		_exposure_pop = 1.0
	_exposure_pop = maxf(0.0, _exposure_pop - real * 5.0)
	_cue_life = maxf(0.0, _cue_life - real)
	_hint_life = maxf(0.0, _hint_life - real)
	for list: Array[Dictionary] in [_cards, _found]:
		for index in range(list.size() - 1, -1, -1):
			list[index].age += real
			if list[index].age > (CARD_SECONDS if list == _cards else 2.6): list.remove_at(index)
	_boss = null
	for foe: Actor in model.foes:
		if foe.boss() and not foe.fake: _boss = foe
	if _boss != null: _boss_hp = move_toward(_boss_hp, _boss.hp / _boss.hp_max, real * 0.4)
	queue_redraw()


func _draw() -> void:
	if model == null or size.y < 2.0: return
	var unit := size.y / 720.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	var area := size / unit
	if not _intro.is_empty():
		_draw_intro(area)
		return
	_draw_film()
	_draw_exposures()
	_draw_combo(area)
	if _boss != null: _draw_boss(area)
	_draw_prompt(area, unit)
	_draw_cue(area)
	_draw_cards(area)
	_draw_found(area)
	_draw_reward(area)
	if _hint_life > 0.0: _plate(Vector2(area.x * 0.5, area.y - 58), _hint, 20, INK, clampf(_hint_life * 2.0, 0.0, 1.0))


func _text(at: Vector2, words: String, extent: int, color: Color, font: Font = null, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var face := font if font != null else Paper.font()
	draw_string_outline(face, at, words, align, width, extent, maxi(3, int(extent * 0.22)), Color(0.01, 0.02, 0.03, color.a * 0.9))
	draw_string(face, at, words, align, width, extent, color)


func _plate(centre: Vector2, words: String, extent: int, color: Color, alpha := 1.0) -> void:
	var wide := Paper.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, extent).x
	draw_rect(Rect2(centre.x - wide * 0.5 - 18, centre.y - extent * 0.9, wide + 36, extent * 1.75), Color(BACK, BACK.a * alpha))
	draw_rect(Rect2(centre.x - wide * 0.5 - 18, centre.y - extent * 0.9, 4, extent * 1.75), Color(accent, alpha))
	_text(Vector2(centre.x - wide * 0.5, centre.y + extent * 0.38), words, extent, Color(color, alpha))


## Health: ten frames on a strip. Lost frames are burnt, the current one is
## burning from the right.
func _draw_film() -> void:
	const AT := Vector2(28, 26)
	const CELL := Vector2(27, 34)
	var strip := Rect2(AT, Vector2(CELL.x * FRAMES + 10, CELL.y + 14))
	var low: bool = model.hero.hp <= 30.0
	draw_rect(strip.grow(2), Color(0, 0, 0, 0.55))
	draw_rect(strip, Color("#14100e"))
	for hole in range(FRAMES * 2 + 1):
		var x := AT.x + 5 + hole * CELL.x * 0.5
		draw_rect(Rect2(x, AT.y + 2, 6, 3), Color("#5a4f45", 0.8))
		draw_rect(Rect2(x, AT.y + CELL.y + 9, 6, 3), Color("#5a4f45", 0.8))
	var per: float = model.hero.hp_max / FRAMES
	for index in range(FRAMES):
		var frame := Rect2(AT + Vector2(6 + index * CELL.x, 7), CELL - Vector2(3, 0))
		var share := clampf((model.hero.hp - index * per) / per, 0.0, 1.0)
		var trail := clampf((_shown_hp - index * per) / per, 0.0, 1.0)
		draw_rect(frame, Color("#0b0908"))
		if trail > share: draw_rect(Rect2(frame.position, Vector2(frame.size.x * trail, frame.size.y)), Color(1.0, 0.45 + 0.3 * _burn, 0.2, 0.9))
		if share > 0.0:
			var tone := Color("#d8a467") if not low else (RED if fmod(_clock, 0.5) < 0.3 else Color("#8c2a20"))
			draw_rect(Rect2(frame.position, Vector2(frame.size.x * share, frame.size.y)), tone)
			# A tiny negative on every frame: horizon and a figure.
			draw_rect(Rect2(frame.position + Vector2(0, 23), Vector2(frame.size.x * share, 11)), tone.darkened(0.35))
			if share > 0.6: draw_rect(Rect2(frame.position + Vector2(9 + (index % 3) * 2, 12), Vector2(5, 13)), tone.darkened(0.6))


func _draw_exposures() -> void:
	const AT := Vector2(30, 86)
	for index in range(model.exposure_cap):
		var box := Rect2(AT + Vector2(index * 24, 0), Vector2(19, 14))
		var full: bool = index < model.exposures
		draw_rect(box.grow(2), Color(0, 0, 0, 0.6))
		draw_rect(box, Color("#e9f4f6") if full else Color("#1b2124"))
		if full: draw_rect(Rect2(box.position + Vector2(4, 3), Vector2(11, 8)), COLD.lerp(Color.WHITE, _exposure_pop * 0.7))
	if model.ultimate().is_empty(): return
	var bar := Rect2(AT + Vector2(model.exposure_cap * 24 + 10, 2), Vector2(112, 10))
	draw_rect(bar.grow(2), Color(0, 0, 0, 0.6))
	draw_rect(bar, Color("#1b2124"))
	var full_power: bool = model.ultimate_ready()
	var tone := accent if not full_power or fmod(_clock, 0.4) < 0.25 else Color.WHITE
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * model.power / 100.0, bar.size.y)), tone)
	if full_power: _text(bar.position + Vector2(bar.size.x + 10, 13), "%s＋%s" % [Pad.label("light"), Pad.label("heavy")], 18, INK)


func _draw_combo(area: Vector2) -> void:
	var at := Vector2(area.x - 118, 150)
	if model.combo >= 2:
		var share := clampf(float(model.combo_ticks) / 150.0, 0.0, 1.0)
		var heat := clampf(model.combo / 30.0, 0.0, 1.0)
		var tone := INK.lerp(accent, minf(1.0, heat * 2.0)).lerp(RED, maxf(0.0, heat * 2.0 - 1.0))
		draw_arc(at, 50, -PI * 0.5, -PI * 0.5 + TAU, 40, Color(0, 0, 0, 0.45), 7)
		draw_arc(at, 50, -PI * 0.5, -PI * 0.5 + TAU * share, 40, tone, 5)
		var extent := int(46 + _combo_pop * 20)
		var words := str(model.combo)
		var wide := Paper.numeral_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, extent).x
		_text(at + Vector2(-wide * 0.5, extent * 0.36), words, extent, tone, Paper.numeral_font())
		_text(at + Vector2(-24, 74), "連段", 18, Color(tone, 0.85))
	elif _last_combo_life > 0.0:
		_text(at + Vector2(-60, 12 - (1.0 - _last_combo_life) * 16), "%d 連段" % _last_combo, 26, Color(DIM, _last_combo_life * 0.8))


func _draw_boss(area: Vector2) -> void:
	var wide := minf(720.0, area.x - 260.0)
	var at := Vector2((area.x - wide) * 0.5, area.y - 54)
	draw_rect(Rect2(at - Vector2(4, 4), Vector2(wide + 8, 20)), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(at, Vector2(wide, 12)), Color("#1a0d0c"))
	draw_rect(Rect2(at, Vector2(wide * _boss_hp, 12)), Color("#ffb08a"))
	draw_rect(Rect2(at, Vector2(wide * clampf(_boss.hp / _boss.hp_max, 0.0, 1.0), 12)), RED)
	draw_rect(Rect2(at + Vector2(0, 14), Vector2(wide * clampf(1.0 - _boss.poise / _boss.poise_max, 0.0, 1.0), 3)), accent)
	for gate: float in _boss.body.get("phases", []): draw_rect(Rect2(at + Vector2(wide * gate - 1, -2), Vector2(3, 16)), INK)
	_text(at + Vector2(0, -10), str(_boss.body.name), 22, INK, Paper.display_font())
	var title := str(_boss.body.get("title", ""))
	_text(at + Vector2(0, -10), title, 16, DIM, null, HORIZONTAL_ALIGNMENT_RIGHT, wide)


## Over a foe on its knees: the two ways this can end.
func _draw_prompt(area: Vector2, unit: float) -> void:
	var foe: Actor = model.finisher_prompt()
	if foe == null or stage == null: return
	var spot: Vector2 = _screen(foe.pos + Vector3(0, foe.height + 0.45, 0), area)
	var left := "%s 拆解" % Pad.label("heavy")
	var right := "%s 存證" % Pad.label("shutter")
	_tag(spot + Vector2(-84, 0), left, Color("#ffb45a"))
	_tag(spot + Vector2(84, 0), right, COLD)


func _tag(centre: Vector2, words: String, tone: Color) -> void:
	var wide := Paper.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var box := Rect2(centre - Vector2(wide * 0.5 + 12, 17), Vector2(wide + 24, 34))
	draw_rect(box, Color("#05090c", 0.86))
	draw_rect(Rect2(box.position + Vector2(0, box.size.y - 3), Vector2(box.size.x, 3)), tone)
	_text(centre + Vector2(-wide * 0.5, 7), words, 20, INK)


func _screen(world: Vector3, area: Vector2) -> Vector2:
	var view: Vector2 = Vector2(stage.camera.get_viewport().size)
	if view.x <= 0.0: return area * 0.5
	return stage.camera.unproject_position(world) / view * area


func _draw_cue(area: Vector2) -> void:
	if _cue_life <= 0.0: return
	var alpha := clampf(_cue_life * 3.0, 0.0, 1.0)
	var wide := Paper.display_font().get_string_size(_cue, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
	draw_rect(Rect2(area.x * 0.5 - wide * 0.5 - 40, 116, wide + 80, 78), Color(0, 0, 0, 0.78 * alpha))
	for stripe in range(int((wide + 80) / 26.0)):
		if stripe % 2 == 0: draw_rect(Rect2(area.x * 0.5 - wide * 0.5 - 40 + stripe * 26, 110, 26, 6), Color(INK, alpha))
	_text(Vector2(area.x * 0.5 - wide * 0.5, 174), _cue, 54, Color(accent, alpha), Paper.display_font())


func _draw_intro(area: Vector2) -> void:
	var body := Enemies.body(_intro)
	var slide := ease(clampf(_intro_age / 0.24, 0.0, 1.0), 0.25) if not calm else 1.0
	var at := Vector2(74.0 - (1.0 - slide) * 420.0, area.y * 0.5 + 42.0)
	var name_size := Paper.display_font().get_string_size(str(body.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 124)
	if _intro_face != null:
		# He leans in from the far side while the arena goes dark behind him.
		draw_rect(Rect2(Vector2.ZERO, area), Color(0.0, 0.01, 0.02, 0.5 * slide))
		var tall := area.y * 0.98
		var shown := Rect2(area.x - tall * 0.92 + (1.0 - slide) * 300.0 - minf(_intro_age, 2.0) * 9.0, area.y * 1.09 - tall, tall, tall)
		draw_texture_rect(_intro_face, Rect2(shown.position + Vector2(14, 0), shown.size), false, Color(RED, 0.8 * slide))
		draw_texture_rect(_intro_face, shown, false, Color(1, 1, 1, slide))
		draw_rect(Rect2(0, area.y * 0.89, area.x, area.y * 0.11), Color.BLACK)
	draw_rect(Rect2(at.x - 26, at.y - 118, 9, 214), Color(RED, slide))
	_text(at + Vector2(2, -132), str(body.get("title", "")), 22, Color(accent, slide))
	_text(at, str(body.name), 124, Color(INK, slide), Paper.display_font())
	# Struck through like a line in the register, the moment it is read.
	var line := clampf((_intro_age - 0.5) / 0.16, 0.0, 1.0)
	draw_rect(Rect2(at + Vector2(-6, 26), Vector2((name_size.x + 24) * line, 4)), RED)
	var talk := clampf((_intro_age - 0.6) / 0.2, 0.0, 1.0)
	_text(at + Vector2(2, 74), str(body.get("trait", "")), 24, Color(INK, talk))


func _draw_cards(area: Vector2) -> void:
	for index in range(_cards.size()):
		var card := _cards[index]
		var enter := clampf(float(card.age) / 0.09, 0.0, 1.0)
		var leave := clampf((CARD_SECONDS - float(card.age)) / 0.2, 0.0, 1.0)
		var extent := 44 if card.boss else 28
		var at := Vector2(area.x - 464 + (1.0 - enter) * 220, area.y - 96 - index * 70)
		if card.boss: at = Vector2(area.x * 0.5 - 280 + (1.0 - enter) * 260, area.y * 0.4)
		var wide := 560.0 if card.boss else 436.0
		draw_rect(Rect2(at, Vector2(wide, extent + 34)), Color(0.02, 0.03, 0.04, 0.84 * leave))
		draw_rect(Rect2(at, Vector2(6, extent + 34)), Color(RED, leave))
		var indent := 22.0
		if card.face != null:
			# Cut from the middle of the picture, where the face is.
			var frame := Rect2(at + Vector2(6, 0), Vector2(62, 62))
			draw_rect(frame, Color(0.13, 0.17, 0.19, leave))
			draw_texture_rect_region(card.face, frame, Rect2(card.face.get_size() * 0.08, card.face.get_size() * 0.84), Color(1, 1, 1, leave))
			indent = 80.0
		_text(at + Vector2(indent, extent + 2), str(card.title), extent, Color(INK, leave), Paper.display_font())
		_text(at + Vector2(indent, extent + 25), str(card.line), 17, Color(accent, leave))


func _draw_found(area: Vector2) -> void:
	for index in range(_found.size()):
		var row := _found[index]
		var enter := clampf(float(row.age) / 0.14, 0.0, 1.0)
		var leave := clampf((2.6 - float(row.age)) / 0.4, 0.0, 1.0)
		var at := Vector2(28 - (1.0 - enter) * 260, area.y - 128 - index * 74)
		draw_rect(Rect2(at, Vector2(320, 62)), Color("#ece4cf", 0.95 * leave))
		draw_rect(Rect2(at + Vector2(8, 8), Vector2(38, 46)), Color("#23282b", leave))
		draw_circle(at + Vector2(27, 25), 8, Color("#8f959a", leave))
		draw_rect(Rect2(at + Vector2(16, 36), Vector2(22, 16)), Color("#8f959a", leave))
		draw_string(Paper.font(), at + Vector2(58, 27), str(row.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#17120d", leave))
		draw_string(Paper.font(), at + Vector2(58, 49), str(row.line), HORIZONTAL_ALIGNMENT_LEFT, 254, 14, Color("#6a5a48", leave))


func _draw_reward(area: Vector2) -> void:
	_text(Vector2(area.x - 190, 44), "零件 %d" % model.parts, 20, Color("#ffb45a"))
	_text(Vector2(area.x - 100, 44), "底片 %d" % model.film, 20, COLD)
	var note: String = model.rule.hud_line()
	if not note.is_empty(): _text(Vector2(area.x - 420, 76), note, 20, accent, null, HORIZONTAL_ALIGNMENT_RIGHT, 392)
