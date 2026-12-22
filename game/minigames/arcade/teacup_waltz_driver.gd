extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/teacup_waltz_view.gd")
var speed := 0.0
var next: StringName = &"left"
var target := 0.0
var margin := 0.0
var stop := 0.0
var turn := 0.0
var _beat := 0.0
var _break_in := 0.0
var _bank := 0.0


func _init() -> void:
	participation_buttons = HORIZONTAL_INPUT
	verb = "左右輪流按，讓茶匙留在星星中間"
	hint = [["← →", "輪流按"], ["停拍", "先不要按"]]
	round_seconds = 35.0
	thresholds = [40, 115, 210]
	verdicts = [
		"客人說喝起來很像洗髮精。",
		"還剩半杯，他有喝完。",
		"從頭到尾都沒有灑出來。",
		"客人又續一杯，錢從你薪水扣。",
	]
	variants = [{"id":"lemon", "label":"檸檬圓舞曲", "period":8.2, "swing":0.16},
		{"id":"berry", "label":"莓果小步舞", "period":6.8, "swing":0.22}]
	view_script = View


func _start() -> void:
	next = &"left"
	speed = 0.0
	turn = 0.0
	stop = 0.0
	_beat = 0.0
	_break_in = float(variant.period)
	_bank = 0.0
	_update_tempo()


func _update_tempo() -> void:
	target = 0.51 + float(variant.swing) * sin(_beat)
	margin = minf(0.23, window(lerpf(0.175, 0.10, heat())))


func _warm_up(_delta: float) -> void:
	speed = minf(target, floorf(clock * 3.0) * 0.116)
	next = &"left" if int(clock * 3.0) % 2 == 0 else &"right"
	turn = clock * 2.6


func _push(button: StringName) -> void:
	if button != &"left" and button != &"right":
		return
	if button != next:
		say("換邊！", false)
		return
	next = &"right" if button == &"left" else &"left"
	speed += 0.119
	if stop > 0.0 or speed >= 0.99:
		stumble("茶灑到頭上了！", 1.52)
	else:
		sound(65 if button == &"left" else 72)


func _resume_play() -> void:
	speed = 0.18
	stop = 0.0
	_bank = 0.0


func _advance(delta: float) -> void:
	if stop > 0.0:
		stop = maxf(0.0, stop - delta)
		if stop == 0.0:
			sound(74)
		return
	_break_in -= delta
	if _break_in <= 0.0:
		stop = 1.1
		_break_in = float(variant.period) - heat()
		sound(53)
		return
	_beat += delta * pace(0.72 + 1.35 * heat())
	_update_tempo()
	speed = maxf(0.0, speed - delta * (0.21 + 0.072 * heat()))
	turn = fposmod(turn + delta * speed * TAU, TAU)
	if absf(speed - target) <= margin and speed > 0.0 and touched:
		_bank += delta
		if _bank >= 0.5:
			_bank -= 0.5
			reward(5, "好香！" if score % 50 == 45 else "", 79)


func _picture(into: Dictionary) -> void:
	into.speed = speed
	into.turn = turn
	into.next = next
	into.target = target
	into.margin = margin
	into.stop = stop
	into.warning = _break_in <= 0.65
	into.inside = absf(speed - target) <= margin
