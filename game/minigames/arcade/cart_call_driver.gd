extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/cart_call_view.gd")
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 22
var _slips := 0
var carts: Array[int] = [0, 1]
var slot := 0
var next := -1
var correction := -1
var thrown := 0
var landed := false
var phase := 0.0
var errors := 0
var calls := 0
var _limit := 0.0
var _change := false
var _counter := 0


func _init() -> void:
	verb = "看地名，把道具丟進左車或右車"
	hint = [["←", "左車"], ["→", "右車"]]
	round_seconds = 36.0
	thresholds = [36, 112, 190]
	verdicts = [
		"你跟箱子一起被丟上車了。",
		"第一幕可以開場了。",
		"每車都有裝對，趕得上換景。",
		"整箱都丟完了，一件都沒有少。",
	]
	variants = [{"id":"pairs", "label":"一次喊兩區", "even":0}, {"id":"recall", "label":"臨時加戲", "even":1}]
	view_script = View


func _start() -> void:
	_slips = 0
	calls = 0
	_counter = rng.randi_range(0, 9)
	_resume_play()


func _resume_play() -> void:
	errors = 0
	next = -1
	_call()


func _call() -> void:
	phase = 0
	thrown = 0
	landed = false
	_change = false
	correction = -1
	_limit = 1.78 - 0.81 * heat()
	if next >= 0:
		slot = next
		next = -1
		_limit *= 0.8
	else:
		calls += 1
		slot = rng.randi_range(0, 1)
		_counter = (_counter + 3) % 10
		carts[slot] = _counter
		carts[1-slot] = (_counter + rng.randi_range(1, 9)) % 10
		if heat() >= 0.4:
			if calls % 2 == variant.even:
				next = 1 - slot
			else:
				_change = true
				_limit += 0.31
	sound(69 + slot * 3)


func ready_to_throw() -> bool:
	return thrown == 0 and phase >= 0.235


func _warm_up(delta: float) -> void:
	phase += delta * 0.58
	if phase > 0.78 and thrown == 0:
		thrown = slot * 2 - 1
		landed = true
		phase = 0


func _advance(delta: float) -> void:
	phase += delta / (0.38 if thrown != 0 else _limit / pace(1.0))
	if thrown != 0:
		if phase >= 1:
			if errors == 3:
				stumble("道具全倒下來了！", 1.91)
			else:
				_call()
		return
	if _change and phase > 0.21:
		correction = carts[slot]
		slot = 1 - slot
		_change = false
		sound(69 + slot * 3)
	if phase >= 1:
		_throw(1 - slot)


func _push(button: StringName) -> void:
	if ready_to_throw() and button in [&"left", &"right"]:
		_throw(int(button == &"right"), true)


func _throw(side: int, by_hand := false) -> void:
	thrown = side * 2 - 1
	landed = side == slot
	phase = 0
	if landed:
		errors = 0
		reward(9, "", 75 + slot * 4)
	else:
		errors += 1
		sound(52)
		var word := _fine("丟錯車了！") if by_hand else "丟錯車了！"
		if errors < 3:
			say(word, false)


func _picture(into: Dictionary) -> void:
	into.carts = carts
	into.target = carts[slot]
	into.up_next = carts[next] if next >= 0 else -1
	into.old = correction
	into.thrown = thrown
	into.landed = landed
	into.phase = clampf(phase, 0, 1)
	into.live = ready_to_throw()
	into.errors = errors


func _fine(word: String) -> String:
	_slips += 1
	if _slips == 1:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
