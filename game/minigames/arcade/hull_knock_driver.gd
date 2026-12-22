extends "res://game/minigames/harbor/harbor_driver.gd"
## 敲殼對暗號: somebody knocks on the hatch. A friend's rhythm is knocked back
## and the hatch opens for the goods. The harbour police knock too, with a stick,
## and the only right answer to them is silence.
##
## The reply is judged by its own first knock, so it may start late but must
## keep the spacing. Later the police learn the rhythms and only the light under
## the hatch gives them away. Once a night, something with eight arms calls.

const View = preload("res://game/minigames/arcade/hull_knock_view.gd")
const RHYTHMS := [
	[[0, 2], [0, 1, 2], [0, 2, 3], [0, 1, 3]],
	[[0, 2, 3, 4], [0, 1, 2, 4], [0, 3, 4], [0, 2, 4, 5]],
	[[0, 2, 3, 4, 6], [0, 1, 3, 4, 6], [0, 1, 2, 4, 5], [0, 3, 4, 6]],
]
const RAPS := [0, 2, 4]
const STEP_START := 0.27
const STEP_END := 0.195
const ARRIVE := 0.5
const PATIENCE := 1.5
const AFTER := 0.85
const GRABBED := 1.5
const OFF := 0.42
const PAY := 25
const PER_KNOCK := 8
const QUIET_PAY := 25
const ARMS := 8
const ARMS_PAY := 120

var who := "friend"
var phase := "arrive"
var phase_at := 0.0
var rhythm: Array = [0, 2]
var step_time := STEP_START
var heard := 0
var knock_at := -99.0
var answered: Array[float] = []
var my_knock_at := -99.0
var opened := false
var served := 0
var fooled := 0
var slips := 0
var visitors := 0
var _arms_came := false
var _recent := ""


func _init() -> void:
	verb = "朋友敲幾下，就敲幾下回去"
	hint = [["空白鍵", "敲"], ["不按", "裝沒人"]]
	round_seconds = 55.0
	thresholds = [170, 380, 600]
	verdicts = ["警察現在知道你在家了。", "貨收了一半，鼻子很紅。", "暗號對，門開得很快。", "章魚問你缺不缺合夥人。"]
	variants = [
		{"id": "stick", "label": "警察帶警棍", "police": 0.34, "copy": 0.55},
		{"id": "sly", "label": "警察也背了暗號", "police": 0.4, "copy": 0.12},
	]
	participation_buttons = [&"action"]
	score_label = "收貨"
	view_script = View


func _start() -> void:
	served = 0
	fooled = 0
	slips = 0
	visitors = 0
	knock_at = -99.0
	my_knock_at = -99.0
	_arms_came = false
	_recent = ""
	_call()


func _call() -> void:
	visitors += 1
	var before := who
	who = "police" if visitors > 2 and rng.randf() < float(variant.police) and _recent != "police" else "friend"
	if visitors == 3: who = "police"
	if heat() > 0.5 and not _arms_came and before != "police":
		who = "arms"
		_arms_came = true
	_recent = who
	var level := clampi(int(heat() * 3.2), 0, 2)
	rhythm = RHYTHMS[level][rng.randi() % RHYTHMS[level].size()]
	step_time = lerpf(STEP_START, STEP_END, heat()) * (1.2 if assisted else 1.0)
	if who == "arms": rhythm = range(ARMS)
	elif who == "police" and heat() < float(variant.copy): rhythm = RAPS
	heard = 0
	answered.clear()
	opened = false
	_turn("arrive")


func _turn(next: String) -> void:
	phase = next
	phase_at = clock


func beat_of(index: int) -> float:
	return float(rhythm[index]) * step_time * (0.42 if who == "arms" else 1.0)


func _warm_up(_delta: float) -> void:
	_listen()


func _listen() -> void:
	var gone := clock - phase_at
	if phase == "arrive" and gone >= ARRIVE: _turn("knock")
	elif phase == "knock":
		while heard < rhythm.size() and gone >= beat_of(heard):
			heard += 1
			knock_at = clock
			sound(36 if who == "police" else 48 + heard % 2)
		if heard >= rhythm.size() and gone >= beat_of(rhythm.size() - 1) + step_time * 1.2: _turn("reply")


func _advance(_delta: float) -> void:
	if down(): return
	_listen()
	var gone := clock - phase_at
	if phase == "reply":
		var limit := window(PATIENCE) if answered.is_empty() else answered[0] - phase_at + beat_of(rhythm.size() - 1) + step_time * 1.6
		if who == "police": limit = 1.25
		if who == "arms": limit = window(2.2)
		if gone > limit: _too_late()
	elif phase == "after" and gone >= AFTER: _call()


func _push(button: StringName) -> void:
	if button != &"action" or down(): return
	my_knock_at = clock
	sound(LATCH)
	if phase == "after": return
	if who == "police":
		fooled += 1
		_turn("after")
		sound(CROWD)
		fall("鼻子被抓到了", GRABBED)
		return
	if phase != "reply":
		# Knocking into somebody's rhythm is rude, but costs nothing.
		return
	answered.append(clock)
	if who == "arms":
		if answered.size() >= ARMS: _open(ARMS_PAY, "八隻手都很滿意")
		return
	var index := answered.size() - 1
	if absf(answered[index] - answered[0] - beat_of(index)) > step_time * OFF * (ASSIST_WINDOW if assisted else 1.0):
		_wrong("節奏不對")
	elif answered.size() == rhythm.size(): _open(PAY + PER_KNOCK * rhythm.size(), "開門")


func _too_late() -> void:
	if who == "police":
		if earns(): add_score(QUIET_PAY, "他走了")
		sound(70)
		_turn("after")
	elif who == "arms":
		say("手不夠多", false)
		_turn("after")
	else: _wrong("他等太久了" if answered.is_empty() else "少敲了")


func _open(pay: int, word: String) -> void:
	served += 1
	opened = true
	add_score(pay, word)
	sound(76)
	if who == "arms": feel(&"big", 1.3, Vector2(640, 360))
	_turn("after")


func _wrong(word: String) -> void:
	slips += 1
	if touched: add_mistake(word)
	sound(1)
	_turn("after")


func _picture(into: Dictionary) -> void:
	into.who = who
	into.phase = phase
	into.phase_at = phase_at
	into.count = rhythm.size()
	into.beats = range(rhythm.size()).map(beat_of)
	into.heard = heard
	into.knock_at = knock_at
	into.answered = answered.size()
	into.my_knock_at = my_knock_at
	into.opened = opened
	into.arrive = ARRIVE
	into.after = AFTER
	into.shy = heat() > 0.5
	into.visitors = visitors
