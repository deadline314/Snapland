extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/wind_chimes_view.gd")
const NOTES := [60, 64, 67]
const KEYS_BY_BELL := [&"left", &"action", &"right"]
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 10
var phrase: Array[int] = []
var answer := 0
var listening := true
var bell := -1
var false_note := false
var struck := -99.0
var rounds := 0
var _sequence: Array[int] = []
var _beat := 0
var _until := 0.0
var _after := 0.0
var _limit := 0.0


func _init() -> void:
	verb = "照順序敲風鈴，有打叉的不要敲"
	hint = [["←", "左鈴"], ["空白鍵", "中鈴"], ["→", "右鈴"]]
	round_seconds = 44.0
	thresholds = [40, 110, 195]
	verdicts = [
		"機器都到了，你頭上還頂著一顆鈴。",
		"第一段有對，機器已經在路上了。",
		"警鈴從頭到尾都沒有響。",
		"三段都解開了，系統說歡迎回來。",
	]
	variants = [{"id":"breeze", "label":"南風的旋律", "time":0.61, "odd":0.46},
		{"id":"gust", "label":"東風會來亂", "time":0.51, "odd":0.78}]
	view_script = View


func _start() -> void:
	rounds = 0
	phrase.clear()
	_prepare()


func _prepare() -> void:
	phrase.clear()
	for i in mini(6, 2 + rounds):
		phrase.append(rng.randi_range(0, 2))
	_sequence = phrase.duplicate()
	if rounds >= 1 and rng.randf() < float(variant.odd):
		# Negative values encode extra sounds. Never put one in the answer.
		_sequence.insert(rng.randi_range(1, phrase.size() - 1), -rng.randi_range(1, 3))
	_listen()


func _listen() -> void:
	listening = true
	bell = -1
	false_note = false
	answer = 0
	struck = -99.0
	_beat = 0
	_after = 0.0
	_until = 0.3


func _warm_up(_delta: float) -> void:
	listening = clock < 1.2
	bell = int(clock / 0.6) % 2
	struck = floorf(clock / 0.6) * 0.6
	answer = 0 if listening else 1 + bell


func _advance(delta: float) -> void:
	if _after > 0:
		_after -= delta
		if _after <= 0:
			rounds += 1
			_prepare()
		return
	if not listening:
		_limit -= delta
		if _limit <= 0.0:
			_listen()
		return
	_until -= delta
	if _until > 0:
		return
	if _beat == _sequence.size():
		listening = false
		false_note = false
		bell = -1
		_limit = window(3.0 + phrase.size() * 0.92)
		return
	var code := _sequence[_beat]
	_beat += 1
	false_note = code < 0
	bell = -1 - code if false_note else code
	sound(41 if false_note else NOTES[bell])
	struck = clock
	_until = window(float(variant.time) - heat() * 0.09)


func _push(button: StringName) -> void:
	if listening or _after > 0.0 or answer >= phrase.size():
		return
	var index := KEYS_BY_BELL.find(button)
	if index < 0:
		return
	bell = index
	struck = clock
	if index != phrase[answer]:
		stumble(_fine("嗡嗡嗡！"), 1.46)
		return
	sound(NOTES[index])
	answer += 1
	# Only a complete phrase scores, so repeating the first bell cannot farm points.
	if answer == phrase.size():
		hit_at = clock
		add_score(10 * answer, "敲對了！")
		_after = 0.71
	else:
		_limit = maxf(_limit, window(1.45))


func _resume_play() -> void:
	_listen()


func _picture(into: Dictionary) -> void:
	into.answer = answer
	into.length = phrase.size()
	into.listening = listening
	into.bell = bell
	into.fake = false_note
	into.struck = struck
	into.hint_bell = phrase[answer] if assisted and not listening and answer < phrase.size() else -1


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
