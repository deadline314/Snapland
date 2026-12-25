extends Control
## The one place where a minigame gets its weight: hit-stop, shake, zoom kick,
## edge glow, number pops, streaks, near misses, the last seconds and the verdict.
##
## Every game gets it for free. The session reports score, mistakes and the
## clock; this layer works out what just happened and how heavy it was. A driver
## that knows more can say so with `feel(kind, strength, at)` (arcade_driver.gd).
## All weights live in game/data/minigame_feel.json, so tuning needs no code.
##
## Decoration only. It never touches score, rules or input; hit-stop shortens
## the time handed to the game, so the round clock and the rules hold together.
## With reduced motion nothing moves or stops: glow, numbers and sound remain.
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const PhotoSheet = preload("res://game/ui/photo_sheet.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Rumble := preload("res://game/ui/pad_rumble.gd")
const DATA := "res://game/data/minigame_feel.json"
const DESIGN := Vector2(1280, 720)

const HIT := Color("#ffc65c")
const MISS := Color("#ff4b57")
const NEAR := Color("#7fe3ee")
const COLD := Color("#e9f1ec")
const INK := Color("#07090f")
const MEDALS: Array[Color] = [Color("#8a93a0"), Color("#d98a52"), Color("#cfd9e2"), Color("#ffd166")]

## Where an offer stands when the game has no better place for it, and the band of
## the canvas it may use: clear of the score above and the keys below.
const OFFER_SPOT := Vector2(640, 236)
const OFFER_AREA := Rect2(24, 134, 1232, 566)
const OFFER_TALL := 42.0

const POPS := 8
const PUFFS := 28
const PUFF_SECONDS := 0.5
const POP_SECONDS := 0.85
const TRAUMA_FADE := 3.0
const PUNCH_FADE := 9.0
const FLASH_FADE := 2.8
const SPLIT_FADE := 4.5
const STATIC_FLASH_SECONDS := 0.4
const MAX_SHAKE := 11.0
const MAX_TILT := 0.008
## Longest total time one second of play may lose to hit-stop, so a flood of
## hits can never turn a round into slow motion.
const STOP_BUDGET := 0.22

class Pop:
	var text := ""
	var amount := 0
	var at := Vector2.ZERO
	var age := 99.0
	var color := COLD
	var weight := 1.0

class Speck:
	var at := Vector2.ZERO
	var drift := Vector2.ZERO
	var age := 9.0

static var _table: Dictionary = {}

## Read by the session each frame and handed to the shared air.
var flash := 0.0
var flash_color := HIT
var split := 0.0
var alarm := 0.0
var streak := 0
## Where numbers pop on the 1280 x 720 canvas; the session keeps it current.
var anchor := Vector2(640, 236)

var _rules: Dictionary = {}
var _steps: Array = []
var _flow_seconds := 0.17
var _steady := false
var _reduced := false
var _score := 0
var _mistakes := 0
var _second := -1
var _since_gain := 99.0
var _typical := 100.0
var _trauma := 0.0
var _punch := 0.0
var _stop := 0.0
var _slow_scale := 1.0
var _slow := 0.0
var _budget := STOP_BUDGET
var _static_left := 0.0
var _clock := 0.0
var _streak_age := 99.0
var _verdict := ""
var _verdict_tier := 0
var _verdict_age := 99.0
var _pops: Array[Pop] = []
var _next_pop := 0
var _puffs: Array[Speck] = []
var _next_puff := 0
var _offer := ""
var _offer_tone := HIT
var _offer_age := 9.0
var _offer_at := OFFER_SPOT
var _offer_goal := OFFER_SPOT
var _live_pop: Pop
## Points, streaks and the verdict go on a sheet that photos leave out.
var _pen: CanvasItem = self
var _numerals: Font
var _display: Font


func _init() -> void:
	name = "MinigameFeel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in POPS: _pops.append(Pop.new())
	for index in PUFFS: _puffs.append(Speck.new())
	PhotoSheet.over(self, _paint_sheet)


static func table() -> Dictionary:
	if _table.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_table = parsed if parsed is Dictionary else {}
		if _table.is_empty(): push_warning("Minigame feel table is missing; feedback falls back to a plain glow.")
	return _table


## Start a round of `mode`. `gold` is the score a very good round reaches; it
## scales what counts as a light or a heavy hit.
func configure(mode: String, gold: float, reduced_motion: bool, score := 0, mistakes := 0) -> void:
	var source := table()
	_rules = (source.get("base", {}) as Dictionary).duplicate(true)
	var own: Dictionary = (source.get("modes", {}) as Dictionary).get(mode, {})
	for kind: String in own:
		if own[kind] is Dictionary and _rules.has(kind): (_rules[kind] as Dictionary).merge(own[kind], true)
	_steady = bool(own.get("steady_clock", false))
	_steps = source.get("streak_steps", [5, 10, 20])
	_flow_seconds = float(source.get("flow_seconds", 0.17))
	_reduced = reduced_motion
	_typical = maxf(1.0, gold / 12.0)
	reset(score, mistakes)


func reset(score := 0, mistakes := 0) -> void:
	_score = score
	_mistakes = mistakes
	_second = -1
	_since_gain = 99.0
	streak = 0
	flash = 0.0
	split = 0.0
	alarm = 0.0
	_trauma = 0.0
	_punch = 0.0
	_stop = 0.0
	_slow = 0.0
	_budget = STOP_BUDGET
	_static_left = 0.0
	_streak_age = 99.0
	_live_pop = null
	_verdict = ""
	for pop in _pops: pop.age = 99.0
	for speck in _puffs: speck.age = 9.0
	_offer = ""
	queue_redraw()


## True when things may move; reduced motion and headless runs stay still.
func moving() -> bool:
	return PaperMotion.enabled() and not _reduced


## The share of `delta` the game may play this frame.
func filter(delta: float) -> float:
	if not is_finite(delta) or delta <= 0.0: return delta
	_budget = minf(STOP_BUDGET, _budget + delta * STOP_BUDGET)
	if _stop > 0.0:
		var held := minf(_stop, delta)
		_stop -= held
		return delta - held
	if _slow > 0.0:
		_slow = maxf(0.0, _slow - delta)
		return delta * _slow_scale
	return delta


## Report the state of the round. `remaining` below zero means no clock is running.
## `spoken` is true when the game already printed the amount itself.
func observe(score: int, mistakes: int, remaining: float, spoken := false) -> void:
	if score > _score: _gained(score - _score, spoken)
	elif score < _score and mistakes == _mistakes: _pop("−%d" % (_score - score), MISS, 0.8)
	if mistakes > _mistakes:
		streak = 0
		cue(&"miss", 1.0)
	_score = score
	_mistakes = mistakes
	var warning: Dictionary = _rules.get("warning", {})
	var left := ceili(remaining) if remaining > 0.0 else -1
	if left != _second:
		if left > 0 and left <= int(warning.get("seconds", 5)):
			alarm = float(warning.get("alarm", 0.5)) * lerpf(1.0, 0.55, float(left - 1) / 5.0)
			_play(warning)
		_second = left


func _gained(amount: int, spoken: bool) -> void:
	# A game that pays a little every frame flows; it should glow, not stutter.
	var flowing := _since_gain < _flow_seconds
	_since_gain = 0.0
	if flowing:
		if _live_pop != null and _live_pop.age < POP_SECONDS * 0.7:
			_live_pop.amount += amount
			_live_pop.text = "+%d" % _live_pop.amount
			_live_pop.age = minf(_live_pop.age, 0.16)
		_glow(HIT, 0.2)
		return
	streak += 1
	var weight := clampf(amount / _typical, 0.35, 2.0)
	var stepped := _steps.any(func(step: Variant) -> bool: return int(step) == streak)
	cue(&"big" if weight >= 1.55 else &"hit", weight)
	if stepped: cue(&"streak", 1.0)
	if streak >= 3: _streak_age = 0.0
	if not spoken:
		_live_pop = _pop("+%d" % amount, HIT if weight >= 1.0 else COLD, weight)
		_live_pop.amount = amount


## Fire one weighted moment. Kinds are the keys of the data table.
func cue(kind: StringName, strength := 1.0, at := Vector2.INF) -> void:
	var rule: Dictionary = _rules.get(String(kind), {})
	if rule.is_empty(): return
	var force := clampf(strength, 0.3, 1.6)
	var tone := HIT
	match kind:
		&"miss", &"medal_0": tone = MISS
		&"near": tone = NEAR
		&"frame": tone = COLD
		&"medal_1", &"medal_2", &"medal_3": tone = MEDALS[int(String(kind).right(1))]
	_glow(tone, float(rule.get("flash", 0.0)) * minf(force, 1.2))
	if kind == &"near": _pop("好險", NEAR, 0.9, at)
	_play(rule, force)
	if not _reduced: Rumble.play(rule.get("rumble", []), force)
	if not moving(): return
	split = maxf(split, float(rule.get("split", 0.0)) * minf(force, 1.0))
	_trauma = minf(1.0, _trauma + float(rule.get("trauma", 0.0)) * force)
	_punch = clampf(_punch + float(rule.get("punch", 0.0)) * force, -0.05, 0.05)
	if not _steady:
		var hold := minf(float(rule.get("stop", 0.0)) * force, _budget)
		_stop = maxf(_stop, hold)
		_budget -= hold
		var slow: Array = rule.get("slow", [])
		if slow.size() == 2:
			_slow_scale = float(slow[0])
			_slow = float(slow[1])


## The last word on a round of an older game: the picture stops, a stamp lands.
func verdict(success: bool, gold: bool) -> void:
	_verdict = "全拿" if gold else ("過關" if success else "沒過關")
	_verdict_tier = 3 if gold else (1 if success else 0)
	_verdict_age = 0.0
	streak = 0
	cue(StringName("medal_%d" % _verdict_tier))


## The standing offer (or bad news) of this moment, on a small plate with its middle
## at `at`. A new offer opens there; one that stands already glides along.
func set_offer(text: String, tone: Color, at := OFFER_SPOT) -> void:
	if at != _offer_goal:
		_offer_goal = at
		if not text.is_empty(): queue_redraw()
	if _offer.is_empty(): _offer_at = at
	if text == _offer and tone == _offer_tone: return
	# Counting numbers tick quietly; a new kind of offer pops.
	if text.left(2) != _offer.left(2): _offer_age = 0.0
	_offer = text
	_offer_tone = tone
	queue_redraw()


## The middle of an offer right above `thing`, or right below it where `top` leaves no room.
static func beside(thing: Rect2, top := OFFER_AREA.position.y) -> Vector2:
	const GAP := OFFER_TALL * 0.5 + 12.0
	var above := thing.position.y - GAP
	return Vector2(thing.get_center().x, above if above - OFFER_TALL * 0.5 >= top else thing.end.y + GAP)


## A burst of leaking air from `at` towards `aim` (length is its force).
func puff(at: Vector2, aim: Vector2) -> void:
	if not moving(): return
	for index in 2:
		var speck := _puffs[_next_puff]
		_next_puff = (_next_puff + 1) % PUFFS
		speck.at = at + aim * 30.0
		speck.drift = (aim.rotated(sin(_clock * 57.0 + index * 2.1) * 0.45)) * (150.0 + 60.0 * index)
		speck.age = 0.0


## Seconds of weight a finished round deserves before the result page opens.
func outro_seconds() -> float:
	return 0.95 if moving() else 0.0


## Move the game picture. The picture is scaled about the canvas centre so a
## punch never slides it.
func apply(picture: Control, rest: Vector2, rest_scale: Vector2) -> void:
	var strength := _trauma * _trauma
	var zoom := 1.0 + _punch
	var sway := Vector2(sin(_clock * 71.0) + 0.5 * sin(_clock * 113.0), cos(_clock * 89.0)) * strength * MAX_SHAKE
	var centre := DESIGN * 0.5 * rest_scale
	picture.scale = rest_scale * zoom
	picture.rotation = sin(_clock * 53.0) * strength * MAX_TILT
	picture.position = rest + sway + centre - (centre * zoom).rotated(picture.rotation)


func calm() -> bool:
	return is_zero_approx(_trauma) and is_zero_approx(_punch)


func _glow(tone: Color, amount: float) -> void:
	if amount < flash and tone != MISS: return
	flash_color = tone
	flash = maxf(flash, amount)
	# Without motion the glow holds still briefly instead of pulsing out.
	_static_left = STATIC_FLASH_SECONDS if not moving() else 0.0


func _play(rule: Dictionary, force := 1.0) -> void:
	if not is_inside_tree(): return
	var sounds := CombatAudio.of(self)
	if sounds == null: return
	for layer: Array in rule.get("sound", []):
		sounds.play(StringName(layer[0]), 0.0, float(layer[1]) * force)


func _pop(text: String, color: Color, weight: float, at := Vector2.INF) -> Pop:
	var pop := _pops[_next_pop]
	_next_pop = (_next_pop + 1) % POPS
	pop.text = text
	pop.amount = 0
	pop.age = 0.0
	pop.color = color
	pop.weight = weight
	# Neighbouring pops fan out instead of printing over each other.
	pop.at = at if at.is_finite() else anchor + Vector2(118.0 + 34.0 * float(_next_pop % 3), -26.0 - 22.0 * float(_next_pop % 2))
	pop.at.x = minf(pop.at.x, 1190.0)
	return pop


func _process(delta: float) -> void:
	advance(delta)


## Age every effect. Separate from _process so a test can step it.
func advance(delta: float) -> void:
	var step := clampf(delta, 0.0, 0.1)
	_clock += step
	_since_gain += maxf(delta, 0.0)
	_streak_age += step
	alarm = maxf(0.0, alarm - step * 0.75)
	if _static_left > 0.0:
		_static_left -= step
		if _static_left <= 0.0: flash = 0.0
	else:
		flash = maxf(0.0, flash - step * FLASH_FADE)
	split = maxf(0.0, split - step * SPLIT_FADE)
	_trauma = maxf(0.0, _trauma - step * TRAUMA_FADE)
	_punch = move_toward(_punch * exp(-step * PUNCH_FADE), 0.0, 0.00002)
	_verdict_age += step
	var alive := _streak_age < 2.1 or not _verdict.is_empty()
	for pop in _pops:
		if pop.age <= POP_SECONDS:
			pop.age += step
			alive = true
	for speck in _puffs:
		if speck.age < PUFF_SECONDS:
			speck.age += step
			speck.at += speck.drift * step
			alive = true
	_offer_age += step
	if _offer_at != _offer_goal:
		_offer_at = _offer_at.lerp(_offer_goal, 1.0 - exp(-step * 16.0)) if moving() and _offer_at.distance_to(_offer_goal) > 0.5 else _offer_goal
		alive = alive or not _offer.is_empty()
	if alive or _offer_age < 0.4: queue_redraw()


func _draw() -> void:
	if not PaperMotion.has_display(): return
	if _numerals == null:
		_numerals = Paper.numeral_font()
		_display = Paper.display_font()
	var factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	if factor <= 0.0: return
	var origin := (size - DESIGN * factor) * 0.5
	_draw_pops(origin, factor, true)
	for speck in _puffs:
		if speck.age >= PUFF_SECONDS: continue
		draw_set_transform(origin + speck.at * factor, 0.0, Vector2.ONE * factor)
		var side := 5.0 + 12.0 * speck.age / PUFF_SECONDS
		draw_rect(Rect2(-side * 0.5, -side * 0.5, side, side), Color(COLD, 0.55 * (1.0 - speck.age / PUFF_SECONDS)))
	draw_set_transform(Vector2.ZERO)


func _paint_sheet(sheet: CanvasItem) -> void:
	var factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	if _numerals == null or factor <= 0.0: return
	var origin := (size - DESIGN * factor) * 0.5
	_pen = sheet
	_draw_pops(origin, factor, false)
	if streak >= 3 and _streak_age < 2.0:
		var heat := clampf(float(streak) / 20.0, 0.0, 1.0)
		var bump := 1.0 + (0.45 * exp(-_streak_age * 12.0) if moving() else 0.0)
		_stamp("連中 %d" % streak, origin, factor, Vector2(976, 146), 24, COLD.lerp(HIT, heat), bump, 1.0 - smoothstep(1.5, 2.0, _streak_age), _display)
	if not _offer.is_empty() and _verdict.is_empty(): _draw_offer(origin, factor)
	if not _verdict.is_empty(): _draw_verdict(origin, factor)
	_pen = self


## Words such as 好險 are part of the fun and stay in photos; numbers are not.
func _draw_pops(origin: Vector2, factor: float, words: bool) -> void:
	for pop in _pops:
		if pop.age >= POP_SECONDS or pop.text.begins_with("好") != words: continue
		var t := pop.age / POP_SECONDS
		var grow := 1.0
		var rise := 0.0
		if moving():
			grow = 1.0 + 0.7 * exp(-pop.age * 16.0) * cos(pop.age * 22.0)
			rise = -46.0 * (1.0 - pow(1.0 - t, 3.0))
		_stamp(pop.text, origin, factor, pop.at + Vector2(0, rise), roundi(26.0 + 12.0 * minf(pop.weight, 1.6)), pop.color, grow, 1.0 - smoothstep(0.62, 1.0, t))


func _draw_offer(origin: Vector2, factor: float) -> void:
	var extent := _display.get_string_size(_offer, HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
	var grow := 1.0 + (0.35 * exp(-_offer_age * 14.0) if moving() else 0.0)
	var plate := Rect2(-extent.x * 0.5 - 20.0, -OFFER_TALL * 0.5, extent.x + 40.0, OFFER_TALL)
	var room := OFFER_AREA.grow_individual(plate.position.x, plate.position.y, plate.position.x, plate.position.y)
	_pen.draw_set_transform(origin + _offer_at.clamp(room.position, room.end) * factor, 0.0, Vector2.ONE * factor * grow)
	_pen.draw_rect(plate, Color(INK, 0.9))
	_pen.draw_rect(plate, _offer_tone, false, 2.0)
	_pen.draw_rect(Rect2(plate.position, Vector2(6, plate.size.y)), _offer_tone)
	_pen.draw_string(_display, Vector2(-extent.x * 0.5 + 2.0, 9.0), _offer, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, _offer_tone)


## Lights down, then one rubber stamp, slightly crooked, with grit thrown out.
func _draw_verdict(origin: Vector2, factor: float) -> void:
	var landed := clampf(_verdict_age / 0.13, 0.0, 1.0)
	var tone := MEDALS[_verdict_tier] if _verdict_tier > 0 else MISS
	_pen.draw_set_transform(Vector2.ZERO)
	_pen.draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.62 * smoothstep(0.0, 0.1, _verdict_age)))
	var grow := lerpf(2.6, 1.0, landed * landed)
	var centre := origin + Vector2(640, 366) * factor
	_pen.draw_set_transform(centre, deg_to_rad(-5.0), Vector2.ONE * factor * grow)
	var extent := _display.get_string_size(_verdict, HORIZONTAL_ALIGNMENT_LEFT, -1, 96)
	var frame := Rect2(-extent.x * 0.5 - 34.0, -74.0, extent.x + 68.0, 148.0)
	_pen.draw_rect(frame, Color(INK, 0.8 * landed))
	_pen.draw_rect(frame, Color(tone, landed), false, 7.0)
	_pen.draw_rect(frame.grow(-13.0), Color(tone, 0.6 * landed), false, 2.0)
	_pen.draw_string(_display, Vector2(-extent.x * 0.5, 35.0), _verdict, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, Color(tone, landed))
	# Worn patches in the stamp ink.
	for index in 26:
		var key := float(index) * 5.17
		var spot := Vector2(fposmod(sin(key) * 913.7, 1.0), fposmod(sin(key * 2.3) * 517.1, 1.0)) * frame.size + frame.position
		_pen.draw_rect(Rect2(spot.floor(), Vector2(3 + index % 5, 2 + index % 3)), Color(INK, 0.75 * landed))
	if landed < 1.0 or not moving(): return
	var since := _verdict_age - 0.13
	_pen.draw_set_transform(centre, 0.0, Vector2.ONE * factor)
	for index in 34:
		var key := float(index) * 7.31
		var aim := Vector2.from_angle(fposmod(sin(key) * 431.3, 1.0) * TAU) * Vector2(1.5, 0.9)
		var flown := aim * (150.0 + fposmod(sin(key * 3.1) * 77.7, 1.0) * 330.0) * (1.0 - exp(-since * 4.5)) + Vector2(0, 260.0 * since * since)
		_pen.draw_rect(Rect2((aim * 90.0 + flown).floor(), Vector2(3 + index % 4, 3)), Color(tone, 1.0 - smoothstep(0.35, 0.8, since)))


func _stamp(text: String, origin: Vector2, factor: float, at: Vector2, font_size: int, color: Color, grow: float, alpha: float, face: Font = null) -> void:
	var font := face if face != null else (_numerals if not text.begins_with("好") else _display)
	if font == null or alpha <= 0.0: return
	var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	_pen.draw_set_transform(origin + at * factor, 0.0, Vector2.ONE * factor * grow)
	var base := Vector2(-extent.x * 0.5, font_size * 0.36)
	_pen.draw_string_outline(font, base + Vector2(2, 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 9, Color(INK, alpha))
	_pen.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, alpha))
