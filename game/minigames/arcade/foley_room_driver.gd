extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/foley_room_view.gd")
const Foley = preload("res://game/audio/arcade_foley.gd")
const KEYS_BY_PROP := [&"left", &"up", &"right"]
const SOUNDS := [Foley.DOOR, Foley.WATER, Foley.STORM]
var cues: Array[int] = []
var struck: Array[int] = []
var remaining := 0.0
var interval := 0.0
var after := 0.0
var take := 0
var _last := -1


func _init() -> void:
	verb = "圈圈縮起來的時候，敲出對的聲音"
	hint = [["←", "開門"], ["↑", "踩水"], ["→", "打雷"]]
	round_seconds = 42.0
	thresholds = [35, 95, 165]
	verdicts = [
		"門打開，結果是鴨子在叫。",
		"有腳步聲了，只是有點慢。",
		"有人被你的關門聲嚇到。",
		"導演問你，那個雷聲去哪裡偷來的。",
	]
	variants = [{"id":"noir", "label":"半夜有人敲門", "lead":0}, {"id":"storm", "label":"快要下大雨了", "lead":2}]
	view_script = View


func _start() -> void:
	take = 0
	_last = -1
	_resume_play()


func _resume_play() -> void:
	take += 1
	struck.clear()
	cues.clear()
	after = 0
	interval = (1.69 - 0.82 * heat()) / pace(1)
	remaining = interval
	var first := int(variant.lead) if _last < 0 else (_last + rng.randi_range(1, 2)) % 3
	cues.append(first)
	if heat() > 0.48 and take % 2 == 0:
		cues.append(1 if first != 1 else int(variant.lead))
	_last = first


func tolerance() -> float:
	return window(0.265 - 0.067 * heat())


func _warm_up(_delta: float) -> void:
	remaining = maxf(0, 1.6 - clock)
	if remaining == 0 and struck.is_empty():
		struck.append(cues[0])
		sound(SOUNDS[cues[0]])


func _advance(delta: float) -> void:
	if after > 0:
		after -= delta
		if after <= 0:
			_resume_play()
		return
	remaining -= delta
	if remaining < -tolerance():
		_wrong()


func _push(button: StringName) -> void:
	if after > 0:
		return
	var prop := KEYS_BY_PROP.find(button)
	if prop == -1 or struck.has(prop):
		return
	if absf(remaining) > tolerance() or not cues.has(prop):
		_wrong()
		return
	struck.append(prop)
	if struck.size() == cues.size():
		after = 0.43
		reward(10 * struck.size(), "對上了！", SOUNDS[prop])
	else:
		sound(SOUNDS[prop])


func _wrong() -> void:
	stumble("呱？！", 1.56)
	sound(Foley.QUACK)


func _tick(delta: float) -> void:
	var before := recovering
	super._tick(delta)
	if before > 1.20 and recovering <= 1.20:
		sound(Foley.LAUGH)


func _picture(into: Dictionary) -> void:
	into.cues = cues
	into.struck = struck
	into.cue_left = remaining
	into.timing = tolerance()
	into.interval = interval
