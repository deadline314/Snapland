extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/focus_ring_view.gd")
var focus := 0.0
var aim := 0.0
var moth := 0.0
var sleepy := 0.0
var _phase := 0.0
var _approach := 0.0
var _exposed := 0.0


func _init() -> void:
	participation_buttons = HORIZONTAL_INPUT
	verb = "左右轉對焦環，讓指針追著白線"
	hint = [["← →", "轉對焦環"], ["有飛蛾", "稍等"]]
	round_seconds = 37.0
	thresholds = [40, 112, 188]
	verdicts = [
		"散場了，沒人知道演什麼。",
		"看得出是人。",
		"每張臉都清楚。",
		"後排第三個，名冊上沒有。",
	]
	variants = [{"id":"harbor", "label":"夜港移鏡", "direction":1.0}, {"id":"tower", "label":"燈塔推鏡", "direction":-1.0}]
	view_script = View


func _start() -> void:
	_phase = 0.64
	_resume_play()


func _resume_play() -> void:
	moth = 0
	focus = 0
	sleepy = 0
	_exposed = 0
	_approach = rng.randf_range(5.6, 7.5)
	_track()


func _track() -> void:
	aim = float(variant.direction) * (0.66 * sin(_phase) + 0.15 * sin(2.3 * _phase))


func tolerance() -> float:
	return window(0.155)


func _warm_up(_delta: float) -> void:
	_phase = 0.7 + clock
	_track()
	focus = lerpf(0, aim, smoothstep(0.46, 1.32, clock))


func _advance(delta: float) -> void:
	# The projectionist can wait for the moth. Both rings, exposure and
	# fatigue stop together, even if a direction is still held.
	if moth > 0:
		moth = maxf(0, moth - delta)
		return
	_approach -= delta
	if _approach <= 0:
		moth = 0.91
		_approach = rng.randf_range(4.5, 7.8)
		sound(88)
		return
	_phase += pace(0.77 + heat() * 1.24) * delta
	_track()
	focus = clampf(focus + axis() * delta * 2.7, -1.0, 1.0)
	if absf(focus - aim) <= tolerance():
		sleepy = maxf(0, sleepy - delta * 1.28)
		if touched:
			_exposed += delta
			if _exposed >= 0.58:
				_exposed -= 0.58
				reward(5, "", 70 + int(score / 5.0) % 4 * 2)
	else:
		sleepy += delta / window(2.15)
		if sleepy >= 1.0:
			stumble("呼嚕……", 1.81)


func _picture(into: Dictionary) -> void:
	into.focus = focus
	into.aim = aim
	into.tolerance = tolerance()
	into.moth = moth
	into.sleepy = clampf(sleepy, 0, 1)
	into.harbor = variant.id == "harbor"
