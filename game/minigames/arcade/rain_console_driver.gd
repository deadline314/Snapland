extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/rain_console_view.gd")
const Foley = preload("res://game/audio/arcade_foley.gd")
## What getting the rain wrong costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 10
var umbrella := true
var wet := false
var _pressed := false
var cue_left := 0.0
var cue_span := 0.0
var fake := false
var x := 0.0
var travel := 0.0
var facing := 1
var wrong := 0.0
var _good := 0.0
var _shot := 0
var _rain_take := false


func _init() -> void:
	verb = "他撐傘就下雨，收傘就停雨"
	hint = [["按住空白鍵", "開雨"], ["放開", "停雨"]]
	round_seconds = 40.0
	thresholds = [40, 105, 195]
	verdicts = [
		"她整個人都濕了，正在找你。",
		"第一場可以用，水有點太多。",
		"傘一打開就有雨，一滴都沒浪費。",
		"水費單比劇本還要薄。",
	]
	variants = [{"id":"false", "label":"會假裝收傘", "interval":3}, {"id":"shower", "label":"下午的陣雨", "interval":5}]
	view_script = View


func _start() -> void:
	x = 641
	travel = 0
	facing = 1
	_shot = 0
	_resume_play()


func _resume_play() -> void:
	wet = false
	_rain_take = false
	_cue(true)


func _cue(open: bool) -> void:
	_shot += 1
	umbrella = open
	var short_shot: bool = variant.id == "shower" and _shot % 4 == 0
	cue_span = (1.90 - 0.98 * heat()) * rng.randf_range(0.91, 1.10) / pace(1)
	if short_shot:
		cue_span *= 0.84
	cue_left = cue_span
	wrong = 0
	_pressed = false
	_good = 0
	fake = umbrella and heat() > 0.16 and _shot % int(variant.interval) == 0


func _warm_up(_delta: float) -> void:
	umbrella = clock < 1.39
	wet = umbrella
	x = 471 + clock * 128
	travel = x - 471


func _advance(delta: float) -> void:
	var prev := x
	x = clampf(x + facing * delta * pace(108 + 77 * heat()), 503.0, 1027.0)
	travel += absf(x - prev)
	if x >= 1027 or x <= 503:
		facing *= -1
	var rain := held(&"action")
	_pressed = _pressed or rain
	if rain and not wet:
		sound(Foley.WATER)
	wet = rain
	cue_left -= delta
	if wet != umbrella:
		wrong += delta
	else:
		wrong = maxf(0, wrong - 1.6 * delta)
		_good += delta
	if wrong > grace():
		var word := "水管噴到你了！" if wet else "這樣是晴天吧？"
		stumble(_fine(word) if wet or _pressed else word, 1.42)
		sound(Foley.WATER)
	elif cue_left <= 0:
		var matched := _good > cue_span * 0.62
		if matched and (umbrella or _rain_take):
			reward(10, "", 75 if umbrella else 81)
		_rain_take = matched and umbrella
		_cue(not umbrella)


func grace() -> float:
	return window(0.54 - 0.20 * heat())


func _picture(into: Dictionary) -> void:
	into.x = x
	into.travel = travel
	into.facing = facing
	into.open = umbrella
	into.rain = wet
	into.fake = fake and cue_left < cue_span * 0.65 and cue_left > cue_span * 0.39
	into.warning = wrong / grace()
	into.cue_phase = 1.0 - cue_left / cue_span


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
