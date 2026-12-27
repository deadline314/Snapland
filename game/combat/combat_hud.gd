extends Control
## The fight's readouts, made of things a photographer carries: health is a strip
## of film out of its can, every frame a picture of the hero in this very place,
## that burns from the right and develops again; exposures are wet prints; the
## combo sits in a lens ring that runs out. The parts are painted
## (combat_prints.gd); this places them in one pass.

const Paper = preload("res://game/ui/paper_ui.gd")
const Pad = preload("res://game/combat/combat_input.gd")
const Prints = preload("res://game/combat/combat_prints.gd")
const FACES := "res://assets/combat/portraits/%s.webp"
const Enemies = preload("res://game/combat/data/enemies.gd")
const Actor = preload("res://game/combat/combat_actor.gd")
const State = Actor.State
const INK := Color("#e9e2cf")
const DIM := Color("#e9e2cf", 0.45)
const PRINT_INK := Color("#2b2125")
const RED := Color("#ff4a36")
const COLD := Color("#6fdcff")
const FRAMES := 10
const CARD_SECONDS := 1.6
## Where the film lies, and its first picture on it.
const STRIP := Vector2(92, 14)
const WINDOW := Rect2(98, 26, 28, 34)
const PITCH := 31.0
const CARDS := Vector2(102, 74)
const CARD_PITCH := 24.0
const OWN := 1.16

var model: Object
var stage: Object
var accent := Color("#ffb262")
var calm := false
var _shown_hp := 100.0
var _last_hp := 100.0
var _burn := 0.0
## A picture coming back: from which health it develops, and how white it still is.
var _develop := 0.0
var _healed_from := 0.0
var _place := 0
var _base := Transform2D.IDENTITY
var _combo_pop := 0.0
var _combo_shown := 0
var _combo_flash := 0.0
var _last_combo := 0
var _last_combo_life := 0.0
var _clock := 0.0
var _cards: Array[Dictionary] = []
var _intro := ""
var _intro_age := 0.0
## What a boss is saying while everybody waits for him.
var _line := ""
var _line_age := 0.0
var _intro_face: Texture2D
var _cue := ""
var _cue_life := 0.0
var _boss: Actor
var _boss_hp := 1.0
var _boss_face: Texture2D
## The result page shows how he stands, so his bar down here is not needed.
var boss_told := false:
	set(value):
		boss_told = value
		queue_redraw()
var _hint := ""
var _hint_life := 0.0
var _exposure_pop := 0.0
var _seen_exposures := -1
var _found: Array[Dictionary] = []
var _odds := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func begin(simulation: Object, picture: Object) -> void:
	model = simulation
	stage = picture
	_shown_hp = model.hero.hp
	_last_hp = _shown_hp
	_burn = 0.0
	_develop = 0.0
	_place = Prints.place_of(str(stage.arena.row.backdrop))
	_combo_shown = 0
	_last_combo_life = 0.0
	_cards.clear()
	_found.clear()
	_cue_life = 0.0
	_hint_life = 0.0
	_boss = null
	boss_told = false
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


## A line of his at the foot of the picture, like a film's; "" ends it.
func boss_line(text: String) -> void:
	_line = text
	_line_age = 0.0
	queue_redraw()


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
	_line_age += real
	var hp: float = model.hero.hp
	# Only a new loss lights the film again, or it would never burn out.
	if hp < _last_hp - 0.01: _burn = 1.0
	_last_hp = hp
	_burn = maxf(0.0, _burn - real * 1.6)
	if _burn <= 0.35 and hp < _shown_hp: _shown_hp = move_toward(_shown_hp, hp, real * 90.0)
	_develop = maxf(0.0, _develop - real * 1.5)
	if hp > _shown_hp:
		# Small drips of health share one developing picture.
		if _develop <= 0.0: _healed_from = _shown_hp
		if hp - _shown_hp > 0.5: _develop = 1.0
		_shown_hp = hp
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
	if _boss == null: _boss_face = null
	elif _boss_face == null: _boss_face = _face(_boss.kind)
	if _boss != null: _boss_hp = move_toward(_boss_hp, _boss.hp / _boss.hp_max, real * 0.4)
	queue_redraw()


