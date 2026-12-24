extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/cloud_carpet_view.gd")
const ORIGIN := Vector2(288, 414)
const MAX_REACH := 902.0
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 4
var island := Vector2.ZERO
var length_px := 0.0
var unrolling := false
var crossed := 0.0
var short := false
var _gap := 0.0
var _phase := 0.0
var _sway := 0.0


func _init() -> void:
	verb = "等雲毯夠長，搭得到島上，就放手"
	hint = [["按住空白鍵", "捲出雲毯"], ["放開", "讓它落下"]]
	round_seconds = 42.0
	thresholds = [40, 105, 170]
	verdicts = [
		"橋沒有搭好，人倒是先過去了。",
		"有接上幾段，走起來會響。",
		"每一段都有搭好，後面的人敢走了。",
		"對岸有來驗收，沒有扣你的錢。",
	]
	variants = [{"id":"high", "label":"島很高", "rise":91.0, "speed":1.0},
		{"id":"far", "label":"島離得很遠", "rise":65.0, "speed":1.15}]
	view_script = View


func _start() -> void:
	_gap = 0
	_new_isle()


func _new_isle() -> void:
	crossed = 0.0
	length_px = 0.0
	short = false
	unrolling = false
	var far := _gap < 520.0
	_gap = rng.randf_range(560.0, 780.0) if far else rng.randf_range(275.0, 480.0)
	_phase = rng.randf_range(0.0, TAU)
	_sway = rng.randf_range(-27.0, 27.0)
	_float_isle(0.0)


func _float_isle(delta: float) -> void:
	_phase += delta * pace(1.1 + 1.9 * heat())
	var lift := smoothstep(0.32, 0.72, heat()) * float(variant.rise)
	island = ORIGIN + Vector2(_gap, _sway + lift * sin(_phase))


func _warm_up(_delta: float) -> void:
	length_px = smoothstep(0.12, 1.34, clock) * ORIGIN.distance_to(island)
	unrolling = clock < 1.34
	crossed = maxf(0, clock - 1.34)


func _advance(delta: float) -> void:
	if crossed > 0:
		crossed += delta
		if crossed >= 1.14:
			_new_isle()
		return
	_float_isle(delta)
	if unrolling:
		length_px = minf(MAX_REACH, length_px + pace(386.0 + heat() * 161.0) * float(variant.speed) * delta)


func _push(button: StringName) -> void:
	if button == &"action" and crossed <= 0.0:
		unrolling = true
		sound(61)


func _lift(button: StringName) -> void:
	if button != &"action" or not unrolling:
		return
	unrolling = false
	var error := length_px - ORIGIN.distance_to(island)
	if absf(error) <= tolerance():
		crossed = 0.001
		var center := absf(error) <= 25.0
		reward(15 if center else 10, "正中間！" if center else "接上了！", 84 if center else 75)
	else:
		short = error < 0
		stumble(_fine("掛在雲上了！" if short else "飛出去囉！"), 1.38)


func tolerance() -> float:
	return window(83.0 - 27.0 * heat())


func _resume_play() -> void:
	_new_isle()


func _picture(into: Dictionary) -> void:
	into.origin = ORIGIN
	into.length_px = length_px
	into.island = island
	into.crossed = crossed
	into.short = short
	into.width = tolerance()


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
