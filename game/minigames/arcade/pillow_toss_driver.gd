extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/pillow_toss_view.gd")
const BEDS := [232.0, 436.0, 640.0, 844.0, 1048.0]
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 4
var pillow := 0.0
var slot := 0
var hidden := false
var remaining := 0.0
var flight := 0.0
var hit := false
var _swing := 0.0
var _hide_after := 0.0
var _pop := 0.0


func _init() -> void:
	verb = "看準冒出頭的小鬼，把枕頭丟過去"
	hint = [["空白鍵", "丟枕頭"]]
	round_seconds = 40.0
	thresholds = [40, 110, 180]
	verdicts = [
		"枕頭都丟完了，他們還在笑。",
		"有倒了一床，其他人都記得你了。",
		"整層都安靜了，帳也清掉了。",
		"櫃檯問你想不想來當正職。",
	]
	variants = [{"id":"peek", "label":"會躲到床柱後面", "hide":0.73, "tempo":1.0},
		{"id":"rush", "label":"半夜的枕頭仗", "hide":0.29, "tempo":1.17}]
	view_script = View


func _start() -> void:
	_swing = -PI * 0.5
	pillow = BEDS[0]
	flight = 0.0
	hit = false
	slot = 0
	_pop_up()


func _pop_up() -> void:
	slot = (slot + rng.randi_range(1, 4)) % 5
	remaining = window(lerpf(2.55, 1.21, heat()))
	_hide_after = remaining * 0.58 if rng.randf() < variant.hide else -1.0
	hidden = false
	_pop = 0.0


func _warm_up(_delta: float) -> void:
	slot = 2
	pillow = 640.0 - 408.0 * cos(minf(1.0, clock) * PI / 2.0)
	_pop = clock
	flight = clampf(clock - 1.0, 0.0, 0.52)
	hit = clock >= 1.0


func _advance(delta: float) -> void:
	if flight > 0:
		flight += delta
		if flight >= 0.55:
			flight = 0.0
			hit = false
			_pop_up()
		return
	_swing += delta * pace(1.76 + 1.12 * heat()) * float(variant.tempo)
	pillow = 640.0 + 408.0 * sin(_swing)
	remaining -= delta
	_pop += delta
	hidden = remaining <= _hide_after and remaining > _hide_after - 0.35
	if remaining <= 0:
		_pop_up()


func _push(button: StringName) -> void:
	if button != &"action" or flight > 0:
		return
	if not hidden and absf(pillow - BEDS[slot]) <= window(70.0):
		hit = true
		flight = 0.001
		reward(10, "晚安！", 80)
	else:
		stumble(_fine("枕頭彈回來了！"), 1.5)


func _resume_play() -> void:
	_pop_up()


func _picture(into: Dictionary) -> void:
	into.beds = BEDS
	into.pillow = pillow
	into.ghost = slot
	into.cower = hidden
	into.pop = _pop
	into.hit = hit
	into.flight = flight
	into.close = not hidden and absf(pillow - BEDS[slot]) <= window(70.0)


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
