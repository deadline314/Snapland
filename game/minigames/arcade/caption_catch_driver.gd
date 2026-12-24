extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/caption_catch_view.gd")
const LINES := [["王冠呢？", "開城門！", "晚安，星星"], ["汪汪！", "我的骨頭！", "搖尾巴！"], ["咚咚咚！", "準備敲鼓", "一、二、三！"]]
const TOP := 178.0
const MIC := 414.0
## What a caption steered to the wrong speaker costs, so moving at random never pays. The first one in a round is free.
const MISS_COST := 6
var strips: Array[Dictionary] = []
var landed := 0.0
var spoken := ""
var last_speaker := -1
var _steered := false
var trio := false
var _next := 0.0
var _last := -1


func _init() -> void:
	verb = "移動最下面那句，送到說話的人那邊"
	hint = [["← →", "移動字幕"]]
	round_seconds = 41.0
	thresholds = [35, 115, 205]
	verdicts = [
		"今天的女主角是一隻狗。",
		"每句話都有找到是誰講的。",
		"沒有一句掉到地上。",
		"連沒有講出口的那句都接到了。",
	]
	variants = [{"id":"royal", "label":"王冠不見了", "start":0}, {"id":"pet", "label":"小狗在找東西", "start":1}]
	view_script = View


func _start() -> void:
	_last = -1
	trio = false
	_resume_play()


func _resume_play() -> void:
	_steered = false
	strips.clear()
	landed = 0
	spoken = ""
	last_speaker = -1
	trio = heat() > 0.46
	_spawn()


func _spawn() -> void:
	var count := 3 if trio else 2
	var speaker := int(variant.start) if _last < 0 else (_last + rng.randi_range(1, count - 1)) % count
	if trio and strips.size() == 2:
		for who in 3:
			if who != strips[0].speaker and who != strips[1].speaker:
				speaker = who
	_last = speaker
	var x := 376.0 if speaker_x(speaker) >= 640 else 911.0
	var line: String = LINES[speaker][rng.randi_range(0, 2)]
	strips.append({"speaker":speaker, "x":x, "y":TOP, "line":line})
	_next = (1.41 if not trio else 0.98 - 0.22 * heat()) / pace(1)


func speaker_x(index: int) -> float:
	return 640.0 + (index - 1) * 292.0 if trio else 414.0 + index * 452.0


func tolerance() -> float:
	return window(93.0 - heat() * 22)


func _warm_up(_delta: float) -> void:
	var line := strips.front() as Dictionary
	line.x = lerpf(line.x, speaker_x(line.speaker), smoothstep(0.38, 1.6, clock))
	line.y = lerpf(TOP, MIC, smoothstep(0.0, 2.02, clock))


func _advance(delta: float) -> void:
	landed = maxf(0, landed - delta)
	_next -= delta
	if _next <= 0 and strips.size() < (3 if trio else 2):
		_spawn()
	if strips.is_empty():
		return
	var strip := strips[0]
	_steered = _steered or axis() != 0
	strip.x = clampf(strip.x + axis() * delta * 1080, 286, 990)
	for line in strips:
		line.y += pace(99.0 + 34.0 * heat()) * delta
	if strip.y < MIC:
		return
	if absf(strip.x - speaker_x(strip.speaker)) > tolerance():
		stumble(_fine("是誰在說話？") if _steered else "是誰在說話？", 1.53)
		return
	strips.pop_front()
	_steered = false
	last_speaker = strip.speaker
	spoken = strip.line
	landed = 0.43
	reward(10, "", 71 + last_speaker * 4)
	if not trio and heat() > 0.46:
		trio = true


func _picture(into: Dictionary) -> void:
	into.lines = strips
	into.trio = trio
	into.landed = landed
	into.last_speaker = last_speaker
	into.spoken = spoken
	into.anchors = [speaker_x(0), speaker_x(1), speaker_x(2)]
	into.margin = tolerance()


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
