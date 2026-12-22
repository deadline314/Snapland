extends "res://game/minigames/harbor/harbor_driver.gd"
## 退潮插標: the sea leaves for a few seconds. Run out over the mud, plant
## markers for the smugglers' path and be back on the steps before it returns.
## A marker is worth its distance, and nothing counts until the runner is home.
##
## The horn blows for every tide, real or not. Only a real one sucks the last
## water out and scares the gulls off first. Later tides come back faster, and
## a chest lies where nobody sensible goes; it is heavy.

const View = preload("res://game/minigames/arcade/tide_sandbar_view.gd")
const RUN := 8.4
const LOADED := 6.1
const FAR := 46.0
const FIRST := 7.0
const APART := 3.6
const PLANT := 0.3
const EBB := 1.5
const WARN := 1.25
const CHEST_PAY := 130
const WORTH := 1.35
const BATHED := 1.7
const CLOSE := 3.2
const CLOSE_PAY := 25

## "ebb" the sea runs out, "calm" it stays away, "horn" it is about to come,
## "rush" it comes, "in" it slaps against the steps.
var tide := "in"
var tide_at := 0.0
var sea := 4.0
var real := true
var runner := 0.0
var facing := 1
var walked := 0.0
var flags: Array[float] = []
var planted_at := -99.0
var home_at := -99.0
var chest := -1.0
var loaded := false
var tides := 0
var brought := 0
var lost := 0
var _calm := 5.0
var _fake := false


func _init() -> void:
	verb = "跑出去，再跑回來"
	hint = [["← →", "跑"], ["空白鍵", "插標"]]
	round_seconds = 55.0
	thresholds = [140, 390, 570]
	verdicts = ["標還在，人被拖回來。", "褲管濕到膝蓋。", "回來時潮才剛轉。", "走私的照你的標走，一步都沒濕。"]
	variants = [
		{"id": "honest", "label": "號角不騙人", "calm": 4.6, "fake": 0.0, "rush": 11.5},
		{"id": "wolf", "label": "號角會亂叫", "calm": 3.8, "fake": 0.55, "rush": 11.0},
	]
	participation_buttons = [&"left", &"right", &"action"]
	score_label = "標距"
	view_script = View


func _start() -> void:
	sea = 4.0
	runner = 0.0
	facing = 1
	walked = 0.0
	flags.clear()
	planted_at = -99.0
	home_at = -99.0
	loaded = false
	tides = 0
	brought = 0
	lost = 0
	_leave()


func _leave() -> void:
	tide = "ebb"
	tide_at = clock
	tides += 1
	_calm = maxf(2.2, float(variant.calm) - 0.35 * tides) * rng.randf_range(0.8, 1.35)
	_fake = rng.randf() < float(variant.fake)
	chest = rng.randf_range(30.0, 38.0) if tides % 2 == 0 else -1.0


func rush() -> float:
	return pace(float(variant.rush) + 0.9 * minf(tides, 5))


func _warm_up(delta: float) -> void:
	_sea(delta)


func _advance(delta: float) -> void:
	_sea(delta)
	if down():
		if clock - down_at > BATHED * 0.55: runner = 0.0
		return
	if clock - planted_at < PLANT: return
	var way := axis()
	if way != 0: facing = way
	var speed := LOADED if loaded else RUN
	var step := way * speed * delta
	runner = clampf(runner + step, 0.0, maxf(0.0, FAR + 4.0))
	walked += absf(step)
	if tide != "rush" and tide != "in": runner = minf(runner, maxf(0.0, sea - 0.4))
	if chest > 0.0 and not loaded and absf(chest - runner) < 0.9:
		loaded = true
		chest = -1.0
		sound(72)
		say("好重", true)
	if runner <= 0.35 and (not flags.is_empty() or loaded): _bank()


func _push(button: StringName) -> void:
	if button != &"action" or down() or clock - planted_at < PLANT or runner < FIRST: return
	for spot in flags:
		if absf(spot - runner) < APART:
			sound(1)
			return
	flags.append(runner)
	planted_at = clock
	sound(55 + int(runner * 0.5))


func worth(spot: float) -> int:
	return roundi(spot * WORTH)


func _bank() -> void:
	var total := CHEST_PAY if loaded else 0
	for spot in flags: total += worth(spot)
	brought = flags.size()
	add_score(total, "帶回 %d 支" % brought if not loaded else "箱子也回來了")
	if tide == "rush" and sea < CLOSE * 2.0:
		add_score(CLOSE_PAY)
		feel(&"near", 1.0, Vector2(330, 420))
	elif total >= 120: feel(&"big", 1.0, Vector2(300, 420))
	sound(79)
	home_at = clock
	flags.clear()
	loaded = false


func _sea(delta: float) -> void:
	var gone := clock - tide_at
	match tide:
		"ebb":
			sea = lerpf(4.0, FAR, smoothstep(0.0, 1.0, gone / EBB))
			if gone >= EBB: _turn("calm")
		"calm":
			sea = FAR
			if gone >= _calm:
				real = not _fake
				_turn("horn")
				sound(38)
		"horn":
			if real: sea = FAR + 5.0 * smoothstep(0.0, 1.0, gone / WARN)
			if gone >= window(WARN):
				if real:
					_turn("rush")
					sound(THUNDER)
				else:
					# Nobody at the horn admits it, and the next one is honest.
					_fake = false
					_calm = rng.randf_range(1.2, 2.6)
					_turn("calm")
		"rush":
			sea -= rush() * delta
			if sea < runner and runner > 0.35 and not down(): _swept()
			if sea <= -1.0:
				sea = -1.0
				_turn("in")
		"in":
			sea = lerpf(-1.0, 4.0, clampf(gone / 0.8, 0.0, 1.0))
			if gone >= 0.8: _leave()


func _turn(next: String) -> void:
	tide = next
	tide_at = clock


func _swept() -> void:
	lost = flags.size()
	flags.clear()
	loaded = false
	sound(SPLASH)
	if touched: fall("被沖回來", BATHED)


func _picture(into: Dictionary) -> void:
	into.tide = tide
	into.tide_at = tide_at
	into.sea = sea
	into.real = real
	into.runner = runner
	into.facing = facing
	into.walked = walked
	into.moving = axis() != 0 and not down()
	into.flags = flags
	into.values = flags.map(worth)
	into.planted_at = planted_at
	into.plant = PLANT
	into.home_at = home_at
	into.brought = brought
	into.chest = chest
	into.loaded = loaded
	into.lost = lost
	into.first = FIRST
	into.far = FAR