func _draw() -> void:
	if model == null or size.y < 2.0: return
	var unit := size.y / 720.0
	_base = Transform2D.IDENTITY.scaled(Vector2.ONE * unit)
	_turn()
	var area := size / unit
	if not _intro.is_empty():
		_draw_intro(area)
		return
	if not _line.is_empty():
		# Nothing but him and what he says.
		var alpha := clampf((_line_age - 0.45) / 0.2, 0.0, 1.0)
		if alpha > 0.0: _text(Vector2(40, area.y * 0.958), _line, 28, Color(INK, alpha), null, HORIZONTAL_ALIGNMENT_CENTER, area.x - 80)
		return
	# The hero's own things are a size larger than the rest.
	var plain := _base
	_base = plain * Transform2D(0.0, Vector2.ONE * OWN, 0.0, Vector2(2, 2))
	_turn()
	_draw_film()
	_draw_exposures()
	_base = plain
	_turn()
	_draw_combo(area)
	if _boss != null and not boss_told: _draw_boss(area)
	_draw_prompt(area, unit)
	_draw_cue(area)
	_draw_cards(area)
	_draw_found(area)
	_draw_reward(area)
	if _hint_life > 0.0: _plate(Vector2(area.x * 0.5, area.y - (58 if _boss == null else 158)), _hint, 20, INK, clampf(_hint_life * 2.0, 0.0, 1.0))


## Draws what follows turned round a point; without arguments, straight again.
func _turn(centre := Vector2.ZERO, angle := 0.0, grow := 1.0) -> void:
	draw_set_transform_matrix(_base * Transform2D(angle, Vector2.ONE * grow, 0.0, centre))


func _wide(words: String, extent: int, font: Font = null) -> float:
	return (font if font != null else Paper.font()).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, extent).x


