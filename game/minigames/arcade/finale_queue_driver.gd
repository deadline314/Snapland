extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/finale_queue_view.gd")
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 22
var goal := 0
var cast: Array[int] = []
var lines: Array[Array] = [[], []]
var elapsed := 0.0
var duration := 0.0
var waiting := 0.0
var surprise := 0
var changed := false
var act := 0
var _entrance := -9.0
var _wings := 0
var _admit := 0
var _notice := -9.0
var _index := 0


func _init() -> void:
	verb = "按左或右放人上台，剛好站滿燈圈"
	hint = [["←", "放左邊那組"], ["→", "放右邊那組"]]
	round_seconds = 35.0
	thresholds = [88, 143, 198]
	verdicts = [
		"有人少了一隻鞋，還在找。",
		"大家都站好了，燈也還夠。",
		"臨時換人，也沒有空格。",
		"名單跟人數，今天晚上對得起來。",
	]
	variants = [{"id":"exit", "label":"有演員在趕場", "even":1}, {"id":"entry", "label":"有人會遲到", "even":0}]
	view_script = View


func _start() -> void:
	act = 0
	_index = rng.randi_range(0, 9)
	_resume_play()


func _resume_play() -> void:
	act += 1
	cast.clear()
	elapsed = 0
	waiting = 0
	changed = false
	_entrance = -9
	_notice = -9
	duration = 4.06 - 1.35 * heat()
	goal = rng.randi_range(3, 6)
	for i in rng.randi_range(1, goal - 2):
		cast.append(_arrive())
	surprise = 0
	if heat() > 0.4:
		surprise = 1 if act % 2 == variant.even else -1
	_queues()


func _arrive() -> int:
	_index = (_index + 1) % 10
	return _index


func _queues() -> void:
	var small := rng.randi_range(0, 1)
	for side in 2:
		lines[side].clear()
		var batch := 1 if small == side else rng.randi_range(2, 3)
		for i in batch:
			lines[side].append(_arrive())


func _warm_up(delta: float) -> void:
	elapsed += delta
	if cast.size() < goal and elapsed > 0.85:
		elapsed = 0
		var side := 0 if lines[0].size() == 1 else 1
		_enter_group(side)


func _advance(delta: float) -> void:
	if waiting > 0.0:
		waiting -= delta
		if waiting <= 0:
			_resume_play()
		return
	elapsed += pace(delta)
	if not changed and surprise != 0 and elapsed > 0.61:
		changed = true
		_notice = clock
		if surprise == 1:
			cast.append(_arrive())
		elif not cast.is_empty():
			cast.pop_back()
		duration += 0.64
		sound(64 if surprise > 0 else 52)
		_finish_act()
	if elapsed >= duration:
		stumble("還有空位喔！", 1.28)


func _push(button: StringName) -> void:
	if waiting > 0 or clock - _entrance < 0.175 or clock - _notice < 0.18:
		return
	if button in [&"left", &"right"]:
		_enter_group(int(button == &"right"))


func _enter_group(side: int) -> void:
	_entrance = clock
	_wings = side
	_admit = lines[side].size()
	cast.append_array(lines[side])
	if cast.size() > goal:
		stumble(_fine("擠不下了！"), 1.68)
		return
	_queues()
	_finish_act()


func _finish_act() -> void:
	if cast.size() == goal:
		waiting = 0.74
		reward(11, "", 82)
	else:
		sound(63 + cast.size())


func _picture(into: Dictionary) -> void:
	into.cast = cast
	into.lines = lines
	into.capacity = goal
	into.waiting = waiting > 0
	into.remaining_time = clampf(1 - elapsed / duration, 0, 1)
	into.entry = _entrance
	into.wings = _wings
	into.arriving = _admit
	into.notice = _notice
	into.event = surprise


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
