extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/hide_flats_view.gd")
const KEYS_BY_FLAT := [&"left", &"up", &"right"]
const CAT := 2
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 8
var _slips := 0
var windows: Array[Dictionary] = []
var pointing := -1
var push_time := 0.0
var leaks := 0
var _count := 0
var _next := 0.0
var _previous := -1


func _init() -> void:
	verb = "把布景推回去擋住，貓讓牠自己走"
	hint = [["← ↑ →", "推布景"]]
	round_seconds = 39.0
	thresholds = [40, 120, 210]
	verdicts = [
		"觀眾在留言問那個人是誰。",
		"剪一剪還可以播。",
		"鏡頭裡面只有貓。",
		"七年來，今天是第一次不用重播。",
	]
	variants = [{"id":"cat", "label":"貓咪很多", "every":4}, {"id":"crew", "label":"工作人員很多", "every":6}]
	view_script = View


func _start() -> void:
	_slips = 0
	_count = 0
	_previous = -1
	_resume_play()


func _resume_play() -> void:
	leaks = 0
	pointing = -1
	push_time = 0
	windows.clear()
	for i in 3:
		windows.append({"kind":-1, "age":0.0, "time":1.5, "shut":0.0})
	_spawn()


func _spawn() -> void:
	var first := posmod(_previous + rng.randi_range(1, 2), 3)
	for k in 3:
		var index := (first + k) % 3
		var panel := windows[index]
		if panel.kind != -1 or panel.shut > 0:
			continue
		_count += 1
		var cat := _count % int(variant.every) == 0
		panel.kind = CAT if cat else rng.randi_range(0, 1)
		panel.age = 0.0
		panel.time = 1.82 if cat else window(1.69 - 0.79 * heat())
		_previous = index
		_next = (1.1 - 0.64 * heat()) * rng.randf_range(0.87, 1.09) / pace(1)
		return


func _warm_up(_delta: float) -> void:
	windows[0].kind = 0 if clock < 1.2 else -1
	windows[0].age = clock
	windows[0].shut = maxf(0, 1.43 - clock) if clock > 1.2 else 0.0
	windows[1].kind = CAT if clock < 2.0 else -1
	windows[1].age = clock
	windows[2].kind = -1
	pointing = 0
	push_time = 1.65 - clock


func _advance(delta: float) -> void:
	_next -= delta
	push_time = maxf(0, push_time - delta)
	for panel in windows:
		panel.shut = maxf(0, panel.shut - delta)
		if panel.kind < 0:
			continue
		panel.age += delta
		if panel.age >= panel.time:
			if panel.kind != CAT:
				_exposed("有人入鏡了！")
			panel.kind = -1
			panel.shut = 0.18
			if recovering > 0:
				return
	if _next <= 0:
		_spawn()


func _push(button: StringName) -> void:
	var index := KEYS_BY_FLAT.find(button)
	if index < 0:
		return
	pointing = index
	push_time = 0.27
	var panel := windows[index]
	if panel.kind == CAT:
		_exposed(_fine("貓咪是演員！"))
		return
	if panel.kind < 0:
		_exposed(_fine("推錯了！"))
		return
	panel.kind = -1
	panel.shut = 0.24
	reward(10, "", 70 + index * 3)


func _exposed(line: String) -> void:
	leaks += 1
	if leaks >= 2:
		stumble("卡！重來！", 1.65)
	else:
		say(line, false)
		sound(53)


func _picture(into: Dictionary) -> void:
	into.windows = windows
	into.pointing = pointing if push_time > 0 else -1
	into.leaks = leaks


func _fine(word: String) -> String:
	_slips += 1
	if _slips == 1:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