func _text(at: Vector2, words: String, extent: int, color: Color, font: Font = null, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var face := font if font != null else Paper.font()
	draw_string_outline(face, at, words, align, width, extent, maxi(3, int(extent * 0.22)), Color(0.01, 0.02, 0.03, color.a * 0.9))
	draw_string(face, at, words, align, width, extent, color)


func _plain(at: Vector2, words: String, extent: int, color: Color, font: Font = null) -> void:
	draw_string(font if font != null else Paper.font(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, extent, color)


## One key of the keyboard or pad with its name on it. Returns how wide it is.
func _key(at: Vector2, words: String, alpha := 1.0) -> float:
	const EXTENT := 17
	var letters := _wide(words, EXTENT)
	var wide := maxf(25.0, letters + 14.0)
	Prints.card(self, "key", Rect2(at, Vector2(wide, 26)), Color(1, 1, 1, alpha))
	_plain(at + Vector2((wide - letters) * 0.5, 17), words, EXTENT, Color(PRINT_INK, alpha))
	return wide


## Small print follows the text size chosen in the settings.
func _sized(extent: int) -> int:
	return int(extent * clampf(Paper.text_scale(), 1.0, 1.25))


func _plate(centre: Vector2, words: String, extent: int, color: Color, alpha := 1.0) -> void:
	extent = _sized(extent)
	var wide := _wide(words, extent)
	var box := Rect2(centre.x - wide * 0.5 - 22, centre.y - extent, wide + 44, extent * 2.0)
	Prints.card(self, "board", box, Color(1, 1, 1, alpha))
	Prints.put(self, "corner", box.position - Vector2(3, 3), Color(accent, alpha))
	_plain(Vector2(centre.x - wide * 0.5, centre.y + extent * 0.36), words, extent, Color(color, alpha))


## Health. Lost pictures are burnt out of the film; the one being lost glows.
func _draw_film() -> void:
	var low: bool = model.hero.hp <= 30.0
	var shake := Vector2.ZERO if calm else Vector2(sin(_clock * 71.0), sin(_clock * 53.0 + 1.0)) * 2.4 * _burn * _burn
	var per: float = model.hero.hp_max / FRAMES
	# In the red the film is only seen by the dark-room lamp.
	var lamp := 0.0 if not low else (0.8 if calm else 0.68 + 0.32 * sin(_clock * 7.0))
	var tint := Color.WHITE.lerp(Color(1.0, 0.46, 0.38), lamp)
	Prints.put(self, "strip", STRIP + shake, tint)
	for index in range(FRAMES):
		var window := Rect2(WINDOW.position + Vector2(index * PITCH, 0) + shake, WINDOW.size)
		var share := clampf((model.hero.hp - index * per) / per, 0.0, 1.0)
		var trail := clampf((_shown_hp - index * per) / per, 0.0, 1.0)
		if share < 1.0: Prints.fill(self, "burnt%d" % (index % 4), window)
		if trail > share: Prints.shot(self, _place, index, window, share, trail, Color(1.5, 0.62 + 0.5 * _burn, 0.3 + 0.3 * _burn, 0.95))
		Prints.shot(self, _place, index, window, 0.0, share, tint)
		if _develop > 0.0 and share > 0.0 and (index + 1) * per > _healed_from:
			var from := clampf((_healed_from - index * per) / per, 0.0, share)
			draw_rect(Rect2(window.position + Vector2(window.size.x * from, 0), Vector2(window.size.x * (share - from), window.size.y)), Color(0.86, 0.97, 1.0, _develop * 0.9))
		var edge := trail if trail > share else share
		if edge > 0.0 and edge < 1.0 or trail > share:
			var heat := 1.0 if trail > share else 0.5 + (0.0 if calm else 0.14 * sin(_clock * 4.0 + index))
			Prints.put(self, "ember", window.position + Vector2(window.size.x * edge - 7.0, 0), Color(1, 1, 1, heat))
	Prints.put(self, "cassette", Vector2(64, 5) + shake * 0.4)
	var face := "face"
	if _burn > 0.0 or low: face = "face_hurt"
	elif _exposure_pop > 0.0 or model.ultimate_ready(): face = "face_flash"
	var flinch := 0.0 if calm else -0.16 * _burn
	var extent := Prints.size(face)
	_turn(Vector2(44, 46) + shake * 1.4, flinch, 1.0 if calm else 1.0 + 0.1 * _burn)
	Prints.put(self, face, -extent * 0.5, Color.WHITE.lerp(Color(1.0, 0.6, 0.52), maxf(lamp, _burn * 0.8)))
	_turn()


func _draw_exposures() -> void:
	for index in range(model.exposure_cap):
		var at := CARDS + Vector2(index * CARD_PITCH, 0)
		var full: bool = index < model.exposures
		var extent := Prints.size("card")
		# They lie the way they were dropped; the newest one lands.
		var newest: bool = full and index == model.exposures - 1
		var drop := 0.0 if calm or not newest else _exposure_pop
		_turn(at + extent * 0.5 - Vector2(0, drop * 5.0), 0.0 if not full else [-0.05, 0.04, -0.03, 0.06, -0.04][index % 5], 1.0 + drop * 0.22)
		Prints.put(self, "card" if full else "slot", -extent * 0.5)
	_turn()
	if model.ultimate().is_empty(): return
	var tube := CARDS + Vector2(model.exposure_cap * CARD_PITCH + 6, 4)
	Prints.put(self, "tube", tube)
	var ready: bool = model.ultimate_ready()
	var tone := accent.lightened(0.12)
	if ready: tone = tone.lerp(Color.WHITE, 0.45 if calm else 0.4 + 0.35 * sin(_clock * 9.0))
	Prints.fill(self, "charge", Rect2(tube + Vector2(7, 6), Vector2(121, 8)), clampf(model.power / 100.0, 0.0, 1.0), tone)
	if not ready: return
	var at := tube + Vector2(138, -2)
	at.x += _key(at, Pad.label("light")) + 4.0
	_text(at + Vector2(0, 18), "＋", 17, INK)
	at.x += 21.0
	_key(at, Pad.label("heavy"))


func _draw_combo(area: Vector2) -> void:
	var at := Vector2(area.x - 100, 172)
	if model.combo >= 2:
		var share := clampf(float(model.combo_ticks) / 150.0, 0.0, 1.0)
		var heat := clampf(model.combo / 30.0, 0.0, 1.0)
		var tone := INK.lerp(accent, minf(1.0, heat * 2.0)).lerp(RED, maxf(0.0, heat * 2.0 - 1.0))
		Prints.put(self, "dial", at - Prints.size("dial") * 0.5)
		if share > 0.01:
			draw_arc(at, 53.3, -PI * 0.5, -PI * 0.5 + TAU * share, 64, Color(tone, 0.35), 6.0, true)
			draw_arc(at, 53.3, -PI * 0.5, -PI * 0.5 + TAU * share, 64, tone, 3.2, true)
		var extent := int(44 + (0.0 if calm else _combo_pop * 18))
		var words := str(model.combo)
		_text(at + Vector2(-_wide(words, extent, Paper.numeral_font()) * 0.5, extent * 0.27), words, extent, tone, Paper.numeral_font())
		_text(at + Vector2(-_wide("連段", 16) * 0.5, 34), "連段", 16, Color(tone, 0.9))
	elif _last_combo_life > 0.0:
		var words := "%d 連段" % _last_combo
		_text(at + Vector2(-_wide(words, 26) * 0.5, 12 - (0.0 if calm else (1.0 - _last_combo_life) * 16)), words, 26, Color(INK, _last_combo_life * 0.7))


func _draw_boss(area: Vector2) -> void:
	var wide := minf(720.0, area.x - 320.0)
	var at := Vector2((area.x - wide) * 0.5 + 30, area.y - 60)
	var inner := Rect2(at + Vector2(5, 3.5), Vector2(wide - 13, 12))
	Prints.fill(self, "gauge", Rect2(at - Vector2(3, 4), Vector2(wide + 4, 30)))
	Prints.fill(self, "red", inner, clampf(_boss_hp, 0.0, 1.0), Color("#ffcfa6"))
	Prints.fill(self, "red", inner, clampf(_boss.hp / _boss.hp_max, 0.0, 1.0), RED)
	var poise := clampf(1.0 - _boss.poise / _boss.poise_max, 0.0, 1.0)
	Prints.fill(self, "charge", Rect2(at + Vector2(5, 23), Vector2(wide - 13, 4)), poise, accent)
	for gate: float in _boss.body.get("phases", []): Prints.put(self, "pin", inner.position + Vector2(inner.size.x * gate - 5, -7))
	_text(at + Vector2(46, -12), str(_boss.body.name), 24, INK, Paper.display_font())
	_text(at + Vector2(0, -12), str(_boss.body.get("title", "")), _sized(16), Color(INK, 0.7), null, HORIZONTAL_ALIGNMENT_RIGHT, wide - 4)
	if _boss_face == null: return
	_turn(at + Vector2(0, -8), -0.07)
	_print(_boss_face, Rect2(-36, -40, 72, 80))
	_turn()


## A machine's picture as a paper print with a white edge.
func _print(face: Texture2D, box: Rect2, alpha := 1.0) -> void:
	Prints.card(self, "paper", box, Color(1, 1, 1, alpha))
	var window := Rect2(box.position + Vector2(5, 5), Vector2(box.size.x - 10, box.size.x - 10))
	Prints.fill(self, "slot", window.grow(1.0), 1.0, Color(1.5, 1.6, 1.8, alpha))
	draw_texture_rect_region(face, window, Rect2(face.get_size() * 0.08, face.get_size() * 0.84), Color(1, 1, 1, alpha))


## Over a foe on its knees: the two ways this can end.
func _draw_prompt(area: Vector2, unit: float) -> void:
	var foe: Actor = model.finisher_prompt()
	if foe == null or stage == null: return
	var spot: Vector2 = _screen(foe.pos + Vector3(0, foe.height + 0.45, 0), area)
	var left := _tag_wide(Pad.label("heavy"), "拆成零件")
	var right := _tag_wide(Pad.label("shutter"), "拍照救人")
	var reach := maxf(left, right) + 16.0
	spot = Vector2(clampf(spot.x, reach, area.x - reach), clampf(spot.y, 130.0, area.y - 120.0))
	_tag(spot - Vector2(left * 0.5 + 6.0, 0), Pad.label("heavy"), "拆成零件", Color("#ffb45a"))
	_tag(spot + Vector2(right * 0.5 + 6.0, 0), Pad.label("shutter"), "拍照救人", COLD)


func _tag_wide(key: String, words: String) -> float:
	return maxf(25.0, _wide(key, 17) + 14.0) + 32.0 + _wide(words, 20)


func _tag(centre: Vector2, key: String, words: String, tone: Color) -> void:
	var cap := maxf(25.0, _wide(key, 17) + 14.0)
	var wide := cap + 8.0 + _wide(words, 20)
	var box := Rect2(centre - Vector2(wide * 0.5 + 12, 21), Vector2(wide + 24, 42))
	Prints.card(self, "board", box)
	Prints.put(self, "corner", box.position - Vector2(3, 3), tone)
	_key(box.position + Vector2(12, 8), key)
	_plain(centre + Vector2(-wide * 0.5 + cap + 8, 7), words, 20, tone.lightened(0.35))


func _screen(world: Vector3, area: Vector2) -> Vector2:
	var view: Vector2 = Vector2(stage.camera.get_viewport().size)
	if view.x <= 0.0: return area * 0.5
	return stage.camera.unproject_position(world) / view * area


func _draw_cue(area: Vector2) -> void:
	if _cue_life <= 0.0: return
	var alpha := clampf(_cue_life * 3.0, 0.0, 1.0)
	var wide := _wide(_cue, 50, Paper.display_font())
	# A clapperboard: its sticks repeat along the top.
	var box := Rect2(area.x * 0.5 - wide * 0.5 - 40, 122, wide + 80, 82)
	Prints.card(self, "board", box, Color(1, 1, 1, alpha))
	var sticks := Prints.size("stripes")
	var at := 0.0
	while at < box.size.x:
		var share := minf(1.0, (box.size.x - at) / sticks.x)
		Prints.fill(self, "stripes", Rect2(box.position + Vector2(at, -4), sticks), share, Color(1, 1, 1, alpha))
		at += sticks.x
	_plain(Vector2(area.x * 0.5 - wide * 0.5, 184), _cue, 50, Color(accent.lightened(0.15), alpha), Paper.display_font())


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


## Who just walked in: a print of the face clipped to a dark card.
func _draw_cards(area: Vector2) -> void:
	for index in range(_cards.size()):
		var card := _cards[index]
		var enter := 1.0 if calm else ease(clampf(float(card.age) / 0.14, 0.0, 1.0), 0.4)
		var leave := clampf((CARD_SECONDS - float(card.age)) / 0.2, 0.0, 1.0)
		var extent := 40 if card.boss else 27
		var small := _sized(17)
		var tall := extent + small + 23.0
		var indent := 24.0 if card.face == null else 90.0
		var wide := maxf(560.0 if card.boss else 360.0, indent + maxf(_wide(str(card.title), extent, Paper.display_font()), _wide(str(card.line), small)) + 26.0)
		var at := Vector2(area.x - wide - 28 + (1.0 - enter) * 220, area.y - (168 if _boss == null else 268) - index * 88)
		if card.boss: at = Vector2((area.x - wide) * 0.5 + (1.0 - enter) * 260, area.y * 0.4)
		Prints.card(self, "board", Rect2(at, Vector2(wide, tall)), Color(1, 1, 1, leave))
		Prints.put(self, "corner", at - Vector2(3, 3), Color(RED, leave))
		if card.face != null:
			_turn(at + Vector2(44, tall * 0.5 - 2), -0.06)
			_print(card.face, Rect2(-34, -37, 68, 74), leave)
			_turn()
		_plain(at + Vector2(indent, extent + 5), str(card.title), extent, Color(INK, leave), Paper.display_font())
		_plain(at + Vector2(indent, extent + small + 11), str(card.line), small, Color(accent.lightened(0.2), leave))


## A name that came back: a print and a line in the register.
func _draw_found(area: Vector2) -> void:
	for index in range(_found.size()):
		var row := _found[index]
		var enter := 1.0 if calm else ease(clampf(float(row.age) / 0.16, 0.0, 1.0), 0.4)
		var leave := clampf((2.6 - float(row.age)) / 0.4, 0.0, 1.0)
		var at := Vector2(28 - (1.0 - enter) * 340, area.y - 134 - index * 80)
		Prints.card(self, "paper", Rect2(at, Vector2(330, 66)), Color(1, 1, 1, leave))
		_turn(at + Vector2(31, 33), -0.07, 1.75)
		Prints.put(self, "card", -Prints.size("card") * 0.5, Color(1, 1, 1, leave))
		_turn()
		_plain(at + Vector2(64, 30), str(row.name), 22, Color(PRINT_INK, leave))
		draw_string(Paper.font(), at + Vector2(64, 52), str(row.line), HORIZONTAL_ALIGNMENT_LEFT, 256, _sized(14), Color("#6a5a48", leave))


func _draw_reward(area: Vector2) -> void:
	var parts := str(model.parts)
	var film := str(model.film)
	var wide := 84.0 + _wide(parts, 21) + _wide(film, 21)
	var box := Rect2(area.x - wide - 26, 22, wide, 38)
	Prints.card(self, "board", box)
	Prints.put(self, "part", box.position + Vector2(8, 6))
	_plain(box.position + Vector2(36, 26), parts, 21, Color("#ffc47e"))
	var next := box.position.x + 46 + _wide(parts, 21)
	Prints.put(self, "film", Vector2(next, box.position.y + 6))
	_plain(Vector2(next + 28, box.position.y + 26), film, 21, COLD)
	var note: String = model.rule.hud_line()
	if note.is_empty(): return
	var long := _wide(note, 19)
	var chip := Rect2(area.x - long - 56, 68, long + 30, 32)
	Prints.card(self, "board", chip)
	_plain(chip.position + Vector2(15, 23), note, 19, accent.lightened(0.15))
