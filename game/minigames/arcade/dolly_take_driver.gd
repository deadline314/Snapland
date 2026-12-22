extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/dolly_take_view.gd")
var cart := 0.0
var star := 0.0
var mark := 0.0
var walking := 0.0
var steps := 0.0
var facing := 1
var lost := 0.0
var _still := 0.0
var _frame := 0.0
var _travel := 0.0
var _takes := 0


func _init() -> void:
	verb = "推攝影車，讓演員一直在框框裡"
	hint = [["← →", "推攝影車"]]
	round_seconds = 38.0
	thresholds = [45, 115, 185]
	verdicts = [
		"燈撞壞了，錢從你薪水裡扣。",
		"可以用，中間那段要剪掉。",
		"連鞋跟的聲音都有對上。",
		"一次就拍完，沒人敢說要重來。",
	]
	variants = [{"id":"run", "label":"演員會用跑的", "dash":1.35}, {"id":"stop", "label":"他會突然停、往回走", "dash":1.13}]
	view_script = View


func _start() -> void:
	cart = 640
	star = 640
	steps = 0
	_takes = 0
	_travel = 0
	_resume_play()


func _resume_play() -> void:
	lost = 0
	_still = 0
	_frame = 0
	star = lens()
	_next_mark()


func _next_mark() -> void:
	_takes += 1
	facing = 1 if star < 590 or (star < 710 and rng.randf() < 0.5) else -1
	var short_take := _takes % 3 == 0
	var stride := rng.randf_range(165, 256) if short_take else rng.randf_range(350, 574)
	mark = clampf(star + stride * facing, 175, 1105)
	var sprint := float(variant.dash) if _takes % 2 == 0 else 1.0
	walking = pace(180.0 + 132.0 * heat()) * sprint


func curve() -> float:
	return smoothstep(0.41, 0.72, heat())


func lens() -> float:
	return cart + 56.0 * curve() * sin((cart - 640) * 0.007)


func tolerance() -> float:
	return window(86.0 - heat() * 25.0)


func _warm_up(_delta: float) -> void:
	star = 640.0 + 295.0 * sin(clock * 1.85)
	steps = clock * 180.0
	cart = star
	facing = 1 if cos(clock * 1.85) > 0 else -1
	mark = 640 + facing * 295


func _advance(delta: float) -> void:
	var last := cart
	cart = clampf(cart + delta * axis() * 540, 123.0, 1157.0)
	_travel += absf(cart - last)
	if _still > 0:
		_still -= delta
		if _still <= 0:
			_next_mark()
	else:
		var before := star
		star = move_toward(star, mark, walking * delta)
		steps += absf(before - star)
		if star == mark:
			_still = rng.randf_range(0.25, 0.65) if variant.id == "stop" or _takes % 2 == 0 else 0.03
	var error := absf(lens() - star)
	if error <= tolerance():
		lost = maxf(0, lost - 1.6 * delta)
		if _travel >= 8.0:
			_frame += delta
			if _frame >= 0.64:
				_frame -= 0.64
				_travel = 0
				reward(5 if error <= 32 else 3, "", 74 if error <= 32 else 65)
	else:
		lost += delta
		if lost >= window(0.87):
			stumble("撞到燈，燈亮了！", 1.62)


func _picture(into: Dictionary) -> void:
	into.star = star
	into.steps = steps
	into.cart = cart
	into.mark = mark
	into.facing = facing
	into.lens = lens()
	into.curve = curve()
	into.margin = tolerance()
	into.lost = lost / window(0.87)
